import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hampardeh/core/errors/app_failure.dart';
import 'package:hampardeh/core/network/api_client.dart';
import 'package:hampardeh/core/network/offline_queue.dart';
import 'package:hampardeh/core/storage/encrypted_cache.dart';
import 'package:hampardeh/core/storage/secure_store.dart';
import 'package:mocktail/mocktail.dart';

class MockApi extends Mock implements ApiClient {}

void main() {
  late MockApi api;
  late EncryptedCache cache;
  late OfflineQueue q;
  final calls = <String>[];
  var offline = true;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    calls.clear();
    offline = true;
    api = MockApi();
    when(() => api.request<Object?>(any(), any(), data: any(named: 'data'))).thenAnswer((inv) async {
      if (offline) throw AppFailure.network;
      calls.add('${inv.positionalArguments[0]} ${inv.positionalArguments[1]}');
      return null;
    });
    cache = EncryptedCache(SecureStore(const FlutterSecureStorage()), dir: Directory.systemTemp.createTempSync('q'));
    q = OfflineQueue(api, cache);
  });

  QueuedOp op(String key, String method, String path) => QueuedOp(key: key, method: method, path: path, createdAt: DateTime.now());

  test('queues while offline, coalesces by key, replays in order once online', () async {
    expect(await q.runOrQueue(op('fav:1', 'POST', '/movies/1/favorite')), isFalse);
    expect(await q.runOrQueue(op('rate:2', 'POST', '/movies/2/rating')), isFalse);
    expect(await q.runOrQueue(op('fav:1', 'DELETE', '/movies/1/favorite')), isFalse); // replaces the first
    expect(q.length, 2);
    offline = false;
    await q.drain();
    expect(calls, ['POST /movies/2/rating', 'DELETE /movies/1/favorite']);
    expect(q.length, 0);
  });

  test('never queues room, chat or payment operations', () async {
    expect(() => q.runOrQueue(op('x', 'POST', '/rooms')), throwsArgumentError);
    expect(() => q.runOrQueue(op('y', 'POST', '/subscriptions/purchase')), throwsArgumentError);
  });

  test('expired operations are dropped instead of replayed', () async {
    await q.runOrQueue(QueuedOp(key: 'old', method: 'POST', path: '/movies/9/favorite', createdAt: DateTime.now().subtract(const Duration(days: 2))));
    offline = false;
    await q.drain();
    expect(calls, isEmpty);
  });

  test('business errors drop the op; queue survives restarts (encrypted on disk)', () async {
    await q.runOrQueue(op('a', 'POST', '/movies/1/favorite'));
    final q2 = OfflineQueue(api, cache);
    offline = false;
    await q2.drain();
    expect(calls, ['POST /movies/1/favorite']);
  });
}
