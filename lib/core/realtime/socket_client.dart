import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../config/app_config.dart';
import '../errors/app_failure.dart';
import '../network/api_client.dart';
import '../security/transport_crypto.dart';

enum SocketStatus { idle, connecting, connected, reconnecting, offline, failed }

class RealtimeEvent {
  const RealtimeEvent(this.name, this.data);
  final String name;
  final dynamic data;
}

/// Encrypted, authenticated Socket.IO client for the `/rooms` namespace.
///
/// * Websocket transport only; every frame is AES-GCM sealed (AAD binds event + direction).
/// * A fresh auth payload (token + HMAC over a new nonce) is built for every connection attempt, so automatic
///   reconnection is done here (exponential backoff with jitter) instead of by the library.
/// * Client frames carry a strictly increasing `seq` (server rejects replays).
class SocketClient {
  SocketClient(this._api, {this.namespace = '/rooms', String? baseUrl}) : _baseUrl = baseUrl ?? AppConfig.apiBaseUrl;

  final String _baseUrl;

  final ApiClient _api;
  final String namespace;

  io.Socket? _socket;
  int _seq = 0;
  int _attempt = 0;
  bool _wanted = false;
  Timer? _retry;

  final _events = StreamController<RealtimeEvent>.broadcast();
  final _status = StreamController<SocketStatus>.broadcast();
  SocketStatus _current = SocketStatus.idle;

  Stream<RealtimeEvent> get events => _events.stream;
  Stream<SocketStatus> get statusStream => _status.stream;
  SocketStatus get status => _current;
  bool get isConnected => _current == SocketStatus.connected;

  void _set(SocketStatus s) {
    if (_current == s) return;
    _current = s;
    _status.add(s);
  }

  Future<void> connect() async {
    _wanted = true;
    if (_socket != null || _current == SocketStatus.connecting) return;
    await _open();
  }

  Future<void> _open() async {
    if (!_wanted) return;
    _set(_attempt == 0 ? SocketStatus.connecting : SocketStatus.reconnecting);
    try {
      await _api.transport.ensure();
      final token = await _api.tokens.accessToken();
      if (token == null) {
        _set(SocketStatus.failed);
        return;
      }
      final auth = <String, Object>{..._api.transport.socketAuth(), 'token': token, 'deviceId': await _api.installationId()};
      _seq = 0;
      final s = io.io(
        '$_baseUrl$namespace',
        io.OptionBuilder()
            .setTransports(['websocket'])
            .setAuth(auth)
            .disableAutoConnect()
            .disableReconnection()
            .enableForceNew()
            .setTimeout(10000)
            .build(),
      );
      _socket = s;
      s.onConnect((_) {
        _attempt = 0;
        _set(SocketStatus.connected);
        _events.add(const RealtimeEvent('_connected', null));
      });
      s.onConnectError((err) => unawaited(_handleConnectError(err)));
      s.onDisconnect((reason) {
        _events.add(RealtimeEvent('_disconnected', reason));
        _drop();
        // 'io server disconnect' = kicked by the server (ban, revoked session): still retry, auth will decide.
        _schedule();
      });
      s.onAny((event, data) {
        if (event.startsWith('connect') || event == 'disconnect') return;
        final key = _api.transport.key;
        if (key == null || data is! Map || data['d'] is! String) return;
        try {
          _events.add(RealtimeEvent(event, TransportCrypto.openJson(key, data['d'] as String, 'ws>$event')));
        } catch (_) {
          if (kDebugMode) debugPrint('socket: dropped unauthenticated frame for $event');
        }
      });
      s.connect();
    } on AppFailure catch (f) {
      _set(f.isNetwork ? SocketStatus.offline : SocketStatus.failed);
      _drop();
      _schedule();
    }
  }

  Future<void> _handleConnectError(dynamic err) async {
    final code = err is Map ? ((err['data'] as Map?)?['code'] ?? err['message'])?.toString() : err?.toString();
    _drop();
    if (!_wanted) return;
    try {
      if (code == 'TOKEN_EXPIRED' || code == 'UNAUTHORIZED') {
        if (!await _api.refreshSession()) {
          _set(SocketStatus.failed);
          _api.onSessionExpired?.call(AppFailure(code ?? 'UNAUTHORIZED', AppFailure.messageFor('UNAUTHORIZED')));
          return;
        }
      } else if (code == 'ENC_KEY_EXPIRED' || code == 'ENC_INVALID') {
        await _api.transport.reset();
        await _api.transport.handshake();
        if (!await _api.refreshSession(force: true)) {
          _set(SocketStatus.failed);
          return;
        }
      } else if (code == 'USER_BANNED' || code == 'IP_BANNED' || code == 'DEVICE_BANNED') {
        _set(SocketStatus.failed);
        _events.add(RealtimeEvent('_banned', code));
        return;
      } else if (code == 'PROFILE_REQUIRED') {
        _set(SocketStatus.failed);
        return;
      }
    } catch (_) {
      // offline while refreshing: fall through to the backoff
    }
    _set(SocketStatus.offline);
    _schedule();
  }

  void _schedule() {
    if (!_wanted) return;
    _retry?.cancel();
    final base = min(30000, 500 * pow(2, min(_attempt, 6)).toInt());
    final delay = Duration(milliseconds: base ~/ 2 + Random().nextInt(base ~/ 2 + 1));
    _attempt++;
    _retry = Timer(delay, () => unawaited(_open()));
  }

  /// Forces an immediate reconnect (e.g. app returned to foreground, network came back).
  void kick() {
    if (!_wanted || isConnected) return;
    _retry?.cancel();
    _attempt = 0;
    _drop();
    unawaited(_open());
  }

  void _drop() {
    final s = _socket;
    _socket = null;
    if (s != null) {
      s.clearListeners();
      s.dispose();
    }
    if (_current == SocketStatus.connected) _set(SocketStatus.reconnecting);
  }

  /// Emits an encrypted event and waits for the server's acknowledgement.
  Future<dynamic> emit(String event, Map<String, dynamic> data, {Duration timeout = const Duration(seconds: 8)}) {
    final s = _socket;
    final key = _api.transport.key;
    if (s == null || !isConnected || key == null) {
      return Future.error(const AppFailure('OFFLINE', 'ارتباط لحظه‌ای برقرار نیست. در حال اتصال مجدد…'));
    }
    final frame = {'d': TransportCrypto.sealJson(key, {'seq': ++_seq, 'data': data}, 'ws<$event')};
    final c = Completer<dynamic>();
    s.emitWithAck(
      event,
      frame,
      ack: (dynamic res) {
        if (c.isCompleted) return;
        try {
          final r = res is List && res.isNotEmpty ? res.first : res;
          final opened = TransportCrypto.openJson(key, (r as Map)['d'] as String, 'ws>$event:ack') as Map;
          if (opened['ok'] == true) {
            c.complete(opened['data']);
          } else {
            final e = (opened['error'] as Map?) ?? const {};
            final code = (e['code'] as String?) ?? 'UNKNOWN';
            c.completeError(AppFailure(code, (e['message'] as String?) ?? AppFailure.messageFor(code),
                details: (e['details'] as Map?)?.cast<String, dynamic>()));
          }
        } catch (_) {
          c.completeError(AppFailure.security);
        }
      },
    );
    return c.future.timeout(timeout, onTimeout: () => throw AppFailure.timeout);
  }

  Future<void> disconnect() async {
    _wanted = false;
    _retry?.cancel();
    _drop();
    _set(SocketStatus.idle);
  }

  void dispose() {
    unawaited(disconnect());
    _events.close();
    _status.close();
  }
}
