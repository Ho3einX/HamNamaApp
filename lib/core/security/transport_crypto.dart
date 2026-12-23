import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

/// Cryptographic primitives of the HamNma transport protocol (see backend docs/ENCRYPTION.md):
/// RSA-OAEP-SHA256 key exchange, AES-256-GCM envelopes (iv12 | tag16 | ciphertext), HMAC-SHA256 proofs.
abstract final class TransportCrypto {
  static final Random _rng = Random.secure();

  static Uint8List randomBytes(int n) => Uint8List.fromList(List<int>.generate(n, (_) => _rng.nextInt(256)));

  static String base64Url(List<int> b) => base64UrlEncode(b).replaceAll('=', '');

  static String nonce() => base64Url(randomBytes(16));

  // ------------------------------------------------------------------ RSA

  /// DER bytes of a PEM "PUBLIC KEY" (SPKI).
  static Uint8List pemToDer(String pem) {
    final body = pem
        .replaceAll(RegExp(r'-----BEGIN [A-Z ]+-----'), '')
        .replaceAll(RegExp(r'-----END [A-Z ]+-----'), '')
        .replaceAll(RegExp(r'\s'), '');
    return base64Decode(body);
  }

  /// base64(SHA-256(SPKI DER)) — identical to the backend's `sha256` fingerprint.
  static String spkiFingerprint(String pem) => base64Encode(SHA256Digest().process(pemToDer(pem)));

  static RSAPublicKey parseSpki(String pem) {
    final r = _Der(pemToDer(pem));
    final spki = r.read(0x30);
    final s = _Der(spki);
    s.read(0x30); // AlgorithmIdentifier
    final bitString = s.read(0x03);
    if (bitString.isEmpty || bitString[0] != 0) throw const FormatException('bad SPKI bit string');
    final rsa = _Der(_Der(bitString.sublist(1)).read(0x30));
    final modulus = _bigInt(rsa.read(0x02));
    final exponent = _bigInt(rsa.read(0x02));
    if (modulus.bitLength < 2048) throw const FormatException('RSA key too small');
    return RSAPublicKey(modulus, exponent);
  }

  static Uint8List rsaOaepEncrypt(RSAPublicKey key, Uint8List data) {
    final enc = OAEPEncoding.withSHA256(RSAEngine())..init(true, PublicKeyParameter<RSAPublicKey>(key));
    return enc.process(data);
  }

  // ------------------------------------------------------------------ AES-GCM

  static Uint8List seal(Uint8List key, Uint8List plaintext, String aad) {
    final iv = randomBytes(12);
    final gcm = GCMBlockCipher(AESEngine())..init(true, AEADParameters(KeyParameter(key), 128, iv, utf8.encode(aad)));
    final out = gcm.process(plaintext); // ciphertext || tag
    final ct = out.sublist(0, out.length - 16);
    final tag = out.sublist(out.length - 16);
    return Uint8List.fromList([...iv, ...tag, ...ct]);
  }

  /// Throws [InvalidCipherTextException]/[ArgumentError] when authentication fails.
  static Uint8List open(Uint8List key, Uint8List blob, String aad) {
    if (blob.length < 28) throw const FormatException('ciphertext too short');
    final iv = blob.sublist(0, 12);
    final tag = blob.sublist(12, 28);
    final ct = blob.sublist(28);
    final gcm = GCMBlockCipher(AESEngine())..init(false, AEADParameters(KeyParameter(key), 128, iv, utf8.encode(aad)));
    return gcm.process(Uint8List.fromList([...ct, ...tag]));
  }

  static String sealJson(Uint8List key, Object? value, String aad) =>
      base64Encode(seal(key, Uint8List.fromList(utf8.encode(jsonEncode(value))), aad));

  static dynamic openJson(Uint8List key, String b64, String aad) => jsonDecode(utf8.decode(open(key, base64Decode(b64), aad)));

  // ------------------------------------------------------------------ HMAC

  static String hmacB64Url(Uint8List key, String message) {
    final h = HMac(SHA256Digest(), 64)..init(KeyParameter(key));
    return base64Url(h.process(Uint8List.fromList(utf8.encode(message))));
  }

  /// Constant-time comparison.
  static bool safeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  static BigInt _bigInt(Uint8List bytes) {
    var r = BigInt.zero;
    for (final b in bytes) {
      r = (r << 8) | BigInt.from(b);
    }
    return r;
  }
}

/// Minimal strict DER reader (only what SPKI parsing needs).
class _Der {
  _Der(this._b);
  final Uint8List _b;
  int _i = 0;

  Uint8List read(int tag) {
    if (_i >= _b.length || _b[_i] != tag) throw FormatException('DER: expected tag $tag');
    _i++;
    var len = _b[_i++];
    if (len & 0x80 != 0) {
      final n = len & 0x7f;
      if (n == 0 || n > 4) throw const FormatException('DER: bad length');
      len = 0;
      for (var k = 0; k < n; k++) {
        len = (len << 8) | _b[_i++];
      }
    }
    if (_i + len > _b.length) throw const FormatException('DER: truncated');
    final v = Uint8List.sublistView(_b, _i, _i + len);
    _i += len;
    return v;
  }
}
