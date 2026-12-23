import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/avatar.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../core/widgets/surfaces.dart';
import '../../../authentication/presentation/session_controller.dart';
import '../../../rooms/domain/models.dart';
import '../../../rooms/presentation/room_controller.dart';

/// Members and (for the owner) join requests with accept/reject, kick and chat mute.
class MembersPanel extends ConsumerWidget {
  const MembersPanel({super.key});

  Future<void> _guard(BuildContext context, Future<void> Function() f) async {
    try {
      await f();
    } on AppFailure catch (e) {
      if (context.mounted) showFailure(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final s = ref.watch(roomControllerProvider);
    final me = ref.watch(currentUserIdProvider);
    final room = s.room!;
    final isOwner = room.ownerId == me;
    final ctrl = ref.read(roomControllerProvider.notifier);
    final now = DateTime.now().millisecondsSinceEpoch;

    return ListView(
      padding: const EdgeInsets.all(Space.md),
      children: [
        if (isOwner && s.requests.isNotEmpty) ...[
          const SectionHeader(title: 'درخواست‌های پیوستن', padding: EdgeInsets.only(bottom: Space.xs)),
          for (final r in s.requests)
            _Animated(
              key: ValueKey('req-${r.id}'),
              child: Padding(
                padding: const EdgeInsets.only(bottom: Space.xs),
                child: SurfaceCard(
                  child: Row(
                    children: [
                      UserAvatar(user: r.user, size: 40),
                      const SizedBox(width: Space.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(r.user.displayName, style: context.text.titleSmall),
                            Text(Fa.relative(r.createdAt), style: context.text.labelSmall),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'رد',
                        icon: Icon(FLucideIcons.x, color: p.danger),
                        onPressed: () => _guard(context, () => ctrl.reject(r.id)),
                      ),
                      IconButton.filled(
                        tooltip: 'پذیرش',
                        style: IconButton.styleFrom(backgroundColor: p.success),
                        icon: const Icon(FLucideIcons.check, color: Colors.white),
                        onPressed: room.members.length >= room.maxMembers ? null : () => _guard(context, () => ctrl.accept(r.id)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (room.members.length >= room.maxMembers) Text('ظرفیت اتاق تکمیل است.', style: context.text.bodySmall?.copyWith(color: p.warning)),
        ],
        SectionHeader(
          title: 'اعضا (${Fa.digits(room.members.length)} از ${Fa.digits(room.maxMembers)})',
          padding: const EdgeInsets.only(top: Space.sm, bottom: Space.xs),
        ),
        for (final m in room.members)
          _Animated(
            key: ValueKey('m-${m.user.id}'),
            child: _MemberTile(
              m: m,
              isMe: m.user.id == me,
              canModerate: isOwner && !m.isOwner,
              status: s.memberStatus[m.user.id],
              now: now,
              onKick: () async {
                if (await confirm(context, title: 'خارج کردن عضو', message: '${m.user.displayName} از اتاق خارج شود؟ دیگر نمی‌تواند با همین لینک برگردد.', destructive: true, confirmLabel: 'خارج کن')) {
                  if (context.mounted) await _guard(context, () => ctrl.kick(m.user.id));
                }
              },
              onMute: () => _guard(context, () => ctrl.setMuted(m.user.id, !m.chatMuted)),
            ),
          ),
      ],
    );
  }
}

class _MemberTile extends StatelessWidget {
  const _MemberTile({required this.m, required this.isMe, required this.canModerate, required this.status, required this.now, required this.onKick, required this.onMute});
  final RoomMember m;
  final bool isMe;
  final bool canModerate;
  final ({bool buffering, int positionMs, int at})? status;
  final int now;
  final VoidCallback onKick;
  final VoidCallback onMute;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final online = status == null ? null : now - status!.at < 20000;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: UserAvatar(user: m.user, size: 42, ring: m.isOwner, online: online),
      title: Row(
        children: [
          Flexible(child: Text(m.user.displayName + (isMe ? ' (شما)' : ''), maxLines: 1, overflow: TextOverflow.ellipsis)),
          if (m.isOwner) ...[const SizedBox(width: 6), Pill(label: 'سازنده', icon: FLucideIcons.crown, color: p.gold)],
        ],
      ),
      subtitle: Text(
        [
          if (m.chatMuted) 'گفتگو بسته',
          if (status?.buffering == true) 'در حال بافر',
          if (status != null && status!.buffering == false) 'در حال تماشا',
        ].join(' · '),
        style: context.text.labelSmall,
      ),
      trailing: canModerate
          ? PopupMenuButton<String>(
              tooltip: 'مدیریت عضو',
              icon: const Icon(FLucideIcons.ellipsisVertical),
              onSelected: (v) => v == 'kick' ? onKick() : onMute(),
              itemBuilder: (_) => [
                PopupMenuItem(value: 'mute', child: Text(m.chatMuted ? 'باز کردن گفتگو' : 'بستن گفتگو')),
                PopupMenuItem(value: 'kick', child: Text('خارج کردن از اتاق', style: TextStyle(color: p.danger))),
              ],
            )
          : null,
    );
  }
}

/// Entrance animation for list rows (participants joining, requests arriving).
class _Animated extends StatelessWidget {
  const _Animated({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: Motion.normal,
    curve: Motion.curve,
    builder: (_, t, c) => Opacity(opacity: t, child: Transform.translate(offset: Offset(0, 10 * (1 - t)), child: c)),
    child: child,
  );
}
