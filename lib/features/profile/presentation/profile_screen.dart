import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/router.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/avatar.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/surfaces.dart';
import '../../authentication/presentation/session_controller.dart';
import '../../subscriptions/presentation/subscription_providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final s = ref.watch(sessionProvider);
    final me = s is SignedIn ? s.me : null;
    final sub = ref.watch(mySubscriptionProvider);
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(sessionProvider.notifier).refreshMe();
          ref.invalidate(mySubscriptionProvider);
        },
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            // Telegram profile header: flat surface, big avatar, name, phone. Edit is a round icon action.
            Material(
              color: p.surface,
              child: Padding(
                padding: EdgeInsets.fromLTRB(Space.lg, MediaQuery.paddingOf(context).top + Space.md, Space.xs, Space.lg),
                child: Row(
                  children: [
                    Hero(tag: 'me-avatar', child: UserAvatar(user: me?.profile, size: 72)),
                    const SizedBox(width: Space.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(me?.profile?.displayName ?? '', style: context.text.headlineSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 2),
                          Text(Fa.digits(me?.phone ?? ''), style: context.text.bodyMedium?.copyWith(color: p.textMuted), textDirection: TextDirection.ltr),
                        ],
                      ),
                    ),
                    CircleIconButton(icon: FLucideIcons.pencil, tooltip: 'ویرایش پروفایل', filled: false, color: p.link, onPressed: () => context.push(Routes.editProfile)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: Space.xs),
            sub.when(
              loading: () => const SizedBox(height: 72, child: LoadingView()),
              error: (e, _) => ErrorView(error: e, compact: true, onRetry: () => ref.invalidate(mySubscriptionProvider)),
              data: (m) => TgSection(
                title: 'اشتراک',
                children: [
                  TgTile(
                    icon: m.isPaid ? FLucideIcons.crown : FLucideIcons.sparkles,
                    iconColor: m.isPaid ? const Color(0xFFF5A623) : const Color(0xFF8E62E6),
                    title: m.isPaid ? (m.planName ?? 'اشتراک ویژه') : 'حساب رایگان',
                    subtitle: m.isPaid ? 'تا ${Fa.date(m.endsAt)} · ${Fa.digits(m.daysLeft ?? 0)} روز مانده' : 'برای صف پخش و تعویض فیلم، اشتراک بگیر.',
                    trailing: m.isPaid ? null : Text('ارتقا', style: context.text.labelLarge?.copyWith(color: p.link)),
                    onTap: () => context.push(Routes.plans),
                  ),
                ],
              ),
            ),
            TgSection(
              children: [
                TgTile(icon: FLucideIcons.heart, iconColor: const Color(0xFFEB5545), title: 'علاقه‌مندی‌ها', onTap: () => context.push(Routes.favorites)),
                TgTile(icon: FLucideIcons.receipt, iconColor: const Color(0xFF3FB950), title: 'پرداخت‌ها و سوابق اشتراک', onTap: () => context.push(Routes.payments)),
                TgTile(icon: FLucideIcons.monitorSmartphone, iconColor: const Color(0xFFF09A37), title: 'دستگاه‌ها و نشست‌ها', onTap: () => context.push(Routes.sessions)),
                TgTile(icon: FLucideIcons.settings, iconColor: const Color(0xFF8E8E93), title: 'تنظیمات', onTap: () => context.push(Routes.settings)),
              ],
            ),
            TgSection(
              children: [
                TgTile(
                  icon: FLucideIcons.logOut,
                  title: 'خروج از حساب',
                  danger: true,
                  onTap: () async {
                    if (await confirm(context, title: 'خروج', message: 'از حساب خارج می‌شوی و داده‌های ذخیره‌شده روی این دستگاه پاک می‌شود.', confirmLabel: 'خروج', destructive: true)) {
                      await ref.read(sessionProvider.notifier).logout();
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: Space.xxl),
          ],
        ),
      ),
    );
  }
}
