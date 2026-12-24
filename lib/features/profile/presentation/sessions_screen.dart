import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/services/providers.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/surfaces.dart';

final _sessionsProvider = FutureProvider.autoDispose((ref) => ref.watch(authRepositoryProvider).sessions());

class SessionsScreen extends ConsumerWidget {
  const SessionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final list = ref.watch(_sessionsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('دستگاه‌ها و نشست‌ها')),
      body: list.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(_sessionsProvider)),
        data: (items) => ListView.separated(
          padding: const EdgeInsets.all(Space.md),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: Space.xs),
          itemBuilder: (_, i) {
            final s = items[i];
            final ua = s.userAgent ?? '';
            final icon = ua.contains('iPhone') || ua.contains('iOS') ? FLucideIcons.smartphone : (ua.contains('Android') ? FLucideIcons.smartphone : FLucideIcons.monitor);
            return SurfaceCard(
              child: Row(
                children: [
                  Icon(icon, color: s.current ? p.primary : p.textSecondary),
                  const SizedBox(width: Space.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(child: Text(ua.isEmpty ? 'دستگاه' : ua, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.titleSmall)),
                            if (s.current) ...[const SizedBox(width: 6), Pill(label: 'همین دستگاه', color: p.success)],
                          ],
                        ),
                        Text('آخرین فعالیت: ${Fa.relative(s.lastUsedAt)}${s.ip != null ? ' · ${Fa.digits(s.ip)}' : ''}', style: context.text.labelSmall),
                      ],
                    ),
                  ),
                  if (!s.current)
                    TextButton(
                      onPressed: () async {
                        if (!await confirm(context, title: 'خروج دستگاه', message: 'این نشست بسته شود؟', destructive: true, confirmLabel: 'بستن نشست')) return;
                        try {
                          await ref.read(authRepositoryProvider).revokeSession(s.id);
                          ref.invalidate(_sessionsProvider);
                        } on AppFailure catch (f) {
                          if (context.mounted) showFailure(context, f);
                        }
                      },
                      child: Text('خروج', style: TextStyle(color: p.danger)),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
