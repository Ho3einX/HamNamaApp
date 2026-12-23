import '../storage/secure_store.dart';

/// Access/refresh tokens in the Keystore/Keychain. Never logged, never in shared preferences.
class TokenStore {
  TokenStore(this._s);
  final SecureStore _s;

  Future<String?> accessToken() => _s.read(SecureStore.accessToken);
  Future<String?> refreshToken() => _s.read(SecureStore.refreshToken);
  Future<bool> hasSession() async => (await refreshToken()) != null;

  Future<void> save(Map<String, dynamic> t) async {
    await _s.write(SecureStore.accessToken, t['accessToken'] as String);
    await _s.write(SecureStore.refreshToken, t['refreshToken'] as String);
    final exp = t['expiresIn'];
    if (exp is num) {
      await _s.write(SecureStore.accessExpiry, DateTime.now().add(Duration(seconds: exp.toInt())).toIso8601String());
    }
  }

  Future<void> clear() => _s.deleteAll([SecureStore.accessToken, SecureStore.refreshToken, SecureStore.accessExpiry]);
}
