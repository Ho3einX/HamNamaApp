import 'dart:ui';

import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';

/// Frosted glass panel (used sparingly: player overlays, floating bars).
class Glass extends StatelessWidget {
  const Glass({super.key, required this.child, this.radius = Radii.card, this.padding = EdgeInsets.zero, this.blur = 18});
  final Widget child;
  final BorderRadius radius;
  final EdgeInsetsGeometry padding;
  final double blur;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: DecoratedBox(
          decoration: BoxDecoration(color: p.glass, borderRadius: radius, border: Border.all(color: p.divider)),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class SurfaceCard extends StatelessWidget {
  const SurfaceCard({super.key, required this.child, this.padding = const EdgeInsets.all(Space.md), this.onTap, this.color});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: color ?? p.surface,
      borderRadius: Radii.card,
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.actionLabel, this.onAction, this.padding = const EdgeInsets.fromLTRB(Space.md, Space.lg, Space.md, Space.sm)});
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Container(width: 4, height: 18, decoration: BoxDecoration(gradient: p.brandGradient, borderRadius: Radii.pill)),
          const SizedBox(width: Space.xs),
          Expanded(child: Text(title, style: context.text.titleLarge, maxLines: 1, overflow: TextOverflow.ellipsis)),
          if (actionLabel != null)
            TextButton.icon(
              onPressed: onAction,
              iconAlignment: IconAlignment.end,
              icon: Icon(FLucideIcons.chevronLeft, size: 16, color: p.gold),
              label: Text(actionLabel!, style: context.text.labelMedium?.copyWith(color: p.gold)),
            ),
        ],
      ),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill({super.key, required this.label, this.icon, this.color, this.background});
  final String label;
  final IconData? icon;
  final Color? color;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c = color ?? p.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: background ?? p.surfaceHigh, borderRadius: Radii.pill),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 13, color: c), const SizedBox(width: 4)],
          Flexible(child: Text(label, style: context.text.labelSmall?.copyWith(color: c), maxLines: 1, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}
