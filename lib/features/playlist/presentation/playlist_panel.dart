import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/router.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/surfaces.dart';
import '../../authentication/presentation/session_controller.dart';
import '../../movie_details/presentation/widgets/variant_list.dart';
import '../../movies/presentation/providers.dart';
import '../../rooms/presentation/room_controller.dart';
import '../../subscriptions/presentation/subscription_providers.dart';

/// Shared queue. Managed by the owner; entitlements (free vs. paid) come from the backend.
class PlaylistPanel extends ConsumerWidget {
  const PlaylistPanel({super.key});

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final room = ref.read(roomControllerProvider).room!;
    final mediaId = await showAppSheet<String>(
      context,
      title: 'افزودن به صف',
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final d = ref.watch(movieDetailsProvider(room.movieId));
          return d.when(
            loading: () => const SizedBox(height: 160, child: LoadingView()),
            error: (e, _) => ErrorView(error: e, compact: true),
            data: (details) => Padding(
              padding: const EdgeInsets.fromLTRB(Space.md, 0, Space.md, Space.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('از «${details.title}»؛ برای عنوان دیگر از صفحهٔ آن فیلم اقدام کن.', style: ctx.text.bodySmall),
                  const SizedBox(height: Space.sm),
                  VariantList(details: details, onSelect: (v) => Navigator.of(ctx).pop(v.mediaId)),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (mediaId == null) return;
    try {
      await ref.read(roomControllerProvider.notifier).playlistAdd(mediaId);
    } on AppFailure catch (f) {
      if (context.mounted) _explain(context, f);
    }
  }

  void _explain(BuildContext context, AppFailure f) {
    if (f.isFeatureLocked) {
      confirm(context, title: 'امکان ویژه', message: f.message, confirmLabel: 'مشاهده اشتراک‌ها').then((go) {
        if (go && context.mounted) context.push(Routes.plans);
      });
    } else {
      showFailure(context, f);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final s = ref.watch(roomControllerProvider);
    final me = ref.watch(currentUserIdProvider);
    final isOwner = s.room?.ownerId == me;
    final items = s.playlist;
    final sub = ref.watch(mySubscriptionProvider).value;
    final locked = isOwner && sub != null && !sub.features.playlist;
    final ctrl = ref.read(roomControllerProvider.notifier);
    final details = s.room == null ? null : ref.watch(movieDetailsProvider(s.room!.movieId)).value;
    final current = s.playback?.mediaId;

    return Column(
      children: [
        if (current != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.md, Space.md, Space.md, 0),
            child: SurfaceCard(
              color: p.surfaceHigh,
              child: Row(
                children: [
                  Icon(FLucideIcons.audioLines, color: p.primary),
                  const SizedBox(width: Space.sm),
                  Expanded(child: Text('در حال پخش: ${details?.labelFor(current) ?? s.lastMediaTitle ?? ''}', style: context.text.titleSmall, maxLines: 2)),
                ],
              ),
            ),
          ),
        Expanded(
          child: items.isEmpty
              ? StateView(
                  compact: true,
                  illustration: Illustrations.emptyRooms,
                  title: 'صف پخش خالی است',
                  message: isOwner ? (locked ? 'صف پخش مخصوص اشتراک ویژه است.' : 'قسمت یا نسخهٔ بعدی را اضافه کن تا بعد از این یکی خودکار پخش شود.') : 'سازنده اتاق صف را مدیریت می‌کند.',
                )
              : ReorderableListView.builder(
                  padding: const EdgeInsets.all(Space.md),
                  buildDefaultDragHandles: isOwner,
                  itemCount: items.length,
                  onReorderItem: (from, to) async {
                    if (!isOwner) return;
                    final list = [...items];
                    final it = list.removeAt(from);
                    list.insert(to, it);
                    try {
                      await ctrl.playlistReorder(list);
                    } on AppFailure catch (f) {
                      if (context.mounted) _explain(context, f);
                    }
                  },
                  itemBuilder: (_, i) {
                    final it = items[i];
                    return Padding(
                      key: ValueKey(it.id),
                      padding: const EdgeInsets.only(bottom: Space.xs),
                      child: SurfaceCard(
                        padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: Space.xs),
                        child: Row(
                          children: [
                            CircleAvatar(radius: 14, backgroundColor: p.surfaceHighest, child: Text(Fa.digits(i + 1), style: context.text.labelMedium)),
                            const SizedBox(width: Space.sm),
                            Expanded(child: Text(details != null && it.movieId == details.id ? details.labelFor(it.mediaId) : it.title, style: context.text.titleSmall, maxLines: 2)),
                            if (isOwner)
                              IconButton(
                                tooltip: 'حذف از صف',
                                icon: Icon(FLucideIcons.trash2, size: 18, color: p.danger),
                                onPressed: () => ctrl.playlistRemove(it.id).catchError((Object e) {
                                  if (context.mounted) showFailure(context, e);
                                }),
                              ),
                            if (isOwner) const Icon(FLucideIcons.gripVertical, size: 18),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        if (isOwner)
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(Space.md),
              child: AppButton.secondary(
                label: locked ? 'صف پخش (اشتراک ویژه)' : 'افزودن به صف',
                icon: locked ? FLucideIcons.lock : FLucideIcons.listPlus,
                onPressed: locked ? () => context.push(Routes.plans) : () => _add(context, ref),
              ),
            ),
          ),
      ],
    );
  }
}
