import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router/router.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/realtime/socket_client.dart';
import '../../../core/services/providers.dart';
import '../../../shared/models/json.dart';
import '../../authentication/domain/user.dart';
import '../../authentication/presentation/session_controller.dart';
import '../../notifications/domain/notice.dart';
import '../../notifications/presentation/notices_controller.dart';
import '../../video_player/domain/clock_sync.dart';
import '../../video_player/domain/sync_engine.dart';
import '../domain/models.dart';

enum RoomEndReason { closed, ownerLeft, expired, kicked, admin, left }

@immutable
class RoomState {
  const RoomState({
    this.room,
    this.loading = false,
    this.requests = const [],
    this.playlist = const [],
    this.memberStatus = const {},
    this.ended,
    this.pendingJoinRoomId,
    this.joinRejected = false,
    this.socket = SocketStatus.idle,
    this.lastMediaTitle,
  });

  final Room? room;
  final bool loading;
  final List<JoinRequest> requests;
  final List<PlaylistItem> playlist;

  /// Per-member player status (buffering, position, last update) — only sent to the controlling owner.
  final Map<String, ({bool buffering, int positionMs, int at})> memberStatus;
  final RoomEndReason? ended;

  /// A join request that waits for the owner's approval.
  final String? pendingJoinRoomId;
  final bool joinRejected;
  final SocketStatus socket;
  final String? lastMediaTitle;

  PlaybackSnapshot? get playback => room?.playback;

  RoomState copyWith({
    Room? room,
    bool clearRoom = false,
    bool? loading,
    List<JoinRequest>? requests,
    List<PlaylistItem>? playlist,
    Map<String, ({bool buffering, int positionMs, int at})>? memberStatus,
    RoomEndReason? ended,
    bool clearEnded = false,
    String? pendingJoinRoomId,
    bool clearPending = false,
    bool? joinRejected,
    SocketStatus? socket,
    String? lastMediaTitle,
  }) => RoomState(
    room: clearRoom ? null : (room ?? this.room),
    loading: loading ?? this.loading,
    requests: requests ?? this.requests,
    playlist: playlist ?? this.playlist,
    memberStatus: memberStatus ?? this.memberStatus,
    ended: clearEnded ? null : (ended ?? this.ended),
    pendingJoinRoomId: clearPending ? null : (pendingJoinRoomId ?? this.pendingJoinRoomId),
    joinRejected: joinRejected ?? this.joinRejected,
    socket: socket ?? this.socket,
    lastMediaTitle: lastMediaTitle ?? this.lastMediaTitle,
  );
}

/// The user's single active room (backend allows one membership per user).
/// Owns realtime subscriptions, the authoritative playback snapshot and owner actions.
/// Every permission is enforced by the backend; the UI only hides what would be refused anyway.
class RoomController extends Notifier<RoomState> {
  final clock = ClockSync();
  StreamSubscription<RealtimeEvent>? _events;
  StreamSubscription<SocketStatus>? _status;
  Timer? _clockTimer;

  SocketClient get _socket => ref.read(socketClientProvider);
  String? get _me => ref.read(currentUserIdProvider);
  bool get isOwner => state.room != null && state.room!.ownerId == _me;

  @override
  RoomState build() {
    ref.onDispose(() {
      _events?.cancel();
      _status?.cancel();
      _clockTimer?.cancel();
    });
    ref.listen(sessionProvider, (prev, next) {
      if (next is SignedIn && prev is! SignedIn) unawaited(_start());
      if (next is! SignedIn && prev is SignedIn) _stop();
    }, fireImmediately: true);
    return const RoomState();
  }

  Future<void> _start() async {
    final socket = _socket;
    _events ??= socket.events.listen(_onEvent);
    _status ??= socket.statusStream.listen((s) => state = state.copyWith(socket: s));
    await socket.connect();
    await refreshMine();
  }

  void _stop() {
    _clockTimer?.cancel();
    clock.reset();
    state = const RoomState();
  }

  /// Loads the active room (if any) through REST — used at start-up and after reconnects.
  Future<void> refreshMine() async {
    try {
      final r = await ref.read(roomsRepositoryProvider).mine();
      if (r == null) {
        if (state.room != null && state.ended == null) state = state.copyWith(clearRoom: true, ended: RoomEndReason.expired);
        return;
      }
      _setRoom(r);
      await _loadOwnerData();
      unawaited(_loadPlaylist());
    } on AppFailure {
      // offline: keep what we have; the socket snapshot will refresh it
    }
  }

