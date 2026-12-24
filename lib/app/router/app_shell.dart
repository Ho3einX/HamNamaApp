import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/connection_banner.dart';
import '../../features/rooms/presentation/room_controller.dart';
import '../theme/tokens.dart';

/// Four-tab shell. RTL: «خانه» is the right-most tab. Each tab keeps its own stack.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  static const _items = [
    (FLucideIcons.house, 'خانه'),
    (FLucideIcons.search, 'جستجو'),
    (FLucideIcons.users, 'اتاق من'),
    (FLucideIcons.circleUser, 'پروفایل'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final pendingRequests = ref.watch(roomControllerProvider.select((s) => s.requests.length));
    final inRoom = ref.watch(roomControllerProvider.select((s) => s.room != null));
    // iOS tab bar: translucent frosted glass over the content (extendBody), no hairline, no shadow.
    return Scaffold(
      extendBody: true,
      body: Column(children: [const ConnectionBanner(), Expanded(child: shell)]),
      bottomNavigationBar: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: ColoredBox(
            color: p.glass,
            child: FBottomNavigationBar(
          safeAreaBottom: true,
          index: shell.currentIndex,
          onChange: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
          children: [
            for (final (i, (icon, label)) in _items.indexed)
              FBottomNavigationBarItem(
                icon: Badge(
                  isLabelVisible: i == 2 && (pendingRequests > 0 || inRoom),
                  backgroundColor: pendingRequests > 0 ? p.primary : p.success,
                  smallSize: 8,
                  child: Icon(icon),
                ),
                label: Text(label),
              ),
          ],
            ),
          ),
        ),
      ),
    );
  }
}
