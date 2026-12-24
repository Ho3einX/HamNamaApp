import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/router/router.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/services/providers.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/surfaces.dart';
import '../domain/models.dart';
import 'subscription_providers.dart';

/// Plans, prices and features come only from the backend (nothing hard-coded here).
class PlansScreen extends ConsumerStatefulWidget {
  const PlansScreen({super.key});

  @override
  ConsumerState<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends ConsumerState<PlansScreen> with WidgetsBindingObserver {
  String? _busyPlan;
  bool _awaitingGateway = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // back from the bank page: the server has verified the payment by now (or will soon)
    if (state == AppLifecycleState.resumed && _awaitingGateway) {
      _awaitingGateway = false;
      ref.invalidate(mySubscriptionProvider);
    }
  }

  Future<void> _buy(Plan plan, PaymentMethods methods) async {
    final choice = methods.zarinpal && methods.cardToCard != null
        ? await showAppSheet<String>(
            context,
            title: 'روش پرداخت',
            builder: (ctx) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(leading: const Icon(FLucideIcons.creditCard), title: const Text('پرداخت آنلاین (زرین‌پال)'), onTap: () => Navigator.of(ctx).pop('zp')),
                ListTile(leading: const Icon(FLucideIcons.arrowLeftRight), title: const Text('کارت به کارت'), subtitle: const Text('پس از بررسی رسید فعال می‌شود'), onTap: () => Navigator.of(ctx).pop('card')),
                const SizedBox(height: Space.md),
              ],
            ),
          )
        : (methods.zarinpal ? 'zp' : (methods.cardToCard != null ? 'card' : null));
    if (choice == null || !mounted) return;
    if (choice == 'card') {
      context.push(Routes.cardToCard(plan.id));
      return;
    }
    setState(() => _busyPlan = plan.id);
    try {
      final r = await ref.read(subscriptionsRepositoryProvider).purchase(plan.id);
      _awaitingGateway = true;
      final ok = await launchUrl(r.payUrl, mode: LaunchMode.externalApplication);
      if (!ok && mounted) showAppToast(context, 'باز کردن درگاه ممکن نشد.', error: true);
    } on AppFailure catch (f) {
      if (mounted) showFailure(context, f);
    } on FormatException {
      if (mounted) showAppToast(context, 'آدرس درگاه نامعتبر است.', error: true);
    } finally {
      if (mounted) setState(() => _busyPlan = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final plans = ref.watch(plansProvider);
    final me = ref.watch(mySubscriptionProvider);
    final methods = ref.watch(paymentMethodsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('اشتراک ویژه'), actions: [IconButton(tooltip: 'سوابق پرداخت', onPressed: () => context.push(Routes.payments), icon: const Icon(FLucideIcons.receipt))]),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(plansProvider);
          ref.invalidate(mySubscriptionProvider);
          ref.invalidate(paymentMethodsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.all(Space.md),
          children: [
            me.maybeWhen(
              data: (m) => _Current(m: m),
              orElse: () => const SizedBox.shrink(),
            ),
            const SectionHeader(title: 'طرح‌ها', padding: EdgeInsets.only(top: Space.md, bottom: Space.xs)),
            plans.when(
              loading: () => const SizedBox(height: 200, child: LoadingView()),
              error: (e, _) => ErrorView(error: e, compact: true, onRetry: () => ref.invalidate(plansProvider)),
              data: (list) {
                if (list.isEmpty) return const StateView(illustration: Illustrations.premium, title: 'فعلاً طرحی فعال نیست', compact: true);
                final m = methods.value;
                return Column(
                  children: [
                    for (final (i, plan) in list.indexed)
                      Padding(
                        padding: const EdgeInsets.only(bottom: Space.sm),
                        child: _PlanCard(
                          plan: plan,
                          highlight: i == list.length ~/ 2,
                          busy: _busyPlan == plan.id,
                          onBuy: m == null || (!m.zarinpal && m.cardToCard == null) ? null : () => _buy(plan, m),
                        ),
                      ),
                    if (m != null && !m.zarinpal && m.cardToCard == null)
                      Text('روش پرداختی فعال نیست. کمی بعد دوباره سر بزن.', style: context.text.bodySmall?.copyWith(color: p.warning)),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Current extends StatelessWidget {
  const _Current({required this.m});
  final MySubscription m;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(Space.md),
      decoration: BoxDecoration(gradient: m.isPaid ? p.brandGradient : null, color: m.isPaid ? null : p.surfaceHigh, borderRadius: Radii.card),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(m.isPaid ? (m.planName ?? 'اشتراک ویژه') : 'حساب رایگان', style: context.text.titleLarge?.copyWith(color: m.isPaid ? Colors.white : null)),
          const SizedBox(height: 4),
          Text(
            m.isPaid ? 'فعال تا ${Fa.date(m.endsAt)}' : 'امکانات فعلی: ${m.features.describe().join('، ')}',
            style: context.text.bodyMedium?.copyWith(color: m.isPaid ? Colors.white70 : null),
          ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.plan, required this.highlight, required this.busy, required this.onBuy});
  final Plan plan;
  final bool highlight;
  final bool busy;
  final VoidCallback? onBuy;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      // Flat card; the recommended plan is tinted instead of outlined.
      decoration: BoxDecoration(borderRadius: Radii.card, color: highlight ? p.primary.withValues(alpha: p.isDark ? .18 : .08) : p.surface),
      padding: const EdgeInsets.all(Space.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(plan.name, style: context.text.titleLarge)),
              if (highlight) Pill(label: 'پیشنهاد ما', color: p.link),
            ],
          ),
          if (plan.description != null) Text(plan.description!, style: context.text.bodySmall),
          const SizedBox(height: Space.xs),
          Text(Fa.money(plan.price), style: context.text.headlineSmall?.copyWith(color: p.link)),
          Text('${Fa.digits(plan.durationDays)} روز', style: context.text.labelMedium),
          const SizedBox(height: Space.sm),
          for (final f in plan.features.describe())
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(children: [Icon(FLucideIcons.check, size: 16, color: p.success), const SizedBox(width: 6), Expanded(child: Text(f, style: context.text.bodyMedium))]),
            ),
          const SizedBox(height: Space.sm),
          highlight ? AppButton(label: 'خرید', loading: busy, onPressed: onBuy) : AppButton.secondary(label: 'خرید', loading: busy, onPressed: onBuy),
        ],
      ),
    );
  }
}
