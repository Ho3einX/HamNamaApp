import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../errors/app_failure.dart';
import '../security/transport_crypto.dart';
import '../storage/secure_store.dart';

/// Holds the AES transport key negotiated with the backend (RSA-OAEP handshake) and seals/opens envelopes.
///
/// The key is created unbound; the backend binds it to the account session on `verify-otp`/`refresh`, after which
/// it only works together with that session's access token. It is kept in the Keystore/Keychain.
class TransportSession {
  TransportSession(this._store, this._plainDio, {List<String>? pins}) : _pins = pins ?? AppConfig.rsaPins;

  final SecureStore _store;
  final Dio _plainDio;
  final List<String> _pins;

  Uint8List? _key;
  String? _kid;
  bool _bound = false;
  Completer<void>? _handshaking;

  String? get kid => _kid;
  Uint8List? get key => _key;
  bool get isBound => _bound;

  Future<void> load() async {
    final k = await _store.read(SecureStore.encKey);
    final kid = await _store.read(SecureStore.encKid);
    if (k != null && kid != null) {
      _key = base64Decode(k);
      _kid = kid;
      _bound = (await _store.read(SecureStore.encBound)) == '1';
    }
  }

  Future<void> ensure() async {
    if (_key == null) await load();
    if (_key == null) await handshake();
  }

  /// Single-flight RSA handshake.
  Future<void> handshake() async {
    if (_handshaking != null) return _handshaking!.future;
    final c = _handshaking = Completer<void>();
    c.future.ignore(); // concurrent callers await it; the initiating caller gets the error via rethrow
    try {
      final pk = await _plainDio.get<Map<String, dynamic>>('/crypto/public-key');
      final data = (pk.data?['data'] as Map?)?.cast<String, dynamic>();
      final pem = data?['publicKey'] as String?;
      if (pem == null) throw AppFailure.security;
      final fp = TransportCrypto.spkiFingerprint(pem);
      if (_pins.isNotEmpty && !_pins.contains(fp)) {
        throw const AppFailure('KEY_PIN_MISMATCH', 'هویت سرور تأیید نشد. ارتباط به‌دلیل امنیتی قطع شد.');
      }
      if (_pins.isEmpty) {
        if (AppConfig.trustOnFirstUse) {
          final seen = await _store.read(SecureStore.tofuPin);
          if (seen == null) {
            await _store.write(SecureStore.tofuPin, fp);
          } else if (seen != fp) {
            throw const AppFailure('KEY_PIN_MISMATCH', 'هویت سرور تأیید نشد. ارتباط به‌دلیل امنیتی قطع شد.');
          }
        } else if (AppConfig.isRelease) {
          throw AppFailure.security;
        }
      }
      final key = TransportCrypto.randomBytes(32);
      final encKey = base64Encode(TransportCrypto.rsaOaepEncrypt(TransportCrypto.parseSpki(pem), key));
      final hs = await _plainDio.post<Map<String, dynamic>>('/crypto/handshake', data: {'encKey': encKey});
      final hd = (hs.data?['data'] as Map?)?.cast<String, dynamic>();
      final kid = hd?['kid'] as String?;
      final proof = hd?['proof'] as String?;
      if (kid == null || proof == null) throw AppFailure.security;
      if (!TransportCrypto.safeEquals(TransportCrypto.hmacB64Url(key, 'hs:$kid'), proof)) {
        throw const AppFailure('KEY_PROOF', 'هویت سرور تأیید نشد.');
      }
      _key = key;
      _kid = kid;
      _bound = false;
      await _store.write(SecureStore.encKey, base64Encode(key));
      await _store.write(SecureStore.encKid, kid);
      await _store.write(SecureStore.encBound, '0');
      c.complete();
    } catch (e, st) {
      c.completeError(e, st);
      rethrow;
    } finally {
      _handshaking = null;
    }
  }

  Future<void> markBound() async {
    _bound = true;
    await _store.write(SecureStore.encBound, '1');
  }

  Future<void> reset() async {
    _key = null;
    _kid = null;
    _bound = false;
    await _store.deleteAll([SecureStore.encKey, SecureStore.encKid, SecureStore.encBound]);
  }

  /// Builds a request envelope. AAD = `METHOD path|ts|n|kid`.
  SealedRequest seal(String method, String path, Object? payload) {
    final key = _key, kid = _kid;
    if (key == null || kid == null) throw StateError('transport not ready');
    final ts = DateTime.now().millisecondsSinceEpoch;
    final n = TransportCrypto.nonce();
    final d = TransportCrypto.sealJson(key, payload ?? const <String, dynamic>{}, '${method.toUpperCase()} $path|$ts|$n|$kid');
    return SealedRequest(kid: kid, nonce: n, envelope: {'v': 1, 'ts': ts, 'n': n, 'd': d});
  }

  /// Opens a response envelope (AAD = `resp|nonce`).
  dynamic openResponse(String nonce, Map<String, dynamic> body) {
    final key = _key;
    if (key == null) throw AppFailure.security;
    if (body['n'] != nonce) throw AppFailure.security;
    try {
      return TransportCrypto.openJson(key, body['d'] as String, 'resp|$nonce');
    } catch (e) {
      if (kDebugMode) debugPrint('transport: response authentication failed');
      throw AppFailure.security;
    }
  }

  /// Socket.IO auth payload: sig = HMAC(K, "ws|ts|nonce|kid").
  Map<String, Object> socketAuth() {
    final key = _key, kid = _kid;
    if (key == null || kid == null) throw StateError('transport not ready');
    final ts = DateTime.now().millisecondsSinceEpoch;
    final n = TransportCrypto.nonce();
    return {'kid': kid, 'ts': ts, 'nonce': n, 'sig': TransportCrypto.hmacB64Url(key, 'ws|$ts|$n|$kid')};
  }
}

class SealedRequest {
  const SealedRequest({required this.kid, required this.nonce, required this.envelope});
  final String kid;
  final String nonce;
  final Map<String, Object> envelope;
}