  void _setRoom(Room r) {
    clock.seedFromSnapshot(r.playback.serverTime);
    state = state.copyWith(room: r, clearEnded: true, clearPending: true, joinRejected: false);
  }

  Future<void> _loadOwnerData() async {
    final r = state.room;
    if (r == null || r.ownerId != _me) return;
    try {
      state = state.copyWith(requests: await ref.read(roomsRepositoryProvider).requests(r.id));
    } catch (_) {}
  }

  Future<void> _loadPlaylist() async {
    final r = state.room;
    if (r == null) return;
    try {
      state = state.copyWith(playlist: await ref.read(roomsRepositoryProvider).playlist(r.id));
    } catch (_) {}
  }

  // ------------------------------------------------------------------ clock

  Future<void> calibrate({int samples = 5}) async {
    for (var i = 0; i < samples; i++) {
      final t0 = DateTime.now().millisecondsSinceEpoch;
      try {
        final r = asJson(await _socket.emit('time:ping', {'t0': t0}, timeout: const Duration(seconds: 4)));
        clock.addSample(t0, integer(r['serverTime']), DateTime.now().millisecondsSinceEpoch);
      } catch (_) {
        break;
      }
      await Future<void>.delayed(const Duration(milliseconds: 120));
    }
  }

  // ------------------------------------------------------------------ realtime

  void _onEvent(RealtimeEvent e) {
    final d = asJson(e.data);
    switch (e.name) {
      case '_connected':
        unawaited(calibrate());
        _clockTimer?.cancel();
        _clockTimer = Timer.periodic(const Duration(minutes: 2), (_) => unawaited(calibrate(samples: 3)));
        // never trust state from before the disconnect: the server sends a fresh snapshot, and we reload aux data
        unawaited(refreshMine());
      case '_banned':
        unawaited(ref.read(sessionProvider.notifier).retry());
      case 'room:snapshot':
        if (e.data is Map) _setRoom(Room.fromJson(d));
      case 'room:sync' || 'room:playback_updated':
        _applyPlayback(d);
        if (e.name == 'room:sync' && d['members'] is Map) {
          final now = DateTime.now().millisecondsSinceEpoch;
          final m = <String, ({bool buffering, int positionMs, int at})>{};
          (d['members'] as Map).forEach((k, v) {
            final j = v is String ? _tryJson(v) : asJson(v);
            m[k.toString()] = (buffering: j['b'] == true, positionMs: integer(j['p']), at: integer(j['t'], now));
          });
          state = state.copyWith(memberStatus: m);
        }
      case 'room:media_changed':
        state = state.copyWith(lastMediaTitle: str(d['title']));
      case 'room:playlist_updated':
        state = state.copyWith(playlist: asJsonList(d['items']).map(PlaylistItem.fromJson).toList());
      case 'room:join_request':
        final req = JoinRequest.fromJson(d);
        if (!state.requests.any((r) => r.id == req.id)) {
          state = state.copyWith(requests: [...state.requests, req]);
          _notify(NoticeKind.joinRequest, '${req.user.displayName} می‌خواهد به اتاق بپیوندد.', Routes.room);
        }
      case 'room:join_accepted':
        _notify(NoticeKind.joinAccepted, 'درخواست شما پذیرفته شد. خوش آمدید!', Routes.room);
        unawaited(_joinAccepted(str(d['roomId'])));
      case 'room:join_rejected':
        if (state.pendingJoinRoomId == str(d['roomId'])) state = state.copyWith(clearPending: true, joinRejected: true);
        _notify(NoticeKind.joinRejected, 'درخواست پیوستن شما رد شد.', null);
      case 'room:member_joined':
        final u = PublicUser.fromJson(asJson(d['user']));
        final r = state.room;
        if (r != null && !r.members.any((m) => m.user.id == u.id)) {
          state = state.copyWith(room: r.copyWith(members: [...r.members, RoomMember(user: u, isOwner: false, chatMuted: false, joinedAt: DateTime.now())]));
        }
      case 'room:member_left':
        final r = state.room;
        final uid = str(d['userId']);
        if (uid == _me) {
          _end(d['reason'] == 'kicked' ? RoomEndReason.kicked : RoomEndReason.left);
        } else if (r != null) {
          state = state.copyWith(room: r.copyWith(members: r.members.where((m) => m.user.id != uid).toList()));
        }
      case 'room:kicked':
        _end(RoomEndReason.kicked);
        _notify(NoticeKind.kicked, 'سازنده اتاق شما را از اتاق خارج کرد.', null);
      case 'room:muted' || 'room:unmuted':
        final r = state.room;
        final uid = str(d['userId']);
        if (r != null) {
          state = state.copyWith(
            room: r.copyWith(members: [for (final m in r.members) m.user.id == uid ? m.copyWith(chatMuted: e.name == 'room:muted') : m]),
          );
          if (uid == _me) _notify(NoticeKind.muted, e.name == 'room:muted' ? 'ارسال پیام برای شما بسته شد.' : 'ارسال پیام برای شما باز شد.', null);
        }
      case 'room:updated':
        final r = state.room;
        if (r != null && d['name'] != null) state = state.copyWith(room: r.copyWith(name: str(d['name'])));
      case 'room:expired':
        final reason = switch (d['reason']) {
          'owner_left' => RoomEndReason.ownerLeft,
          'closed' => RoomEndReason.closed,
          'admin' => RoomEndReason.admin,
          _ => RoomEndReason.expired,
        };
        if (state.room?.id == str(d['roomId'])) {
          _end(reason);
          if (!isOwner) _notify(NoticeKind.roomEnded, 'اتاق به پایان رسید.', null);
        }
    }
  }

