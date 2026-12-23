import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';

CustomTransitionPage<void> fadePage(GoRouterState s, Widget child) => CustomTransitionPage(
  key: s.pageKey,
  child: child,
  transitionDuration: Motion.normal,
  transitionsBuilder: (_, a, _, c) => FadeTransition(opacity: CurvedAnimation(parent: a, curve: Motion.curve), child: c),
);

/// RTL-aware slide: new pages come in from the left (the reading direction's "forward").
CustomTransitionPage<void> slidePage(GoRouterState s, Widget child) => CustomTransitionPage(
  key: s.pageKey,
  child: child,
  transitionDuration: Motion.normal,
  reverseTransitionDuration: Motion.fast,
  transitionsBuilder: (context, a, secondary, c) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final curved = CurvedAnimation(parent: a, curve: Motion.emphasized, reverseCurve: Curves.easeInCubic);
    return SlideTransition(
      position: Tween(begin: Offset(rtl ? -.25 : .25, 0), end: Offset.zero).animate(curved),
      child: FadeTransition(opacity: curved, child: c),
    );
  },
);
