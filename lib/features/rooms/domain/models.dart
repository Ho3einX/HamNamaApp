import '../../../shared/models/json.dart';
import '../../authentication/domain/user.dart';

enum PlaybackStatus { idle, playing, paused, ended }

/// Authoritative playback state from the server (`room:snapshot`, `room:sync`, `room:playback_updated`, acks).
class PlaybackSnapshot {
  const PlaybackSnapshot({
    required this.mediaId,
    required this.movieId,
    required this.status,
    required this.positionMs,
    required this.rate,
    required this.anchorAt,
    required this.version,
    required this.controllerId,
    required this.durationMs,
    required this.serverTime,
  });

  final String? mediaId;
  final String movieId;
  final PlaybackStatus status;

  /// Position valid at [anchorAt] (server epoch ms). For a scheduled start [anchorAt] lies slightly in the future.
  final int positionMs;
  final double rate;
  final int anchorAt;
  final int version;
  final String controllerId;
  final int? durationMs;
  final int serverTime;

  bool get isPlaying => status == PlaybackStatus.playing;

  /// Expected media position at server time [serverNow] (mirrors the backend `positionAt`).
  int positionAt(int serverNow) {
    if (status != PlaybackStatus.playing || serverNow <= anchorAt) return positionMs;
    final p = positionMs + ((serverNow - anchorAt) * rate).round();
    return durationMs != null ? (p > durationMs! ? durationMs! : p) : p;
  }

  factory PlaybackSnapshot.fromJson(Json j) => PlaybackSnapshot(
    mediaId: strOrNull(j['mediaId']),
    movieId: str(j['movieId']),
    status: switch (j['status']) {
      'playing' => PlaybackStatus.playing,
      'paused' => PlaybackStatus.paused,
      'ended' => PlaybackStatus.ended,
      _ => PlaybackStatus.idle,
    },
    positionMs: integer(j['positionMs']),
    rate: dbl(j['rate'], 1),
    anchorAt: integer(j['anchorAt']),
    version: integer(j['version']),
    controllerId: str(j['controllerId']),
    durationMs: intOrNull(j['durationMs']),
    serverTime: integer(j['serverTime']),
  );
}

class RoomMember {
  const RoomMember({required this.user, required this.isOwner, required this.chatMuted, this.joinedAt, this.online = false});
  final PublicUser user;
  final bool isOwner;
  final bool chatMuted;
  final DateTime? joinedAt;
  final bool online;

  RoomMember copyWith({bool? chatMuted, bool? online}) =>
      RoomMember(user: user, isOwner: isOwner, chatMuted: chatMuted ?? this.chatMuted, joinedAt: joinedAt, online: online ?? this.online);

  factory RoomMember.fromJson(Json j) =>
      RoomMember(user: PublicUser.fromJson(j), isOwner: boolean(j['isOwner']), chatMuted: boolean(j['chatMuted']), joinedAt: date(j['joinedAt']));
}

class Room {
  const Room({
    required this.id,
    required this.name,
    required this.ownerId,
    required this.movieId,
    required this.started,
    required this.maxMembers,
    required this.inactivitySec,
    required this.members,
    required this.playback,
    this.inviteToken,
    this.createdAt,
  });

  final String id;
  final String name;
  final String ownerId;
  final String movieId;
  final bool started;
  final int maxMembers;
  final int inactivitySec;
  final List<RoomMember> members;
  final PlaybackSnapshot playback;

  /// Only returned to the owner right after creation or invite rotation.
  final String? inviteToken;
  final DateTime? createdAt;

  bool isOwner(String userId) => ownerId == userId;

  Room copyWith({String? name, List<RoomMember>? members, PlaybackSnapshot? playback, String? inviteToken, String? movieId}) => Room(
    id: id,
    name: name ?? this.name,
    ownerId: ownerId,
    movieId: movieId ?? this.movieId,
    started: started,
    maxMembers: maxMembers,
    inactivitySec: inactivitySec,
    members: members ?? this.members,
    playback: playback ?? this.playback,
    inviteToken: inviteToken ?? this.inviteToken,
    createdAt: createdAt,
  );

