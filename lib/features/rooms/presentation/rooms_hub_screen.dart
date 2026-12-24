import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/router.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/services/deep_links.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/feedback.dart';
import '../../subscriptions/presentation/subscription_providers.dart';
import 'room_controller.dart';
import 'widgets/active_room_card.dart';

/// "My room" tab: the active room, a pending request, or how to start one / join with a link.
class RoomsHubScreen extends ConsumerWidget {
  const RoomsHubScreen({super.key});

  Future<void> _pasteLink(BuildContext context) async {
    final ctrl = TextEditingController();
    final token = await showAppSheet<String>(
      context,
      title: 'پیوستن با لینک دعوت',
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: ctrl,
              autofocus: true,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(hintText: 'https://…/room/…'),
            ),
            const SizedBox(height: Space.md),
            AppButton(
              label: 'بررسی دعوت',
              onPressed: () {
                final raw = ctrl.text.trim();
                final uri = Uri.tryParse(raw);
                final t = (uri == null ? null : InviteLinks.tokenFrom(uri)) ?? (InviteLinks.isValidToken(raw) ? raw : null);
                Navigator.of(ctx).pop(t ?? '');
              },
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
    if (token == null || !context.mounted) return;
    if (token.isEmpty) {
      showAppToast(context, 'لینک دعوت معتبر نیست.', error: true);
      return;
    }
    context.push(Routes.invite(token));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(roomControllerProvider);
    final sub = ref.watch(mySubscriptionProvider).value;
    final p = context.palette;
    return Scaffold(
      appBar: AppBar(title: const Text('اتاق من')),
      floatingActionButton: s.room == null && s.pendingJoinRoomId == null
          ? FloatingActionButton(tooltip: 'پیوستن با لینک دعوت', onPressed: () => _pasteLink(context), child: const Icon(FLucideIcons.link))
          : null,
      body: RefreshIndicator(
        onRefresh: () => ref.read(roomControllerProvider.notifier).refreshMine(),
        child: ListView(
          padding: const EdgeInsets.only(bottom: Space.xxl),
          children: [
            if (s.room != null || s.pendingJoinRoomId != null)
              const ActiveRoomCard()
            else
              Padding(
                padding: const EdgeInsets.all(Space.md),
                child: StateView(
                  illustration: Illustrations.createRoom,
                  title: 'هنوز در اتاقی نیستی',
                  message: 'از صفحهٔ هر فیلم یا سریال یک اتاق خصوصی بساز، یا با لینک دعوت دوستت وارد شو.',
                  action: Column(
                    children: [
                      AppButton(label: 'انتخاب فیلم برای اتاق', icon: FLucideIcons.clapperboard, onPressed: () => context.go(Routes.home)),
                      const SizedBox(height: Space.xs),
                      AppButton.outline(label: 'وارد کردن لینک دعوت', icon: FLucideIcons.link, onPressed: () => _pasteLink(context)),
                    ],
                  ),
                ),
              ),
            if (s.joinRejected)
              Padding(
                padding: const EdgeInsets.all(Space.md),
                child: Text('درخواست قبلی شما رد شد.', style: context.text.bodyMedium?.copyWith(color: p.danger)),
              ),
            if (sub != null && sub.roomsPerWeek != null)
              Padding(
                padding: const EdgeInsets.all(Space.md),
                child: Text('سهمیهٔ این هفته: ${Fa.digits(sub.roomsThisWeek)} از ${Fa.digits(sub.roomsPerWeek)} اتاق', style: context.text.bodySmall),
              ),
          ],
        ),
      ),
    );
  }
}
