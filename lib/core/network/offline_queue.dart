import 'dart:async';
import 'dart:math';

import '../errors/app_failure.dart';
import '../storage/encrypted_cache.dart';
import 'api_client.dart';

/// A replayable request. Only naturally idempotent operations are queued (favorite on/off, rating upsert):
/// replaying them twice has the same effect as once, so no idempotency key is needed on the server.
/// Room commands, chat messages, payments and room creation are never queued.
class QueuedOp {
  const QueuedOp({required this.key, required this.method, required this.path, this.body, required this.createdAt, this.ttl = const Duration(hours: 24)});

  /// Coalescing key: a newer op with the same key replaces the older one (e.g. favorite toggled twice offline).
  final String key;
  final String method;
  final String path;
  final Map<String, dynamic>? body;
  final DateTime createdAt;
  final Duration ttl;

  bool get expired => DateTime.now().isAfter(createdAt.add(ttl));

  Map<String, dynamic> toJson() => {'key': key, 'method': method, 'path': path, 'body': body, 'at': createdAt.toIso8601String(), 'ttl': ttl.inSeconds};

  static QueuedOp fromJson(Map<String, dynamic> j) => QueuedOp(
    key: j['key'] as String,
    method: j['method'] as String,
    path: j['path'] as String,
    body: (j['body'] as Map?)?.cast<String, dynamic>(),
    createdAt: DateTime.parse(j['at'] as String),
    ttl: Duration(seconds: (j['ttl'] as num).toInt()),
  );
}

class OfflineQueue {
  OfflineQueue(this._api, this._cache);
  final ApiClient _api;
  final EncryptedCache _cache;
  final List<QueuedOp> _ops = [];
  bool _loaded = false;
  bool _draining = false;
  int _failures = 0;
  Timer? _retry;

  static const _storeKey = 'offline_queue';
  static const allowedPrefixes = ['/movies/'];

  int get length => _ops.length;

  Future<void> _load() async {
    if (_loaded) return;
    _loaded = true;
    final raw = await _cache.get<List<dynamic>>(_storeKey);
    if (raw != null) {
      _ops.addAll(raw.whereType<Map>().map((e) => QueuedOp.fromJson(e.cast<String, dynamic>())).where((o) => !o.expired));
    }
  }

  Future<void> _save() => _cache.put(_storeKey, _ops.map((e) => e.toJson()).toList(), ttl: const Duration(days: 2));

  /// Runs [op] now; if the device is offline it is queued (FIFO order, coalesced by key) and replayed later.
  Future<bool> runOrQueue(QueuedOp op) async {
    if (!allowedPrefixes.any(op.path.startsWith)) throw ArgumentError('operation is not queueable: ${op.path}');
    try {
      await _api.request<Object?>(op.method, op.path, data: op.body);
      return true;
    } on AppFailure catch (f) {
      if (!f.isNetwork) rethrow;
      await _load();
      _ops.removeWhere((o) => o.key == op.key);
      _ops.add(op);
      await _save();
      return false;
    }
  }

  /// Replays queued ops in order. Stops at the first network failure and backs off (exponential + jitter).
  /// Business errors (e.g. the movie no longer exists) drop that op; auth is revalidated by [ApiClient].
  Future<void> drain() async {
    if (_draining) return;
    _draining = true;
    try {
      await _load();
      _ops.removeWhere((o) => o.expired);
      while (_ops.isNotEmpty) {
        final op = _ops.first;
        try {
          await _api.request<Object?>(op.method, op.path, data: op.body);
          _ops.removeAt(0);
          _failures = 0;
        } on AppFailure catch (f) {
          if (f.isNetwork || f.isRateLimited) {
            _failures++;
            final base = min(60000, 1000 * pow(2, min(_failures, 6)).toInt());
            _retry?.cancel();
            _retry = Timer(Duration(milliseconds: base ~/ 2 + Random().nextInt(base ~/ 2 + 1)), () => unawaited(drain()));
            break;
          }
          if (f.isAuth) break; // session gone; the op will expire on its own
          _ops.removeAt(0);
        }
      }
      await _save();
    } finally {
      _draining = false;
    }
  }

  Future<void> clear() async {
    _ops.clear();
    _retry?.cancel();
    await _cache.remove(_storeKey);
  }
}
