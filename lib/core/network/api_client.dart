import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';
import 'package:pointycastle/export.dart' show SHA256Digest;

import '../config/app_config.dart';
import '../errors/app_failure.dart';
import 'transport_session.dart';
import 'token_store.dart';

/// Single entry point for REST calls.
///
/// * Every call is sealed with the session transport key (AES-256-GCM) and opened on return.
/// * Access tokens are refreshed once on expiry (single-flight); the transport key is re-negotiated and re-bound
///   when the backend reports it expired.
/// * Backend envelopes `{ok, data}` / `{ok:false, error:{code,message}}` are unwrapped into data or [AppFailure].
class ApiClient {
  ApiClient({required this.transport, required this.tokens, required this.installationId, Dio? dio, this.onSessionExpired})
    : dio = dio ?? createDio();

  final Dio dio;
  final TransportSession transport;
  final TokenStore tokens;
  final Future<String> Function() installationId;
  void Function(AppFailure reason)? onSessionExpired;

  Completer<bool>? _refreshing;

  static const _publicPaths = {'/auth/send-otp', '/auth/resend-otp', '/auth/verify-otp', '/auth/refresh'};

  static Dio createDio() {
    final d = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: const Duration(seconds: 12),
        sendTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 25),
        responseType: ResponseType.json,
        contentType: Headers.jsonContentType,
        validateStatus: (_) => true, // the backend envelope carries the error; we map it ourselves
        headers: {'Accept': 'application/json'},
      ),
    );
    final pins = AppConfig.tlsPinList;
    d.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () {
        final c = HttpClient()
          ..idleTimeout = const Duration(seconds: 15)
          ..connectionTimeout = const Duration(seconds: 12);
        // Never accept invalid certificates.
        c.badCertificateCallback = (cert, host, port) => false;
        return c;
      },
      validateCertificate: pins.isEmpty
          ? null
          : (cert, host, port) {
              if (cert == null) return false;
              final fp = base64Encode(SHA256Digest().process(cert.der));
              return pins.contains(fp);
            },
    );
    return d;
  }

  Future<T> get<T>(String path, {Map<String, dynamic>? query, CancelToken? cancel}) =>
      request<T>('GET', path, data: query, cancel: cancel);
  Future<T> post<T>(String path, {Object? body, CancelToken? cancel}) => request<T>('POST', path, data: body, cancel: cancel);
  Future<T> put<T>(String path, {Object? body, CancelToken? cancel}) => request<T>('PUT', path, data: body, cancel: cancel);
  Future<T> patch<T>(String path, {Object? body, CancelToken? cancel}) => request<T>('PATCH', path, data: body, cancel: cancel);
  Future<T> delete<T>(String path, {Map<String, dynamic>? query, CancelToken? cancel}) =>
      request<T>('DELETE', path, data: query, cancel: cancel);

  Future<T> request<T>(String method, String path, {Object? data, CancelToken? cancel}) async {
    var refreshed = false;
    var rekeyed = false;
    for (var attempt = 0; attempt < 4; attempt++) {
      try {
        final r = await _send(method, path, data, cancel);
        return r as T;
      } on AppFailure catch (f) {
        final isPublic = _publicPaths.contains(path);
        if (f.code == 'TOKEN_EXPIRED' && !refreshed && !isPublic) {
          refreshed = true;
          if (await refreshSession()) continue;
          onSessionExpired?.call(f);
          rethrow;
        }
        if ((f.code == 'ENC_KEY_EXPIRED' || (f.code == 'ENC_INVALID' && !isPublic)) && !rekeyed) {
          rekeyed = true;
          await transport.reset();
          await transport.handshake();
          // A fresh key must be bound to the account session before authenticated calls work again.
          if (await tokens.hasSession() && !isPublic) {
            if (!await refreshSession(force: true)) {
              onSessionExpired?.call(f);
              rethrow;
            }
          }
          continue;
        }
        if (f.code == 'ENC_REPLAY' && attempt == 0) continue; // clock/nonce race: one fresh attempt
        if ((f.code == 'UNAUTHORIZED' || f.code == 'SESSION_REVOKED') && !isPublic) onSessionExpired?.call(f);
        rethrow;
      }
    }
    throw AppFailure.unknown;
  }

  Future<dynamic> _send(String method, String path, Object? data, CancelToken? cancel) async {
    await transport.ensure();
    final isPublic = _publicPaths.contains(path);
    final sealed = transport.seal(method, path, data);
    final headers = <String, dynamic>{'X-Enc-Kid': sealed.kid, 'X-Device-Id': await installationId()};
    final access = isPublic ? null : await tokens.accessToken();
    if (access != null) headers['Authorization'] = 'Bearer $access';
    final hasBody = method == 'POST' || method == 'PUT' || method == 'PATCH';
    if (!hasBody) {
      headers['X-Enc-Query'] = base64UrlEncode(utf8.encode(jsonEncode(sealed.envelope))).replaceAll('=', '');
    }
    final Response<dynamic> res;
    try {
      res = await dio.request<dynamic>(
        path,
        data: hasBody ? sealed.envelope : null,
        cancelToken: cancel,
        options: Options(method: method, headers: headers),
      );
    } on DioException catch (e) {
      throw _mapDio(e);
    }
    var body = res.data;
    if (body is Map && body['v'] == 1 && body['d'] is String) {
      body = transport.openResponse(sealed.nonce, body.cast<String, dynamic>());
    }
    if (body is! Map) throw AppFailure.invalidResponse;
    if (body['ok'] == true) return body['data'];
    final err = (body['error'] as Map?)?.cast<String, dynamic>() ?? const {};
    final code = (err['code'] as String?) ?? 'HTTP_${res.statusCode}';
    final retryAfter = int.tryParse(res.headers.value('retry-after') ?? '');
    throw AppFailure(
      code,
      (err['message'] as String?) ?? AppFailure.messageFor(code),
      status: res.statusCode,
      details: (err['details'] as Map?)?.cast<String, dynamic>(),
      retryAfter: retryAfter == null ? null : Duration(seconds: retryAfter),
    );
  }

  /// Rotates the refresh token. Binds the current transport key to the new session. Single-flight.
  Future<bool> refreshSession({bool force = false}) async {
    if (_refreshing != null) return _refreshing!.future;
    final c = _refreshing = Completer<bool>();
    try {
      final rt = await tokens.refreshToken();
      if (rt == null) {
        c.complete(false);
        return false;
      }
      final data = await _send('POST', '/auth/refresh', {'refreshToken': rt}, null) as Map;
      await tokens.save(data.cast<String, dynamic>());
      await transport.markBound();
      c.complete(true);
      return true;
    } on AppFailure catch (f) {
      if (f.isNetwork) {
        c.complete(false);
        rethrow; // keep the session; we are just offline
      }
      await tokens.clear();
      c.complete(false);
      return false;
    } catch (_) {
      c.complete(false);
      return false;
    } finally {
      _refreshing = null;
    }
  }

  static AppFailure _mapDio(DioException e) {
    if (kDebugMode) debugPrint('http: ${e.type}');
    return switch (e.type) {
      DioExceptionType.connectionTimeout || DioExceptionType.sendTimeout || DioExceptionType.receiveTimeout => AppFailure.timeout,
      DioExceptionType.badCertificate => AppFailure.security,
      DioExceptionType.cancel => const AppFailure('CANCELLED', 'درخواست لغو شد.'),
      _ => AppFailure.network,
    };
  }
}
