import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens.dart';
import '../../../core/services/providers.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/surfaces.dart';

final _paymentsProvider = FutureProvider.autoDispose((ref) => ref.watch(subscriptionsRepositoryProvider).myPayments());
final _historyProvider = FutureProvider.autoDispose((ref) => ref.watch(subscriptionsRepositoryProvider).history());

class PaymentsHistoryScreen extends ConsumerWidget {
  const PaymentsHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final pays = ref.watch(_paymentsProvider);
    final hist = ref.watch(_historyProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('پرداخت‌ها و اشتراک‌ها')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(_paymentsProvider);
          ref.invalidate(_historyProvider);
        },
        child: ListView(
          padding: const EdgeInsets.all(Space.md),
          children: [
            const SectionHeader(title: 'پرداخت‌ها', padding: EdgeInsets.only(bottom: Space.xs)),
            pays.when(
              loading: () => const SizedBox(height: 120, child: LoadingView()),
              error: (e, _) => ErrorView(error: e, compact: true, onRetry: () => ref.invalidate(_paymentsProvider)),
              data: (page) => page.items.isEmpty
                  ? Text('پرداختی ثبت نشده است.', style: context.text.bodyMedium)
                  : Column(
                      children: [
                        for (final x in page.items)
                          Padding(
                            padding: const EdgeInsets.only(bottom: Space.xs),
                            child: SurfaceCard(
                              child: Row(
                                children: [
                                  Icon(x.method == 'ZARINPAL' ? FLucideIcons.creditCard : FLucideIcons.arrowLeftRight, color: p.gold),
                                  const SizedBox(width: Space.sm),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(x.planName ?? 'اشتراک', style: context.text.titleSmall),
                                        Text('${Fa.money(x.amount)} · ${Fa.date(x.createdAt)}', style: context.text.labelSmall),
                                      ],
                                    ),
                                  ),
                                  Pill(
                                    label: x.statusLabel,
                                    color: switch (x.status) {
                                      'PAID' => p.success,
                                      'PENDING' => p.warning,
                                      _ => p.danger,
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
            const SectionHeader(title: 'سوابق اشتراک', padding: EdgeInsets.only(top: Space.lg, bottom: Space.xs)),
            hist.when(
              loading: () => const SizedBox(height: 120, child: LoadingView()),
              error: (e, _) => ErrorView(error: e, compact: true, onRetry: () => ref.invalidate(_historyProvider)),
              data: (page) => page.items.isEmpty
                  ? Text('هنوز اشتراکی نداشته‌اید.', style: context.text.bodyMedium)
                  : Column(
                      children: [
                        for (final h in page.items)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(FLucideIcons.crown, color: p.textSecondary),
                            title: Text(h.planName),
                            subtitle: Text('${Fa.date(h.startsAt)} تا ${Fa.date(h.endsAt)}'),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