  static Json _tryJson(String s) {
    try {
      return asJson(jsonDecode(s));
    } catch (_) {
      return const {};
    }
  }

  void _applyPlayback(Json d) {
    final r = state.room;
    if (r == null || d.isEmpty) return;
    final next = PlaybackSnapshot.fromJson(d);
    if (!SyncEngine.accept(r.playback, next)) return; // stale update
    clock.seedFromSnapshot(next.serverTime);
    state = state.copyWith(room: r.copyWith(playback: next, movieId: next.movieId.isNotEmpty ? next.movieId : null));
  }

  void _end(RoomEndReason reason) {
    // Nothing of the room is kept locally once it is gone.
    state = RoomState(ended: reason, socket: state.socket);
  }

  void _notify(NoticeKind k, String msg, String? route) => ref.read(noticesProvider.notifier).push(Notice(k, msg, route: route));

  Future<void> _joinAccepted(String roomId) async {
    try {
      final view = asJson(await _socket.emit('room:join', {'roomId': roomId}));
      _setRoom(Room.fromJson(view));
    } catch (_) {
      await refreshMine();
    }
    unawaited(_loadPlaylist());
  }

  void acknowledgeEnd() => state = state.copyWith(clearEnded: true);

  // ------------------------------------------------------------------ lifecycle actions

  Future<Room> create({required String name, required String movieId, String? mediaId}) async {
    final r = await ref.read(roomsRepositoryProvider).create(name: name, movieId: movieId, mediaId: mediaId);
    _setRoom(r);
    state = state.copyWith(requests: const [], playlist: const []);
    try {
      await _socket.emit('room:join', {'roomId': r.id});
    } catch (_) {
      // socket offline: the snapshot on reconnect will join us
    }
    return r;
  }

  Future<void> requestJoin(String token) async {
    final r = await ref.read(roomsRepositoryProvider).requestJoin(token);
    state = state.copyWith(pendingJoinRoomId: r.roomId, joinRejected: false);
  }

  Future<void> leave() async {
    await ref.read(roomsRepositoryProvider).leave();
    _end(isOwner ? RoomEndReason.closed : RoomEndReason.left);
  }

  Future<void> rename(String name) async {
    final r = state.room!;
    final n = await ref.read(roomsRepositoryProvider).rename(r.id, name);
    state = state.copyWith(room: state.room?.copyWith(name: n));
  }

  Future<String> rotateInvite() async {
    final t = await ref.read(roomsRepositoryProvider).rotateInvite(state.room!.id);
    state = state.copyWith(room: state.room?.copyWith(inviteToken: t));
    return t;
  }

  Future<void> accept(String requestId) async {
    await ref.read(roomsRepositoryProvider).accept(state.room!.id, requestId);
    state = state.copyWith(requests: state.requests.where((r) => r.id != requestId).toList());
  }

  Future<void> reject(String requestId) async {
    await ref.read(roomsRepositoryProvider).reject(state.room!.id, requestId);
    state = state.copyWith(requests: state.requests.where((r) => r.id != requestId).toList());
  }

