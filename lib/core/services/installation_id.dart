import '../security/transport_crypto.dart';
import '../storage/secure_store.dart';

/// Random per-installation identifier sent as `X-Device-Id`. It is NOT a hardware identity and can be reset by
/// reinstalling; the backend treats it as one signal among others (IP, phone, session history).
class InstallationId {
  InstallationId(this._store);
  final SecureStore _store;
  String? _value;

  Future<String> get() async {
    if (_value != null) return _value!;
    final existing = await _store.read(SecureStore.installationId);
    if (existing != null && RegExp(r'^[A-Za-z0-9_-]{16,128}$').hasMatch(existing)) return _value = existing;
    final v = TransportCrypto.base64Url(TransportCrypto.randomBytes(24));
    await _store.write(SecureStore.installationId, v);
    return _value = v;
  }
}
