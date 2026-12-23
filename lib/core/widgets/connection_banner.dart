import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../services/providers.dart';

/// Thin animated banner shown while the device has no network.
class ConnectionBanner extends ConsumerWidget {
  const ConnectionBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = ref.watch(onlineProvider).value ?? true;
    final p = context.palette;
    return AnimatedSize(
      duration: Motion.normal,
      curve: Motion.curve,
      child: online
          ? const SizedBox(width: double.infinity)
          : Material(
              color: p.warning.withValues(alpha: .16),
              child: SafeArea(
                bottom: false,
                child: Semantics(
                  liveRegion: true,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.xs),
                    child: Row(
                      children: [
                        Icon(FLucideIcons.wifiOff, size: 16, color: p.warning),
                        const SizedBox(width: Space.xs),
                        Expanded(child: Text('اتصال اینترنت قطع است؛ پس از اتصال، همه‌چیز همگام می‌شود.', style: context.text.labelMedium?.copyWith(color: p.warning))),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