  factory Room.fromJson(Json j) => Room(
    id: str(j['id']),
    name: str(j['name']),
    ownerId: str(j['ownerId']),
    movieId: str(j['movieId']),
    started: boolean(j['started']),
    maxMembers: integer(j['maxMembers'], 10),
    inactivitySec: integer(j['expiresAfterInactivitySec'], 600),
    members: asJsonList(j['members']).map(RoomMember.fromJson).toList(),
    playback: PlaybackSnapshot.fromJson(asJson(j['playback'])),
    inviteToken: strOrNull(j['inviteToken']),
    createdAt: date(j['createdAt']),
  );
}

class JoinRequest {
  const JoinRequest({required this.id, required this.user, this.createdAt});
  final String id;
  final PublicUser user;
  final DateTime? createdAt;

  factory JoinRequest.fromJson(Json j) =>
      JoinRequest(id: str(j['id'] ?? j['requestId']), user: PublicUser.fromJson(asJson(j['user'])), createdAt: date(j['createdAt']));
}

class InvitePreview {
  const InvitePreview({
    required this.roomId,
    required this.name,
    required this.owner,
    required this.movieId,
    required this.movieTitle,
    required this.moviePoster,
    required this.memberCount,
    required this.maxMembers,
    this.myRequest,
  });
  final String roomId;
  final String name;
  final PublicUser? owner;
  final String movieId;
  final String movieTitle;
  final String moviePoster;
  final int memberCount;
  final int maxMembers;

  /// PENDING | ACCEPTED | REJECTED | null
  final String? myRequest;

  bool get isFull => memberCount >= maxMembers;

  factory InvitePreview.fromJson(Json j) {
    final m = asJson(j['movie']);
    return InvitePreview(
      roomId: str(j['id']),
      name: str(j['name']),
      owner: j['owner'] is Map ? PublicUser.fromJson(asJson(j['owner'])) : null,
      movieId: str(m['id']),
      movieTitle: str(m['title']),
      moviePoster: str(m['poster']),
      memberCount: integer(j['memberCount']),
      maxMembers: integer(j['maxMembers'], 10),
      myRequest: strOrNull(j['myRequest']),
    );
  }
}

class PlaylistItem {
  const PlaylistItem({required this.id, required this.movieId, required this.mediaId, required this.title, required this.position});
  final String id;
  final String movieId;
  final String mediaId;
  final String title;
  final int position;

  factory PlaylistItem.fromJson(Json j) =>
      PlaylistItem(id: str(j['id']), movieId: str(j['movieId']), mediaId: str(j['mediaId']), title: str(j['title']), position: integer(j['position']));
}

enum DeliveryState { sending, sent, failed }

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.author,
    required this.body,
    required this.deleted,
    required this.createdAt,
    this.replyToId,
    this.delivery = DeliveryState.sent,
    this.localId,
  });

  final String id;
  final PublicUser? author;
  final String? body;
  final bool deleted;
  final String? replyToId;
  final DateTime createdAt;
  final DeliveryState delivery;

  /// Client-generated id for a message that is not yet confirmed by the server.
  final String? localId;

  ChatMessage copyWith({String? id, DeliveryState? delivery, bool? deleted, String? body, DateTime? createdAt}) => ChatMessage(
    id: id ?? this.id,
    author: author,
    body: deleted == true ? null : (body ?? this.body),
    deleted: deleted ?? this.deleted,
    replyToId: replyToId,
    createdAt: createdAt ?? this.createdAt,
    delivery: delivery ?? this.delivery,
    localId: localId,
  );

  factory ChatMessage.fromJson(Json j) => ChatMessage(
    id: str(j['id']),
    author: j['author'] is Map ? PublicUser.fromJson(asJson(j['author'])) : null,
    body: strOrNull(j['body']),
    deleted: boolean(j['deleted']),
    replyToId: strOrNull(j['replyToId']),
    createdAt: date(j['createdAt']) ?? DateTime.now(),
  );
}
