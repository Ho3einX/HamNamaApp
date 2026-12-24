import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../app/router/router.dart';
import '../../../../app/theme/tokens.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/banner_card.dart';
import '../../../../core/widgets/buttons.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../core/widgets/surfaces.dart';
import '../../../authentication/presentation/session_controller.dart';
import '../../../movies/presentation/providers.dart';
import '../../../rooms/presentation/room_controller.dart';

/// Invitation (copy / share / new link), rename, leave or close.
class RoomInfoPanel extends ConsumerStatefulWidget {
  const RoomInfoPanel({super.key});

  @override
  ConsumerState<RoomInfoPanel> createState() => _RoomInfoPanelState();
}

class _RoomInfoPanelState extends ConsumerState<RoomInfoPanel> {
  bool _busy = false;

  Future<void> _guard(Future<void> Function() f) async {
    setState(() => _busy = true);
    try {
      await f();
    } on AppFailure catch (e) {
      if (mounted) showFailure(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _ensureLink() async {
    final room = ref.read(roomControllerProvider).room!;
    // The backend only reveals the invite token at creation; afterwards a new one must be issued.
    final token = room.inviteToken ?? await ref.read(roomControllerProvider.notifier).rotateInvite();
    return AppConfig.inviteLink(token);
  }

  Future<void> _rename() async {
    final room = ref.read(roomControllerProvider).room!;
    final ctrl = TextEditingController(text: room.name);
    final name = await showAppSheet<String>(
      context,
      title: 'تغییر نام اتاق',
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.lg),
        child: Column(
          children: [
            TextField(controller: ctrl, autofocus: true, maxLength: 60),
            AppButton(label: 'ذخیره', onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim())),
          ],
        ),
      ),
    );
    ctrl.dispose();
    if (name == null || name.isEmpty || name == room.name) return;
    await _guard(() => ref.read(roomControllerProvider.notifier).rename(name));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final room = ref.watch(roomControllerProvider.select((s) => s.room))!;
    final me = ref.watch(currentUserIdProvider);
    final isOwner = room.ownerId == me;
    final link = room.inviteToken == null ? null : AppConfig.inviteLink(room.inviteToken!);
    final movie = ref.watch(movieDetailsProvider(room.movieId)).value;
    final nowPlaying = ref.watch(roomControllerProvider.select((s) => s.lastMediaTitle));
    return ListView(
      padding: const EdgeInsets.all(Space.md),
      children: [
        // what the room is watching, as a banner card
        BannerCard(
          banner: MovieBanner(url: movie?.backdrop ?? '', title: movie?.title ?? room.name, subtitle: nowPlaying, aspectRatio: 2.1),
          pills: [
            Pill(label: room.name, icon: FLucideIcons.tv, large: true),
            Pill(label: '${Fa.digits(room.members.length)} از ${Fa.digits(room.maxMembers)} نفر', icon: FLucideIcons.users, large: true),
          ],
        ),
        const SizedBox(height: Space.lg),
        if (isOwner) ...[
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(FLucideIcons.link, color: p.textSecondary, size: 18),
                    const SizedBox(width: Space.xs),
                    Text('لینک دعوت', style: context.text.titleSmall),
                  ],
                ),
                const SizedBox(height: Space.xs),
                Text(
                  link ?? 'برای امنیت، لینک فقط یک بار نمایش داده می‌شود. برای اشتراک، یک لینک تازه بساز.',
                  style: context.text.bodySmall,
                  textDirection: link == null ? null : TextDirection.ltr,
                ),
                const SizedBox(height: Space.sm),
                Row(
                  children: [
                    Expanded(
                      child: AppButton.secondary(
                        label: 'کپی',
                        icon: FLucideIcons.copy,
                        height: 44,
                        onPressed: _busy
                            ? null
                            : () => _guard(() async {
                                final l = await _ensureLink();
                                await Clipboard.setData(ClipboardData(text: l!));
                                if (context.mounted) showAppToast(context, 'لینک کپی شد.', success: true);
                              }),
                      ),
                    ),
                    const SizedBox(width: Space.xs),
                    Expanded(
                      child: AppButton(
                        label: 'اشتراک',
                        icon: FLucideIcons.share2,
                        height: 44,
                        onPressed: _busy
                            ? null
                            : () => _guard(() async {
                                final l = await _ensureLink();
                                await SharePlus.instance.share(ShareParams(text: 'بیا با هم «${room.name}» را در هم‌نما ببینیم:\n$l', subject: 'دعوت به هم‌نما'));
                              }),
                      ),
                    ),
                  ],
                ),
                TextButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _guard(() async {
                          await ref.read(roomControllerProvider.notifier).rotateInvite();
                          if (context.mounted) showAppToast(context, 'لینک جدید ساخته شد؛ لینک قبلی دیگر کار نمی‌کند.');
                        }),
                  icon: const Icon(FLucideIcons.refreshCw, size: 16),
                  label: const Text('ساخت لینک جدید (باطل کردن لینک قبلی)'),
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.sm),
          ListTile(leading: const Icon(FLucideIcons.pencil), title: const Text('تغییر نام اتاق'), onTap: _rename),
        ],
        ListTile(
          leading: Icon(FLucideIcons.lock, color: p.textSecondary),
          title: const Text('اتاق خصوصی'),
          subtitle: Text('پس از ${Fa.digits(room.inactivitySec ~/ 60)} دقیقه بی‌فعالیتی یا با بستن، اتاق و همهٔ پیام‌هایش کامل حذف می‌شود.'),
        ),
        const SizedBox(height: Space.lg),
        AppButton.danger(
          label: isOwner ? 'بستن و حذف اتاق' : 'ترک اتاق',
          icon: FLucideIcons.logOut,
          loading: _busy,
          onPressed: () async {
            final ok = await confirm(
              context,
              title: isOwner ? 'بستن اتاق' : 'ترک اتاق',
              message: isOwner ? 'اتاق برای همه بسته و همهٔ داده‌هایش حذف می‌شود.' : 'از اتاق خارج می‌شوی و برای ورود دوباره باید درخواست بدهی.',
              destructive: true,
              confirmLabel: isOwner ? 'بستن اتاق' : 'ترک اتاق',
            );
            if (!ok) return;
            await _guard(() => ref.read(roomControllerProvider.notifier).leave());
            if (context.mounted) context.go(Routes.home);
          },
        ),
      ],
    );
  }
}
