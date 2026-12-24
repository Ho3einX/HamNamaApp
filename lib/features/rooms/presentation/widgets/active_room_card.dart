import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/router.dart';
import '../../../../app/theme/tokens.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/avatar.dart';
import '../../../../core/widgets/banner_card.dart';
import '../../../../core/widgets/buttons.dart';
import '../../../../core/widgets/surfaces.dart';
import '../../../movies/presentation/providers.dart';
import '../../domain/models.dart';
import '../room_controller.dart';

/// "You are in a room" banner card on Home and the My-room tab (rooms are private, so there is no public discovery list).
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
          decoration: BoxDecoration(color: p.surface, borderRadius: Radii.card),
          child: Row(
            children: [
              SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2, color: p.primary)),
              const SizedBox(width: Space.sm),
              Expanded(child: Text('درخواست پیوستن شما منتظر تأیید سازنده اتاق است.', style: context.text.bodyMedium)),
            ],
          ),
        ),
      );
    }
    final movie = ref.watch(movieDetailsProvider(room.movieId)).value;
    final playing = room.playback.isPlaying;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.md, Space.xs, Space.md, Space.xs),
      child: BannerCard(
        filled: true,
        onTap: () => context.push(Routes.room),
        banner: MovieBanner(
          url: movie == null ? '' : movie.backdrop,
          title: room.name,
          subtitle: movie?.title,
          aspectRatio: 2.2,
          radius: Radii.bannerInner,
          badge: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: Colors.black.withValues(alpha: .45), borderRadius: Radii.pill),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _LiveDot(playing: room.playback.status == PlaybackStatus.playing),
                const SizedBox(width: 6),
                Text(playing ? 'در حال پخش' : 'اتاق فعال شما', style: context.text.labelSmall?.copyWith(color: Colors.white)),
              ],
            ),
          ),
        ),
        footer: Row(
          children: [
            for (final m in room.members.take(5)) Padding(padding: const EdgeInsetsDirectional.only(end: 4), child: UserAvatar(user: m.user, size: 26)),
            const SizedBox(width: 4),
            Pill(label: '${Fa.digits(room.members.length)} از ${Fa.digits(room.maxMembers)} نفر', icon: FLucideIcons.users, large: true),
          ],
        ),
        action: AppButton(label: 'ورود به اتاق', icon: FLucideIcons.logIn, height: 46, onPressed: () => context.push(Routes.room)),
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
