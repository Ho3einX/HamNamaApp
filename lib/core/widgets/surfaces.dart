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
          decoration: BoxDecoration(color: p.glass, borderRadius: radius),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Borderless tonal surface: the only way cards are separated from the page is fill + spacing.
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

/// Quiet section title: no accent bar, a muted "see all" link at the end.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.actionLabel, this.onAction, this.padding = const EdgeInsets.fromLTRB(Space.md, Space.xl, Space.md, Space.sm)});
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
          Expanded(child: Text(title, style: context.text.titleMedium?.copyWith(fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis)),
          if (actionLabel != null)
            InkWell(
              onTap: onAction,
              borderRadius: Radii.pill,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.xs, vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(actionLabel!, style: context.text.labelMedium?.copyWith(color: p.textMuted)),
                    const SizedBox(width: 2),
                    Icon(FLucideIcons.chevronLeft, size: 15, color: p.textMuted),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Compact soft-filled info pill (year, genre, IMDb…). [large] is the roomier variant used under banners.
class Pill extends StatelessWidget {
  const Pill({super.key, required this.label, this.icon, this.color, this.background, this.large = false});
  final String label;
  final IconData? icon;
  final Color? color;
  final Color? background;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c = color ?? p.textSecondary;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: large ? 12 : 10, vertical: large ? 6 : 4),
      decoration: BoxDecoration(color: background ?? p.surfaceHigh, borderRadius: Radii.pill),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: large ? 14 : 13, color: c), const SizedBox(width: 4)],
          Flexible(child: Text(label, style: (large ? context.text.labelMedium : context.text.labelSmall)?.copyWith(color: c), maxLines: 1, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}
