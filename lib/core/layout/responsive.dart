import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Material 3 window size classes (the breakpoints the whole app adapts to).
enum WindowClass { compact, medium, expanded }

abstract final class Breakpoints {
  static const medium = 600.0;
  static const expanded = 840.0;

  /// Comfortable reading width for lists, forms and settings on tablets/desktop.
  static const readable = 680.0;

  static WindowClass of(double width) => width >= expanded ? WindowClass.expanded : (width >= medium ? WindowClass.medium : WindowClass.compact);
}

extension ResponsiveX on BuildContext {
  double get screenWidth => MediaQuery.sizeOf(this).width;
  WindowClass get windowClass => Breakpoints.of(screenWidth);
  bool get isCompact => windowClass == WindowClass.compact;
  bool get isExpanded => windowClass == WindowClass.expanded;

  /// Horizontal inset that centers content of at most [max] width.
  double centeredInset([double max = Breakpoints.readable]) => math.max(0, (screenWidth - max) / 2);

  /// True when the user asked the OS to reduce motion; animations should then jump to their end state.
  bool get reduceMotion => MediaQuery.maybeDisableAnimationsOf(this) ?? false;
}

/// Constrains a box child to a readable width and centers it (tablets, foldables, desktop).
class ReadableWidth extends StatelessWidget {
  const ReadableWidth({super.key, required this.child, this.maxWidth = Breakpoints.readable});
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth), child: child),
  );
}

/// Sliver version of [ReadableWidth]: pads the sliver so its content never exceeds [maxWidth].
class SliverReadableWidth extends StatelessWidget {
  const SliverReadableWidth({super.key, required this.sliver, this.maxWidth = Breakpoints.readable});
  final Widget sliver;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, c) {
      final inset = math.max(0.0, (c.crossAxisExtent - maxWidth) / 2);
      return SliverPadding(padding: EdgeInsets.symmetric(horizontal: inset), sliver: sliver);
    },
  );
}

/// Picks a value per window class.
T responsive<T>(BuildContext context, {required T compact, T? medium, T? expanded}) => switch (context.windowClass) {
  WindowClass.compact => compact,
  WindowClass.medium => medium ?? compact,
  WindowClass.expanded => expanded ?? medium ?? compact,
};
