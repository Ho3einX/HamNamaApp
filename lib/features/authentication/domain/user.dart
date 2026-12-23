import '../../../shared/models/json.dart';

/// Avatar reference: a server preset id, or an encrypted custom upload fetched via /users/:id/avatar.
class AvatarRef {
  const AvatarRef.preset(this.presetId) : custom = false, version = 0;
  const AvatarRef.custom(this.version) : custom = true, presetId = null;

  final bool custom;
  final String? presetId;
  final int version;

  static AvatarRef? fromJson(Object? raw) {
    final j = asJson(raw);
    if (j['type'] == 'custom') return AvatarRef.custom(integer(j['version'], 1));
    if (j['type'] == 'preset' && j['id'] != null) return AvatarRef.preset(str(j['id']));
    return null;
  }
}

class PublicUser {
  const PublicUser({required this.id, required this.firstName, this.lastName, this.avatar});
  final String id;
  final String firstName;
  final String? lastName;
  final AvatarRef? avatar;

  String get displayName => [firstName, if (lastName != null && lastName!.isNotEmpty) lastName].join(' ');
  String get initial => firstName.isEmpty ? '؟' : String.fromCharCode(firstName.runes.first);

  factory PublicUser.fromJson(Json j) =>
      PublicUser(id: str(j['id']), firstName: str(j['firstName'], 'کاربر'), lastName: strOrNull(j['lastName']), avatar: AvatarRef.fromJson(j['avatar']));
}

class Me {
  const Me({required this.id, required this.phone, required this.role, required this.profileDone, this.profile, this.createdAt});
  final String id;
  final String phone;
  final String role;
  final bool profileDone;
  final PublicUser? profile;
  final DateTime? createdAt;

  factory Me.fromJson(Json j) => Me(
    id: str(j['id']),
    phone: str(j['phone']),
    role: str(j['role'], 'USER'),
    profileDone: boolean(j['profileDone']),
    profile: j['profile'] is Map ? PublicUser.fromJson(asJson(j['profile'])) : null,
    createdAt: date(j['createdAt']),
  );

  Me copyWith({PublicUser? profile, bool? profileDone}) =>
      Me(id: id, phone: phone, role: role, profileDone: profileDone ?? this.profileDone, profile: profile ?? this.profile, createdAt: createdAt);
}

class SessionInfo {
  const SessionInfo({required this.id, required this.current, this.ip, this.userAgent, this.createdAt, this.lastUsedAt});
  final String id;
  final bool current;
  final String? ip;
  final String? userAgent;
  final DateTime? createdAt;
  final DateTime? lastUsedAt;

  factory SessionInfo.fromJson(Json j) => SessionInfo(
    id: str(j['id']),
    current: boolean(j['current']),
    ip: strOrNull(j['ip']),
    userAgent: strOrNull(j['userAgent']),
    createdAt: date(j['createdAt']),
    lastUsedAt: date(j['lastUsedAt']),
  );
}

