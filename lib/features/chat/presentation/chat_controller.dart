import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/realtime/socket_client.dart';
import '../../../core/security/transport_crypto.dart';
import '../../../core/services/providers.dart';
import '../../../shared/models/json.dart';
import '../../authentication/presentation/session_controller.dart';
import '../../rooms/domain/models.dart';
import '../../rooms/presentation/room_controller.dart';

@immutable
class ChatState {
  const ChatState({this.roomId, this.messages = const [], this.hasMore = true, this.loadingMore = false, this.unread = 0, this.error});
  final String? roomId;

  /// Oldest first.
  final List<ChatMessage> messages;
  final bool hasMore;
  final bool loadingMore;
  final int unread;
  final AppFailure? error;

  ChatState copyWith({List<ChatMessage>? messages, bool? hasMore, bool? loadingMore, int? unread, AppFailure? error, bool clearError = false}) => ChatState(
    roomId: roomId,
    messages: messages ?? this.messages,
    hasMore: hasMore ?? this.hasMore,
    loadingMore: loadingMore ?? this.loadingMore,
    unread: unread ?? this.unread,
    error: clearError ? null : (error ?? this.error),
  );
}

/// Room chat: history pagination, realtime messages, optimistic sends that are only shown as sent after the
/// server acknowledges them (failed ones can be retried), de-duplication of events after reconnects.
class ChatController extends Notifier<ChatState> {
  StreamSubscription<RealtimeEvent>? _sub;
  bool visible = false;

  static const pageSize = 40;

  @override
  ChatState build() {
    ref.onDispose(() => _sub?.cancel());
    _sub = ref.read(socketClientProvider).events.listen(_onEvent);
    final roomId = ref.watch(roomControllerProvider.select((s) => s.room?.id));
    if (roomId != null) unawaited(_loadLatest(roomId));
    return ChatState(roomId: roomId);
  }

  String? get _me => ref.read(currentUserIdProvider);

  Future<void> _loadLatest(String roomId) async {
    try {
      final list = await ref.read(roomsRepositoryProvider).messages(roomId, limit: pageSize);
      if (state.roomId != roomId) return;
      state = state.copyWith(messages: _merge(list, state.messages), hasMore: list.length >= pageSize, clearError: true);
    } on AppFailure catch (f) {
      state = state.copyWith(error: f);
    }
  }

  Future<void> loadOlder() async {
    final roomId = state.roomId;
    if (roomId == null || state.loadingMore || !state.hasMore) return;
    final oldest = state.messages.where((m) => m.delivery == DeliveryState.sent).firstOrNull;
    state = state.copyWith(loadingMore: true);
    try {
      final list = await ref.read(roomsRepositoryProvider).messages(roomId, before: oldest?.createdAt, limit: pageSize);
      state = state.copyWith(messages: _merge(list, state.messages), hasMore: list.length >= pageSize, loadingMore: false);
    } on AppFailure catch (f) {
      state = state.copyWith(loadingMore: false, error: f);
    }
  }

  /// Merges by server id, keeps chronological order, keeps local pending messages at the end.
  static List<ChatMessage> _merge(List<ChatMessage> incoming, List<ChatMessage> current) {
    final byId = <String, ChatMessage>{for (final m in current.where((m) => m.localId == null)) m.id: m};
    for (final m in incoming) {
      byId[m.id] = m;
    }
    final sent = byId.values.toList()..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return [...sent, ...current.where((m) => m.localId != null)];
  }

  void _onEvent(RealtimeEvent e) {
    final d = asJson(e.data);
    if (e.name == '_connected' && state.roomId != null) {
      unawaited(_loadLatest(state.roomId!)); // fill any gap missed while disconnected
    } else if (e.name == 'chat:message') {
      final m = ChatMessage.fromJson(d);
      if (state.messages.any((x) => x.id == m.id)) return;
      // our own optimistic copy may still be pending: the ack will reconcile it
      final mine = m.author?.id == _me;
      final pendingIdx = mine ? state.messages.indexWhere((x) => x.localId != null && x.body == m.body && x.delivery == DeliveryState.sending) : -1;
      if (pendingIdx >= 0) {
        final list = [...state.messages]..removeAt(pendingIdx);
        state = state.copyWith(messages: _merge([m], list));
        return;
      }
      state = state.copyWith(messages: _merge([m], state.messages), unread: visible || mine ? state.unread : state.unread + 1);
    } else if (e.name == 'chat:message_deleted') {
      final id = str(d['messageId']);
      state = state.copyWith(messages: [for (final m in state.messages) m.id == id ? m.copyWith(deleted: true) : m]);
    }
  }

  void markRead() {
    if (state.unread != 0) state = state.copyWith(unread: 0);
  }

  Future<void> send(String body, {String? replyToId, String? retryLocalId}) async {
    final roomId = state.roomId;
    final text = body.trim();
    if (roomId == null || text.isEmpty) return;
    final room = ref.read(roomControllerProvider).room;
    final me = room?.members.where((m) => m.user.id == _me).firstOrNull;
    final localId = retryLocalId ?? 'local-${TransportCrypto.nonce()}';
    final temp = ChatMessage(
      id: localId,
      localId: localId,
      author: me?.user,
      body: text,
      deleted: false,
      replyToId: replyToId,
      createdAt: DateTime.now(),
      delivery: DeliveryState.sending,
    );
    state = state.copyWith(messages: [...state.messages.where((m) => m.localId != localId), temp]);
    try {
      final ack = ChatMessage.fromJson(asJson(await ref.read(socketClientProvider).emit('chat:send', {'roomId': roomId, 'body': text, 'replyToId': ?replyToId})));
      final rest = state.messages.where((m) => m.localId != localId).toList();
      state = state.copyWith(messages: _merge([ack], rest));
    } on AppFailure catch (f) {
      state = state.copyWith(messages: [for (final m in state.messages) m.localId == localId ? m.copyWith(delivery: DeliveryState.failed) : m]);
      rethrow_(f);
    }
  }

  // Rethrows so the UI can show the reason (muted, rate limited...) while the message stays marked as failed.
  Never rethrow_(AppFailure f) => throw f;

  void discard(String localId) => state = state.copyWith(messages: state.messages.where((m) => m.localId != localId).toList());

  Future<void> delete(String messageId) async {
    final roomId = state.roomId;
    if (roomId == null) return;
    await ref.read(socketClientProvider).emit('chat:delete', {'roomId': roomId, 'messageId': messageId});
    state = state.copyWith(messages: [for (final m in state.messages) m.id == messageId ? m.copyWith(deleted: true) : m]);
  }
}

final chatControllerProvider = NotifierProvider<ChatController, ChatState>(ChatController.new);
