import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hampardeh/core/storage/encrypted_cache.dart';
import 'package:hampardeh/core/storage/secure_store.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('values are encrypted at rest and readable back', () async {
    final dir = Directory.systemTemp.createTempSync('c');
    final c = EncryptedCache(SecureStore(const FlutterSecureStorage()), dir: dir);
    await c.put('me', {'phone': '09121234567'});
    final raw = Directory('${dir.path}/enc_cache').listSync().whereType<File>().first.readAsBytesSync();
    expect(String.fromCharCodes(raw).contains('0912'), isFalse);
    expect((await c.get<Map<String, dynamic>>('me'))!['phone'], '09121234567');
  });

  test('entries are bound to their name (swapped files are rejected)', () async {
    final dir = Directory.systemTemp.createTempSync('c');
    final c = EncryptedCache(SecureStore(const FlutterSecureStorage()), dir: dir);
    await c.put('a', 1);
    await c.put('b', 2);
    final files = Directory('${dir.path}/enc_cache').listSync().whereType<File>().toList();
    final fa = files.firstWhere((f) => f.path.endsWith('YQ')), fb = files.firstWhere((f) => f.path.endsWith('Yg'));
    fa.writeAsBytesSync(fb.readAsBytesSync());
    expect(await c.get<int>('a'), isNull);
  });

  test('wipe on logout makes everything unreadable', () async {
    final c = EncryptedCache(SecureStore(const FlutterSecureStorage()), dir: Directory.systemTemp.createTempSync('c'));
    await c.put('x', 'secret');
    await c.wipe();
    expect(await c.get<String>('x'), isNull);
  });

  test('expired entries are not returned', () async {
    final c = EncryptedCache(SecureStore(const FlutterSecureStorage()), dir: Directory.systemTemp.createTempSync('c'));
    await c.put('x', 1, ttl: const Duration(milliseconds: -1));
    expect(await c.get<int>('x'), isNull);
  });
}
