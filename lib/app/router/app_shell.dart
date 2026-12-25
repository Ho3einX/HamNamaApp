import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/connection_banner.dart';
import '../../features/rooms/presentation/room_controller.dart';
import '../theme/tokens.dart';
import '../../core/layout/responsive.dart';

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
    Widget icon(int i, IconData data) => Badge(
      isLabelVisible: i == 2 && (pendingRequests > 0 || inRoom),
      backgroundColor: pendingRequests > 0 ? p.primary : p.success,
      smallSize: 8,
      child: Icon(data),
    );
    void go(int i) => shell.goBranch(i, initialLocation: i == shell.currentIndex);
    final body = Column(children: [const ConnectionBanner(), Expanded(child: shell)]);

    // Medium/expanded windows (tablets, foldables, desktop): a side navigation rail instead of the tab bar.
    if (!context.isCompact) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: shell.currentIndex,
              onDestinationSelected: go,
              labelType: NavigationRailLabelType.all,
              backgroundColor: p.surface,
              indicatorColor: p.primary.withValues(alpha: .14),
              selectedIconTheme: IconThemeData(color: p.primary),
              unselectedIconTheme: IconThemeData(color: p.textMuted),
              selectedLabelTextStyle: context.text.labelMedium?.copyWith(color: p.primary, fontWeight: FontWeight.w700),
              unselectedLabelTextStyle: context.text.labelMedium?.copyWith(color: p.textMuted),
              groupAlignment: -.85,
              destinations: [
                for (final (i, (data, label)) in _items.indexed) NavigationRailDestination(icon: icon(i, data), label: Text(label)),
              ],
            ),
            Expanded(child: body),
          ],
        ),
      );
    }

    // Phones: iOS tab bar — translucent frosted glass over the content (extendBody), no hairline, no shadow.
    return Scaffold(
      extendBody: true,
      body: body,
      bottomNavigationBar: RepaintBoundary(
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: ColoredBox(
              color: p.glass,
              child: FBottomNavigationBar(
                safeAreaBottom: true,
                index: shell.currentIndex,
                onChange: go,
                children: [
                  for (final (i, (data, label)) in _items.indexed) FBottomNavigationBarItem(icon: icon(i, data), label: Text(label)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
