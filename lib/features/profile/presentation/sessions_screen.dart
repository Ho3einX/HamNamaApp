import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/services/providers.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/surfaces.dart';
import '../../authentication/domain/user.dart';

final _sessionsProvider = FutureProvider.autoDispose((ref) => ref.watch(authRepositoryProvider).sessions());

class SessionsScreen extends ConsumerWidget {
  const SessionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final list = ref.watch(_sessionsProvider);
    return LargeTitleScaffold(
      title: 'دستگاه‌ها',
      onRefresh: () async => ref.invalidate(_sessionsProvider),
      slivers: [
        list.when(
        loading: () => const SliverFillRemaining(hasScrollBody: false, child: LoadingView()),
        error: (e, _) => SliverFillRemaining(hasScrollBody: false, child: ErrorView(error: e, onRetry: () => ref.invalidate(_sessionsProvider))),
        data: (items) {
          final current = items.where((s) => s.current).toList();
          final others = items.where((s) => !s.current).toList();
          Widget tile(SessionInfo s) {
            final ua = s.userAgent ?? '';
            final mobile = ua.contains('iPhone') || ua.contains('iOS') || ua.contains('Android');
            return TgTile(
              icon: mobile ? FLucideIcons.smartphone : FLucideIcons.monitor,
              iconColor: s.current ? p.primary : const Color(0xFF8E8E93),
              title: ua.isEmpty ? 'دستگاه' : ua,
              subtitle: '${s.current ? 'آنلاین' : Fa.relative(s.lastUsedAt)}${s.ip != null ? ' · ${Fa.digits(s.ip)}' : ''}',
              trailing: s.current
                  ? null
                  : IconButton(
                      tooltip: 'بستن نشست',
                      icon: Icon(FLucideIcons.logOut, color: p.danger, size: 20),
                      onPressed: () async {
                        if (!await confirm(context, title: 'خروج دستگاه', message: 'این نشست بسته شود؟', destructive: true, confirmLabel: 'بستن نشست')) return;
                        try {
                          await ref.read(authRepositoryProvider).revokeSession(s.id);
                          ref.invalidate(_sessionsProvider);
                        } on AppFailure catch (f) {
                          if (context.mounted) showFailure(context, f);
                        }
                      },
                    ),
            );
          }

          return SliverList.list(
            children: [
              if (current.isNotEmpty) TgSection(title: 'همین دستگاه', children: [for (final s in current) tile(s)]),
              if (others.isNotEmpty)
                TgSection(title: 'نشست‌های فعال دیگر', footer: 'هر نشستی را که نمی‌شناسی ببند.', children: [for (final s in others) tile(s)]),
            ],
          );
        },
      ),
      ],
    );
  }
}
