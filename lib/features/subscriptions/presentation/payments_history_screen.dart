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
          padding: const EdgeInsets.only(top: Space.xs),
          children: [
            pays.when(
              loading: () => const SizedBox(height: 120, child: LoadingView()),
              error: (e, _) => ErrorView(error: e, compact: true, onRetry: () => ref.invalidate(_paymentsProvider)),
              data: (page) => TgSection(
                title: 'پرداخت‌ها',
                footer: page.items.isEmpty ? 'پرداختی ثبت نشده است.' : null,
                children: [
                  for (final x in page.items)
                    TgTile(
                      icon: x.method == 'ZARINPAL' ? FLucideIcons.creditCard : FLucideIcons.arrowLeftRight,
                      iconColor: x.method == 'ZARINPAL' ? const Color(0xFFF5A623) : p.primary,
                      title: x.planName ?? 'اشتراک',
                      subtitle: '${Fa.money(x.amount)} · ${Fa.date(x.createdAt)}',
                      trailing: Text(
                        x.statusLabel,
                        style: context.text.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: switch (x.status) {
                            'PAID' => p.success,
                            'PENDING' => p.warning,
                            _ => p.danger,
                          },
                        ),
                      ),
                    ),
                ],
              ),
            ),
            hist.when(
              loading: () => const SizedBox(height: 120, child: LoadingView()),
              error: (e, _) => ErrorView(error: e, compact: true, onRetry: () => ref.invalidate(_historyProvider)),
              data: (page) => TgSection(
                title: 'سوابق اشتراک',
                footer: page.items.isEmpty ? 'هنوز اشتراکی نداشته‌اید.' : null,
                children: [
                  for (final h in page.items)
                    TgTile(icon: FLucideIcons.crown, iconColor: const Color(0xFF8E62E6), title: h.planName, subtitle: '${Fa.date(h.startsAt)} تا ${Fa.date(h.endsAt)}'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
