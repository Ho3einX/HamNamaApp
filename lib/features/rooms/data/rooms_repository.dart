import '../../../core/network/api_client.dart';
import '../../../shared/models/json.dart';
import '../domain/models.dart';

class RoomsRepository {
  RoomsRepository(this._api);
  final ApiClient _api;

  Future<Room> create({required String name, required String movieId, String? mediaId}) async =>
      Room.fromJson(asJson(await _api.post<Object?>('/rooms', body: {'name': name, 'movieId': movieId, if (mediaId != null) 'mediaId': mediaId})));

  Future<Room?> mine() async {
    final raw = await _api.get<Object?>('/rooms/me');
    return raw is Map ? Room.fromJson(asJson(raw)) : null;
  }

  Future<Room> get(String id) async => Room.fromJson(asJson(await _api.get<Object?>('/rooms/$id')));
  Future<void> leave() => _api.post<Object?>('/rooms/me/leave');
  Future<void> close(String id) => _api.delete<Object?>('/rooms/$id');
  Future<String> rename(String id, String name) async => str(asJson(await _api.patch<Object?>('/rooms/$id', body: {'name': name}))['name'], name);
  Future<String> rotateInvite(String id) async => str(asJson(await _api.post<Object?>('/rooms/$id/invite/rotate'))['inviteToken']);

  Future<InvitePreview> preview(String token) async =>
      InvitePreview.fromJson(asJson(await _api.post<Object?>('/rooms/invite/preview', body: {'inviteToken': token})));

  Future<({String requestId, String roomId})> requestJoin(String token) async {
    final j = asJson(await _api.post<Object?>('/rooms/join', body: {'inviteToken': token}));
    return (requestId: str(j['requestId']), roomId: str(j['roomId']));
  }

  Future<List<JoinRequest>> requests(String roomId) async =>
      asJsonList(await _api.get<Object?>('/rooms/$roomId/requests')).map(JoinRequest.fromJson).toList();
  Future<void> accept(String roomId, String requestId) => _api.post<Object?>('/rooms/$roomId/requests/$requestId/accept');
  Future<void> reject(String roomId, String requestId) => _api.post<Object?>('/rooms/$roomId/requests/$requestId/reject');

  Future<List<RoomMember>> members(String roomId) async =>
      asJsonList(await _api.get<Object?>('/rooms/$roomId/members')).map(RoomMember.fromJson).toList();
  Future<void> kick(String roomId, String userId) => _api.post<Object?>('/rooms/$roomId/kick/$userId');
  Future<void> mute(String roomId, String userId) => _api.post<Object?>('/rooms/$roomId/mute/$userId');
  Future<void> unmute(String roomId, String userId) => _api.post<Object?>('/rooms/$roomId/unmute/$userId');

  Future<PlaybackSnapshot> playback(String roomId) async => PlaybackSnapshot.fromJson(asJson(await _api.get<Object?>('/rooms/$roomId/playback')));

  Future<List<PlaylistItem>> playlist(String roomId) async =>
      asJsonList(await _api.get<Object?>('/rooms/$roomId/playlist')).map(PlaylistItem.fromJson).toList();

  Future<List<ChatMessage>> messages(String roomId, {DateTime? before, int limit = 40}) async => asJsonList(
    await _api.get<Object?>('/rooms/$roomId/messages', query: {'limit': limit, if (before != null) 'before': before.toUtc().toIso8601String()}),
  ).map(ChatMessage.fromJson).toList();
}
