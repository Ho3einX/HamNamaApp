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
            Container(
              padding: EdgeInsets.fromLTRB(Space.lg, MediaQuery.paddingOf(context).top + Space.lg, Space.lg, Space.lg),
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [p.primary.withValues(alpha: .28), p.background]),
              ),
              child: Column(
                children: [
                  Hero(tag: 'me-avatar', child: UserAvatar(user: me?.profile, size: 96, ring: true)),
                  const SizedBox(height: Space.sm),
                  Text(me?.profile?.displayName ?? '', style: context.text.headlineSmall),
                  Text(Fa.digits(me?.phone ?? ''), style: context.text.bodyMedium, textDirection: TextDirection.ltr),
                  const SizedBox(height: Space.sm),
                  AppButton.outline(label: 'ویرایش پروفایل', icon: FLucideIcons.pencil, expand: false, height: 40, onPressed: () => context.push(Routes.editProfile)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.md),
              child: sub.when(
                loading: () => const SizedBox(height: 90, child: LoadingView()),
                error: (e, _) => ErrorView(error: e, compact: true, onRetry: () => ref.invalidate(mySubscriptionProvider)),
                data: (m) => SurfaceCard(
                  onTap: () => context.push(Routes.plans),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(gradient: m.isPaid ? p.brandGradient : null, color: m.isPaid ? null : p.surfaceHighest, shape: BoxShape.circle),
                        child: Icon(m.isPaid ? FLucideIcons.crown : FLucideIcons.sparkles, color: Colors.white),
                      ),
                      const SizedBox(width: Space.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(m.isPaid ? (m.planName ?? 'اشتراک ویژه') : 'حساب رایگان', style: context.text.titleMedium),
                            Text(
                              m.isPaid ? 'تا ${Fa.date(m.endsAt)} (${Fa.digits(m.daysLeft ?? 0)} روز)' : 'برای صف پخش و تعویض فیلم، اشتراک بگیر.',
                              style: context.text.bodySmall,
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
            const SizedBox(height: Space.sm),
            _Item(icon: FLucideIcons.heart, title: 'علاقه‌مندی‌ها', onTap: () => context.push(Routes.favorites)),
            _Item(icon: FLucideIcons.receipt, title: 'پرداخت‌ها و سوابق اشتراک', onTap: () => context.push(Routes.payments)),
            _Item(icon: FLucideIcons.monitorSmartphone, title: 'دستگاه‌ها و نشست‌ها', onTap: () => context.push(Routes.sessions)),
            _Item(icon: FLucideIcons.settings, title: 'تنظیمات', onTap: () => context.push(Routes.settings)),
            const SizedBox(height: Space.md),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.md),
              child: AppButton.outline(
                label: 'خروج از حساب',
                icon: FLucideIcons.logOut,
                onPressed: () async {
                  if (await confirm(context, title: 'خروج', message: 'از حساب خارج می‌شوی و داده‌های ذخیره‌شده روی این دستگاه پاک می‌شود.', confirmLabel: 'خروج', destructive: true)) {
                    await ref.read(sessionProvider.notifier).logout();
                  }
                },
              ),
            ),
            const SizedBox(height: Space.xxl),
          ],
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.icon, required this.title, required this.onTap});
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: Space.lg),
      leading: Icon(icon, color: p.gold),
      title: Text(title, style: context.text.titleSmall),
      trailing: Icon(FLucideIcons.chevronLeft, color: p.textMuted, size: 18),
      onTap: onTap,
    );
  }
}
