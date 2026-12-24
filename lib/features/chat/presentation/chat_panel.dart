import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/avatar.dart';
import '../../../core/widgets/feedback.dart';
import '../../authentication/presentation/session_controller.dart';
import '../../rooms/domain/models.dart';
import '../../rooms/presentation/room_controller.dart';
import 'chat_controller.dart';

/// Room chat. Isolated from the player: typing only rebuilds the input; the list rebuilds on new messages.
class ChatPanel extends ConsumerStatefulWidget {
  const ChatPanel({super.key, this.compact = false});
  final bool compact;

  @override
  ConsumerState<ChatPanel> createState() => _ChatPanelState();
}

class _ChatPanelState extends ConsumerState<ChatPanel> {
  final _scroll = ScrollController();
  ChatMessage? _replyTo;
  bool _atBottom = true;
  int _seenCount = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    // reversed list: offset 0 is the newest message
    final atBottom = _scroll.offset < 80;
    if (atBottom != _atBottom) setState(() => _atBottom = atBottom);
    if (_scroll.position.extentAfter < 400) ref.read(chatControllerProvider.notifier).loadOlder();
  }

  void _jumpToBottom() {
    if (_scroll.hasClients) _scroll.animateTo(0, duration: Motion.normal, curve: Motion.curve);
  }

  Future<void> _actions(ChatMessage m, {required bool canDelete}) async {
    HapticFeedback.mediumImpact();
    final action = await showAppSheet<String>(
      context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(leading: const Icon(FLucideIcons.reply), title: const Text('پاسخ'), onTap: () => Navigator.of(ctx).pop('reply')),
          ListTile(leading: const Icon(FLucideIcons.copy), title: const Text('کپی متن'), onTap: () => Navigator.of(ctx).pop('copy')),
          if (canDelete)
            ListTile(
              leading: Icon(FLucideIcons.trash2, color: ctx.palette.danger),
              title: Text('حذف پیام', style: TextStyle(color: ctx.palette.danger)),
              onTap: () => Navigator.of(ctx).pop('delete'),
            ),
          const SizedBox(height: Space.md),
        ],
      ),
    );
    if (!mounted) return;
    switch (action) {
      case 'reply':
        setState(() => _replyTo = m);
      case 'copy':
        await Clipboard.setData(ClipboardData(text: m.body ?? ''));
        if (mounted) showAppToast(context, 'کپی شد.');
      case 'delete':
        try {
          await ref.read(chatControllerProvider.notifier).delete(m.id);
        } on AppFailure catch (f) {
          if (mounted) showFailure(context, f);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final chat = ref.watch(chatControllerProvider);
    final me = ref.watch(currentUserIdProvider);
    final room = ref.watch(roomControllerProvider.select((s) => s.room));
    final isOwner = room != null && room.ownerId == me;
    final muted = room?.members.where((m) => m.user.id == me).firstOrNull?.chatMuted ?? false;
    final messages = chat.messages;
    final byId = {for (final m in messages) m.id: m};
    final hasNew = !_atBottom && messages.length > _seenCount;
    if (_atBottom) _seenCount = messages.length;

    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              if (messages.isEmpty && chat.error != null)
                ErrorView(error: chat.error!, compact: true)
              else if (messages.isEmpty)
                const StateView(illustration: Illustrations.chat, title: 'گفتگو را شروع کن', compact: true)
              else
                ListView.builder(
                  controller: _scroll,
                  reverse: true,
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: Space.xs),
                  itemCount: messages.length + (chat.hasMore ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (i == messages.length) {
                      return const Padding(padding: EdgeInsets.all(Space.sm), child: Center(child: BrandSpinner(size: 20)));
                    }
                    final m = messages[messages.length - 1 - i];
                    final prev = messages.length - 2 - i >= 0 ? messages[messages.length - 2 - i] : null;
                    final grouped = prev != null && prev.author?.id == m.author?.id && m.createdAt.difference(prev.createdAt).inMinutes < 3;
                    final mine = m.author?.id == me;
                    return _Bubble(
                      key: ValueKey(m.localId ?? m.id),
                      m: m,
                      mine: mine,
                      grouped: grouped,
                      replyTo: m.replyToId == null ? null : byId[m.replyToId],
                      onLongPress: m.deleted || m.localId != null ? null : () => _actions(m, canDelete: mine || isOwner),
                      onRetry: m.delivery == DeliveryState.failed
                          ? () => ref.read(chatControllerProvider.notifier).send(m.body ?? '', replyToId: m.replyToId, retryLocalId: m.localId).catchError((Object e) {
                              if (context.mounted) showFailure(context, e);
                            })
                          : null,
                      onDiscard: m.delivery == DeliveryState.failed ? () => ref.read(chatControllerProvider.notifier).discard(m.localId!) : null,
                    );
                  },
                ),
              if (hasNew)
                PositionedDirectional(
                  bottom: Space.sm,
                  start: 0,
                  end: 0,
                  child: Center(
                    child: ActionChip(
                      avatar: Icon(FLucideIcons.arrowDown, size: 14, color: p.onPrimary),
                      label: Text('پیام جدید', style: TextStyle(color: p.onPrimary)),
                      backgroundColor: p.primary,
                      onPressed: _jumpToBottom,
                    ),
                  ),
                ),
            ],
          ),
        ),
        _Composer(
          muted: muted,
          replyTo: _replyTo,
          onCancelReply: () => setState(() => _replyTo = null),
          onSend: (text) async {
            final reply = _replyTo?.id;
            setState(() => _replyTo = null);
            _jumpToBottom();
            try {
              await ref.read(chatControllerProvider.notifier).send(text, replyToId: reply);
            } on AppFailure catch (f) {
              if (context.mounted) showFailure(context, f);
            }
          },
        ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({super.key, required this.m, required this.mine, required this.grouped, required this.replyTo, this.onLongPress, this.onRetry, this.onDiscard});
  final ChatMessage m;
  final bool mine;
  final bool grouped;
  final ChatMessage? replyTo;
  final VoidCallback? onLongPress;
  final VoidCallback? onRetry;
  final VoidCallback? onDiscard;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    // Telegram bubble colors: blue-gray outgoing / slate incoming at night, pale green / white by day.
    final bg = mine ? (p.isDark ? const Color(0xFF2B5278) : const Color(0xFFE3FCCF)) : (p.isDark ? const Color(0xFF1E2C3A) : Colors.white);
    final fg = p.isDark ? Colors.white : p.textPrimary;
    const r = Radius.circular(17);
    const tail = Radius.circular(5);
    final radius = BorderRadiusDirectional.only(
      topStart: r,
      topEnd: r,
      bottomStart: !mine && !grouped ? tail : r,
      bottomEnd: mine && !grouped ? tail : r,
    );
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Motion.normal,
      curve: Motion.curve,
      builder: (context, t, child) => Opacity(opacity: t, child: Transform.translate(offset: Offset(0, 8 * (1 - t)), child: child)),
      child: Padding(
        padding: EdgeInsets.only(top: grouped ? 2 : Space.xs),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          textDirection: mine ? TextDirection.rtl : TextDirection.ltr,
          children: [
            SizedBox(width: 30, child: !grouped && !mine ? UserAvatar(user: m.author, size: 28) : null),
            const SizedBox(width: 6),
            Flexible(
              child: GestureDetector(
                onLongPress: onLongPress,
                onTap: onRetry,
                child: Container(
                  constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .74),
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: radius,
                    boxShadow: p.isDark ? null : const [BoxShadow(color: Color(0x14000000), blurRadius: 2, offset: Offset(0, 1))],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!grouped && !mine) Text(m.author?.displayName ?? 'کاربر', style: context.text.labelMedium?.copyWith(color: p.link)),
                      if (replyTo != null)
                        Container(
                          margin: const EdgeInsets.only(bottom: 4, top: 2),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: p.link.withValues(alpha: .12),
                            borderRadius: BorderRadius.circular(6),
                            border: BorderDirectional(start: BorderSide(color: p.link, width: 3)),
                          ),
                          child: Text(
                            replyTo!.deleted ? 'پیام حذف‌شده' : (replyTo!.body ?? ''),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.bodySmall?.copyWith(color: fg.withValues(alpha: .8)),
                          ),
                        ),
                      Text(
                        m.deleted ? 'این پیام حذف شد' : (m.body ?? ''),
                        style: context.text.bodyMedium?.copyWith(color: m.deleted ? fg.withValues(alpha: .6) : fg, fontStyle: m.deleted ? FontStyle.italic : null),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(Fa.time(m.createdAt), style: context.text.labelSmall?.copyWith(color: fg.withValues(alpha: .65))),
                          if (mine) ...[
                            const SizedBox(width: 4),
                            Icon(
                              switch (m.delivery) {
                                DeliveryState.sending => FLucideIcons.clock,
                                DeliveryState.sent => FLucideIcons.check,
                                DeliveryState.failed => FLucideIcons.circleAlert,
                              },
                              size: 12,
                              color: m.delivery == DeliveryState.failed ? p.danger : (p.isDark ? const Color(0xFF7DB8F0) : p.success),
                              semanticLabel: switch (m.delivery) {
                                DeliveryState.sending => 'در حال ارسال',
                                DeliveryState.sent => 'ارسال شد',
                                DeliveryState.failed => 'ارسال نشد؛ برای تلاش دوباره بزنید',
                              },
                            ),
                          ],
                        ],
                      ),
                      if (m.delivery == DeliveryState.failed)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextButton(onPressed: onRetry, child: Text('تلاش دوباره', style: TextStyle(color: fg))),
                            TextButton(onPressed: onDiscard, child: Text('حذف', style: TextStyle(color: fg.withValues(alpha: .8)))),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Owns its own TextEditingController so keystrokes rebuild only this widget.
class _Composer extends StatefulWidget {
  const _Composer({required this.muted, required this.replyTo, required this.onCancelReply, required this.onSend});
  final bool muted;
  final ChatMessage? replyTo;
  final VoidCallback onCancelReply;
  final Future<void> Function(String text) onSend;

  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();

  @override
  void didUpdateWidget(covariant _Composer old) {
    super.didUpdateWidget(old);
    if (widget.replyTo != null && old.replyTo?.id != widget.replyTo?.id) _focus.requestFocus();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _submit() {
    final t = _ctrl.text.trim();
    if (t.isEmpty) return;
    _ctrl.clear();
    widget.onSend(t);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.sm, Space.xs, Space.sm, Space.xs),
          child: widget.muted
              ? Padding(
                  padding: const EdgeInsets.all(Space.sm),
                  child: Row(
                    children: [
                      Icon(FLucideIcons.messageSquareOff, size: 18, color: p.textMuted),
                      const SizedBox(width: Space.xs),
                      Expanded(child: Text('سازنده اتاق ارسال پیام را برای شما بسته است.', style: context.text.bodySmall)),
                    ],
                  ),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedSize(
                      duration: Motion.fast,
                      child: widget.replyTo == null
                          ? const SizedBox(width: double.infinity)
                          : Row(
                              children: [
                                Icon(FLucideIcons.reply, size: 14, color: p.link),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'پاسخ به ${widget.replyTo!.author?.displayName ?? 'کاربر'}: ${widget.replyTo!.body ?? ''}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: context.text.labelMedium,
                                  ),
                                ),
                                IconButton(tooltip: 'لغو پاسخ', icon: const Icon(FLucideIcons.x, size: 16), onPressed: widget.onCancelReply),
                              ],
                            ),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _ctrl,
                            focusNode: _focus,
                            minLines: 1,
                            maxLines: 4,
                            maxLength: 1000,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _submit(),
                            decoration: const InputDecoration(
                              hintText: 'پیام…',
                              counterText: '',
                              isDense: true,
                              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(22)), borderSide: BorderSide.none),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(22)), borderSide: BorderSide.none),
                              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(22)), borderSide: BorderSide.none),
                            ),
                          ),
                        ),
                        const SizedBox(width: Space.xs),
                        ListenableBuilder(
                          listenable: _ctrl,
                          builder: (_, _) => IconButton.filled(
                            tooltip: 'ارسال',
                            style: IconButton.styleFrom(backgroundColor: p.primary, foregroundColor: p.onPrimary, minimumSize: const Size(48, 48)),
                            onPressed: _ctrl.text.trim().isEmpty ? null : _submit,
                            icon: const Icon(FLucideIcons.sendHorizontal),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
