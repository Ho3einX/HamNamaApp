import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Platform-backed secret storage (Android Keystore / iOS Keychain).
/// Only small secrets live here: tokens, the transport key, the local cache key, the installation id.
class SecureStore {
  /// [namespace] separates several accounts in tests; the app uses the default.
  SecureStore([FlutterSecureStorage? storage, this.namespace = ''])
    : _s =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(resetOnError: true),
            iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device, synchronizable: false),
          );

  final FlutterSecureStorage _s;
  final String namespace;
  final Map<String, String?> _memo = {};

  static const accessToken = 'auth.access';
  static const refreshToken = 'auth.refresh';
  static const accessExpiry = 'auth.access_exp';
  static const encKey = 'enc.key';
  static const encKid = 'enc.kid';
  static const encBound = 'enc.bound';
  static const tofuPin = 'enc.tofu_pin';
  static const installationId = 'device.installation_id';
  static const cacheKey = 'cache.key';
  static const userId = 'auth.user_id';

  Future<String?> read(String key) async {
    if (_memo.containsKey(key)) return _memo[key];
    final v = await _s.read(key: '$namespace$key');
    _memo[key] = v;
    return v;
  }

  Future<void> write(String key, String? value) async {
    _memo[key] = value;
    if (value == null) {
      await _s.delete(key: '$namespace$key');
    } else {
      await _s.write(key: '$namespace$key', value: value);
    }
  }

  Future<void> deleteAll(Iterable<String> keys) async {
    for (final k in keys) {
      await write(k, null);
    }
  }

  /// Removes everything tied to the signed-in account (keeps the installation id).
  Future<void> clearSession() =>
      deleteAll([accessToken, refreshToken, accessExpiry, encKey, encKid, encBound, userId, cacheKey]);
}
