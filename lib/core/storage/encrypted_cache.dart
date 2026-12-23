import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import '../security/transport_crypto.dart';
import 'secure_store.dart';

/// Small AES-256-GCM encrypted key/value cache on disk (catalog pages, profile, room info for offline display).
/// The key lives in the Keystore/Keychain and is rotated on logout, which makes old files unreadable.
/// Each entry is bound to its own name through the GCM additional data, so files cannot be swapped.
class EncryptedCache {
  EncryptedCache(this._store, {Directory? dir}) : _dirOverride = dir;

  final SecureStore _store;
  final Directory? _dirOverride;
  Uint8List? _key;
  Directory? _dir;

  Future<Uint8List> _getKey() async {
    if (_key != null) return _key!;
    final existing = await _store.read(SecureStore.cacheKey);
    if (existing != null) return _key = base64Decode(existing);
    final k = TransportCrypto.randomBytes(32);
    await _store.write(SecureStore.cacheKey, base64Encode(k));
    return _key = k;
  }

  Future<Directory> _getDir() async {
    if (_dir != null) return _dir!;
    final base = _dirOverride ?? await getApplicationSupportDirectory();
    final d = Directory('${base.path}/enc_cache');
    if (!d.existsSync()) d.createSync(recursive: true);
    return _dir = d;
  }

  String _fileName(String key) => TransportCrypto.base64Url(utf8.encode(key));

  Future<void> put(String key, Object? value, {Duration ttl = const Duration(days: 3)}) async {
    final payload = {'v': value, 'exp': DateTime.now().add(ttl).millisecondsSinceEpoch};
    final blob = TransportCrypto.seal(await _getKey(), Uint8List.fromList(utf8.encode(jsonEncode(payload))), 'cache:$key');
    final f = File('${(await _getDir()).path}/${_fileName(key)}');
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsBytes(blob, flush: true);
    await tmp.rename(f.path);
  }

  Future<T?> get<T>(String key) async {
    try {
      final f = File('${(await _getDir()).path}/${_fileName(key)}');
      if (!f.existsSync()) return null;
      final plain = TransportCrypto.open(await _getKey(), await f.readAsBytes(), 'cache:$key');
      final m = jsonDecode(utf8.decode(plain)) as Map<String, dynamic>;
      if ((m['exp'] as int) < DateTime.now().millisecondsSinceEpoch) {
        await f.delete();
        return null;
      }
      return m['v'] as T?;
    } catch (_) {
      return null; // tampered, wrong key or corrupt: treat as a miss
    }
  }

  Future<void> remove(String key) async {
    final f = File('${(await _getDir()).path}/${_fileName(key)}');
    if (f.existsSync()) await f.delete();
  }

  /// Deletes every entry and forgets the key (logout).
  Future<void> wipe() async {
    final d = await _getDir();
    if (d.existsSync()) await d.delete(recursive: true);
    _dir = null;
    _key = null;
    await _store.write(SecureStore.cacheKey, null);
  }
}
