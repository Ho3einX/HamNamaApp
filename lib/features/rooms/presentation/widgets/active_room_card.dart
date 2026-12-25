import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/router.dart';
import '../../../../app/theme/tokens.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/motion.dart';
import '../../../../core/widgets/avatar.dart';
import '../../../../core/widgets/media_image.dart';
import '../../../movies/presentation/providers.dart';
import '../../domain/models.dart';
import '../room_controller.dart';

/// "You are in a room" card on Home (rooms are private, so there is no public discovery list).
class ActiveRoomCard extends ConsumerWidget {
  const ActiveRoomCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final room = ref.watch(roomControllerProvider.select((s) => s.room));
    final pending = ref.watch(roomControllerProvider.select((s) => s.pendingJoinRoomId));
    final p = context.palette;
    if (room == null && pending == null) return const SizedBox.shrink();
    if (room == null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(Space.md, Space.md, Space.md, 0),
        child: Container(
          padding: const EdgeInsets.all(Space.md),
          decoration: BoxDecoration(color: p.surfaceHigh, borderRadius: Radii.card),
          child: Row(
            children: [
              const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)),
              const SizedBox(width: Space.sm),
              Expanded(child: Text('درخواست پیوستن شما منتظر تأیید سازنده اتاق است.', style: context.text.bodyMedium)),
            ],
          ),
        ),
      );
    }
    final movie = ref.watch(movieDetailsProvider(room.movieId)).value;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.md, Space.md, Space.md, 0),
      child: Material(
        borderRadius: Radii.card,
        clipBehavior: Clip.antiAlias,
        color: p.primary.withValues(alpha: p.isDark ? .16 : .08),
        child: Pressable(
          semanticLabel: 'ورود به اتاق فعال',
          onTap: () => context.push(Routes.room),
          child: Padding(
            padding: const EdgeInsets.all(Space.sm),
            child: Row(
              children: [
                SizedBox(width: 54, child: MediaImage(url: movie?.poster ?? '', aspectRatio: 2 / 3, radius: const BorderRadius.all(Radius.circular(10)))),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _LiveDot(playing: room.playback.status == PlaybackStatus.playing),
                          const SizedBox(width: 6),
                          Text(room.playback.isPlaying ? 'در حال پخش' : 'اتاق فعال شما', style: context.text.labelMedium?.copyWith(color: p.link)),
                        ],
                      ),
                      Text(room.name, style: context.text.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text(movie?.title ?? '', style: context.text.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          for (final m in room.members.take(4)) Padding(padding: const EdgeInsetsDirectional.only(end: 2), child: UserAvatar(user: m.user, size: 22)),
                          const SizedBox(width: 4),
                          Text('${Fa.digits(room.members.length)}/${Fa.digits(room.maxMembers)}', style: context.text.labelSmall),
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(FLucideIcons.chevronLeft, color: p.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LiveDot extends StatefulWidget {
  const _LiveDot({required this.playing});
  final bool playing;

  @override
  State<_LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<_LiveDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return FadeTransition(
      opacity: widget.playing ? Tween(begin: .35, end: 1.0).animate(_c) : const AlwaysStoppedAnimation(1),
      child: Container(width: 8, height: 8, decoration: BoxDecoration(color: widget.playing ? p.primary : p.success, shape: BoxShape.circle)),
    );
  }
}