  Future<void> kick(String userId) => ref.read(roomsRepositoryProvider).kick(state.room!.id, userId);
  Future<void> setMuted(String userId, bool muted) =>
      muted ? ref.read(roomsRepositoryProvider).mute(state.room!.id, userId) : ref.read(roomsRepositoryProvider).unmute(state.room!.id, userId);

  // ------------------------------------------------------------------ playback (owner, server-authoritative)

  /// Sends a playback command with the version we based it on. A STALE_STATE answer means someone else changed
  /// the state first: we fetch the newest snapshot and let the user decide again instead of overriding it.
  Future<void> command(String event, [Map<String, dynamic> extra = const {}]) async {
    final r = state.room;
    if (r == null) return;
    try {
      final snap = await _socket.emit(event, {'roomId': r.id, 'baseVersion': r.playback.version, ...extra});
      _applyPlayback(asJson(snap));
    } on AppFailure catch (f) {
      if (f.code == 'STALE_STATE') await syncNow();
      rethrow;
    }
  }

  Future<void> play() => command('room:play');
  Future<void> pause() => command('room:pause');
  Future<void> restart() => command('room:restart');
  Future<void> seek(int positionMs) => command('room:seek', {'positionMs': positionMs < 0 ? 0 : positionMs});
  Future<void> skip(int seconds) => command(seconds >= 0 ? 'room:skip_forward' : 'room:skip_backward', {'seconds': seconds.abs()});
  Future<void> setRate(double rate) => command('room:rate', {'rate': rate});
  Future<void> changeMedia(String mediaId) => command('room:change_media', {'mediaId': mediaId});

  Future<void> mediaEnded() async {
    final r = state.room;
    if (r == null || !isOwner) return;
    try {
      _applyPlayback(asJson(await _socket.emit('room:media_ended', {'roomId': r.id, 'baseVersion': r.playback.version})));
    } catch (_) {}
  }

  Future<void> syncNow() async {
    final r = state.room;
    if (r == null) return;
    try {
      _applyPlayback(asJson(await _socket.emit('room:sync_request', {'roomId': r.id})));
    } catch (_) {
      try {
        _applyPlayback(asJson(_snapToJson(await ref.read(roomsRepositoryProvider).playback(r.id))));
      } catch (_) {}
    }
  }

  static Json _snapToJson(PlaybackSnapshot s) => {
    'mediaId': s.mediaId,
    'movieId': s.movieId,
    'status': s.status.name,
    'positionMs': s.positionMs,
    'rate': s.rate,
    'anchorAt': s.anchorAt,
    'version': s.version,
    'controllerId': s.controllerId,
    'durationMs': s.durationMs,
    'serverTime': s.serverTime,
  };

  Future<void> reportStatus({required bool buffering, required int positionMs}) async {
    final r = state.room;
    if (r == null || !_socket.isConnected) return;
    try {
      await _socket.emit('player:status', {'roomId': r.id, 'buffering': buffering, 'positionMs': positionMs.clamp(0, 48 * 3600000)});
    } catch (_) {}
  }

  // ------------------------------------------------------------------ playlist

  Future<void> playlistAdd(String mediaId) async {
    final items = await _socket.emit('playlist:add', {'roomId': state.room!.id, 'mediaId': mediaId});
    if (items is List) state = state.copyWith(playlist: asJsonList(items).map(PlaylistItem.fromJson).toList());
  }

  Future<void> playlistRemove(String itemId) async {
    final before = state.playlist;
    state = state.copyWith(playlist: before.where((i) => i.id != itemId).toList());
    try {
      final items = await _socket.emit('playlist:remove', {'roomId': state.room!.id, 'itemId': itemId});
      if (items is List) state = state.copyWith(playlist: asJsonList(items).map(PlaylistItem.fromJson).toList());
    } catch (e) {
      state = state.copyWith(playlist: before);
      rethrow;
    }
  }

  Future<void> playlistReorder(List<PlaylistItem> ordered) async {
    final before = state.playlist;
    state = state.copyWith(playlist: ordered);
    try {
      final items = await _socket.emit('playlist:reorder', {'roomId': state.room!.id, 'itemIds': ordered.map((e) => e.id).toList()});
      if (items is List) state = state.copyWith(playlist: asJsonList(items).map(PlaylistItem.fromJson).toList());
    } catch (e) {
      state = state.copyWith(playlist: before);
      rethrow;
    }
  }
}

final roomControllerProvider = NotifierProvider<RoomController, RoomState>(RoomController.new);
