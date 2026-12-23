import 'dart:io';

import 'package:package_info_plus/package_info_plus.dart';

import '../../../core/network/api_client.dart';
import '../../../core/storage/encrypted_cache.dart';
import '../../../core/storage/secure_store.dart';
import '../../../shared/models/json.dart';
import '../domain/user.dart';

class OtpSent {
  const OtpSent({required this.expiresIn, required this.resendIn, this.resendsLeft});
  final int expiresIn;
  final int resendIn;

  /// Remaining resends for this network (backend caps resends per IP).
  final int? resendsLeft;
}

class AuthRepository {
  AuthRepository(this._api, this._store, this._cache);
  final ApiClient _api;
  final SecureStore _store;
  final EncryptedCache _cache;

  static OtpSent _sent(Object? raw) {
    final j = asJson(raw);
    return OtpSent(expiresIn: integer(j['expiresIn'], 120), resendIn: integer(j['cooldown'], 60), resendsLeft: intOrNull(j['remaining']));
  }

  Future<OtpSent> sendOtp(String phone) async => _sent(await _api.post<Object?>('/auth/send-otp', body: {'phone': phone}));
  Future<OtpSent> resendOtp(String phone) async => _sent(await _api.post<Object?>('/auth/resend-otp', body: {'phone': phone}));

  /// Verifies the code; registers this installation (label, platform, version) and binds the transport key.
  Future<({Me user, bool isNew})> verifyOtp(String phone, String code) async {
    final info = await PackageInfo.fromPlatform();
    final data = asJson(
      await _api.post<Object?>(
        '/auth/verify-otp',
        body: {
          'phone': phone,
          'code': code,
          'device': {
            'label': Platform.isIOS ? 'iPhone' : 'Android',
            'platform': Platform.isIOS ? 'ios' : 'android',
            'appVersion': '${info.version}+${info.buildNumber}',
          },
        },
      ),
    );
    await _api.tokens.save(data);
    await _api.transport.markBound();
    final u = asJson(data['user']);
    await _store.write(SecureStore.userId, str(u['id']));
    return (user: await me(), isNew: boolean(data['isNew']));
  }

  Future<Me> me() async => Me.fromJson(asJson(await _api.get<Object?>('/auth/me')));

  Future<List<String>> avatarPresets() async => strList(asJson(await _api.get<Object?>('/users/avatars/presets'))['presets']);

  Future<Me> completeProfile({required String firstName, String? lastName, String? avatarPreset, String? avatarBase64}) async {
    await _api.post<Object?>(
      '/auth/complete-profile',
      body: {
        'firstName': firstName,
        if (lastName != null && lastName.isNotEmpty) 'lastName': lastName,
        if (avatarPreset != null) 'avatarPreset': avatarPreset,
        if (avatarBase64 != null) 'avatarBase64': avatarBase64,
      },
    );
    return me();
  }

  Future<void> uploadAvatar(String base64) => _api.put<Object?>('/users/me/avatar', body: {'avatarBase64': base64});

  /// Decrypted avatar bytes (the server stores it encrypted and re-encodes it to WebP).
  Future<String?> avatarData(String userId) async => strOrNull(asJson(await _api.get<Object?>('/users/$userId/avatar'))['dataBase64']);

  Future<List<SessionInfo>> sessions() async => asJsonList(await _api.get<Object?>('/auth/sessions')).map(SessionInfo.fromJson).toList();
  Future<void> revokeSession(String id) => _api.delete<Object?>('/auth/sessions/$id');

  Future<bool> hasSession() => _api.tokens.hasSession();

  Future<void> logout() async {
    try {
      await _api.post<Object?>('/auth/logout');
    } catch (_) {
      // best effort: local data is wiped regardless
    }
    await clearLocal();
  }

  Future<void> clearLocal() async {
    await _api.tokens.clear();
    await _api.transport.reset();
    await _store.clearSession();
    await _cache.wipe();
  }
}
