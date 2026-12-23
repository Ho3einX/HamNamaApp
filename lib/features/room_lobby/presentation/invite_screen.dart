import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/router.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/services/deep_links.dart';
import '../../../core/services/providers.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/avatar.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/media_image.dart';
import '../../rooms/domain/models.dart';
import '../../rooms/presentation/room_controller.dart';

final _previewProvider = FutureProvider.autoDispose.family<InvitePreview, String>((ref, token) => ref.watch(roomsRepositoryProvider).preview(token));

/// Landing page of an invitation link. The link alone grants nothing: it lets a signed-in user ask the owner.
class InviteScreen extends ConsumerStatefulWidget {
  const InviteScreen({super.key, required this.token});
  final String token;

  @override
  ConsumerState<InviteScreen> createState() => _InviteScreenState();
}

class _InviteScreenState extends ConsumerState<InviteScreen> {
  bool _busy = false;

  Future<void> _request() async {
    setState(() => _busy = true);
    try {
      await ref.read(roomControllerProvider.notifier).requestJoin(widget.token);
      ref.invalidate(_previewProvider(widget.token));
    } on AppFailure catch (f) {
      if (mounted) showFailure(context, f);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (!InviteLinks.isValidToken(widget.token)) {
      return Scaffold(appBar: AppBar(), body: const StateView(illustration: Illustrations.error, title: 'لینک دعوت معتبر نیست'));
    }
    final preview = ref.watch(_previewProvider(widget.token));
    final room = ref.watch(roomControllerProvider.select((s) => s.room));
    final pending = ref.watch(roomControllerProvider.select((s) => s.pendingJoinRoomId));
    final rejected = ref.watch(roomControllerProvider.select((s) => s.joinRejected));

    // accepted while on this page -> go straight into the room
    ref.listen(roomControllerProvider.select((s) => s.room?.id), (prev, next) {
      final pv = ref.read(_previewProvider(widget.token)).value;
      if (next != null && pv != null && next == pv.roomId) context.pushReplacement(Routes.room);
    });

    return Scaffold(
      appBar: AppBar(title: const Text('دعوت به اتاق')),
      body: preview.when(
        loading: () => const LoadingView(),
        error: (e, _) {
          final code = e is AppFailure ? e.code : '';
          return StateView(
            illustration: code == 'ROOM_NOT_FOUND' ? Illustrations.expired : Illustrations.error,
            title: switch (code) {
              'ROOM_NOT_FOUND' => 'این اتاق دیگر وجود ندارد',
              'ROOM_BANNED' => 'امکان ورود به این اتاق را ندارید',
              _ => 'بارگذاری دعوت ممکن نشد',
            },
            message: e is AppFailure ? e.message : null,
            action: AppButton.outline(label: 'بازگشت به خانه', expand: false, onPressed: () => context.go(Routes.home)),
          );
        },
        data: (pv) {
          final inThis = room?.id == pv.roomId;
          final inOther = room != null && !inThis;
          final waiting = pv.myRequest == 'PENDING' || pending == pv.roomId;
          return ListView(
            padding: const EdgeInsets.all(Space.lg),
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.all(Radius.circular(Radii.lg)),
                child: Stack(
                  children: [
                    MediaImage(url: pv.moviePoster, aspectRatio: 16 / 10, radius: BorderRadius.zero),
                    Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: p.posterScrim))),
                    PositionedDirectional(
                      start: Space.md,
                      end: Space.md,
                      bottom: Space.md,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(pv.name, style: context.text.headlineSmall?.copyWith(color: Colors.white)),
                          Text(pv.movieTitle, style: context.text.bodyMedium?.copyWith(color: Colors.white70)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Space.md),
              Row(
                children: [
                  UserAvatar(user: pv.owner, size: 40),
                  const SizedBox(width: Space.sm),
                  Expanded(child: Text('سازنده: ${pv.owner?.displayName ?? '—'}', style: context.text.titleSmall)),
                  Icon(FLucideIcons.users, size: 16, color: p.textMuted),
                  const SizedBox(width: 4),
                  Text('${Fa.digits(pv.memberCount)}/${Fa.digits(pv.maxMembers)}', style: context.text.labelMedium),
                ],
              ),
              const SizedBox(height: Space.xl),
              if (inThis)
                AppButton(label: 'ورود به اتاق', icon: FLucideIcons.logIn, onPressed: () => context.pushReplacement(Routes.room))
              else if (inOther)
                Text('شما در اتاق دیگری هستید. برای پیوستن، ابتدا از آن خارج شوید.', style: context.text.bodyMedium?.copyWith(color: p.warning), textAlign: TextAlign.center)
              else if (pv.isFull)
                Text('ظرفیت این اتاق تکمیل است.', style: context.text.bodyMedium?.copyWith(color: p.warning), textAlign: TextAlign.center)
              else if (waiting)
                Column(
                  children: [
                    const BrandSpinner(),
                    const SizedBox(height: Space.sm),
                    Text('درخواستت ارسال شد؛ منتظر تأیید سازنده اتاق باش.', style: context.text.bodyMedium, textAlign: TextAlign.center),
                  ],
                )
              else ...[
                if (rejected || pv.myRequest == 'REJECTED')
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.sm),
                    child: Text('درخواست قبلی رد شد؛ می‌توانی دوباره درخواست بدهی.', style: context.text.bodySmall?.copyWith(color: p.danger), textAlign: TextAlign.center),
                  ),
                AppButton(label: 'درخواست پیوستن', icon: FLucideIcons.userPlus, loading: _busy, onPressed: _request),
              ],
            ],
          );
        },
      ),
    );
  }
}
