import 'dart:ui';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoSwitch, CupertinoSliverNavigationBar, CupertinoSliverRefreshControl;
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../layout/responsive.dart';
import 'motion.dart';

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

/// Row header in the Telegram manner: a bold title and an accent "show all" text action. No bars, no chevrons.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.actionLabel, this.onAction, this.padding = const EdgeInsets.fromLTRB(Space.md, Space.lg, Space.xs, Space.xs)});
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
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(foregroundColor: p.link, padding: const EdgeInsets.symmetric(horizontal: Space.sm), minimumSize: const Size(48, 40)),
              child: Text(actionLabel!, style: context.text.labelMedium?.copyWith(color: p.link, fontWeight: FontWeight.w600)),
            ),
        ],
      ),
    );
  }
}

/// iOS inset-grouped section (Telegram for iOS): rounded block inset from the edges, muted caption above,
/// muted footnote below, hairlines between rows that start after the icon.
class TgSection extends StatelessWidget {
  const TgSection({super.key, this.title, this.footer, required this.children, this.dividerIndent = 60, this.margin = const EdgeInsets.fromLTRB(16, 0, 16, 22), this.entranceIndex = 0});

  /// Stagger position for the entrance animation (sections assemble top to bottom).
  final int entranceIndex;
  final String? title;
  final String? footer;
  final List<Widget> children;

  /// Start inset of the hairline between rows (aligns with the text after a leading icon).
  final double dividerIndent;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) rows.add(Padding(padding: EdgeInsetsDirectional.only(start: dividerIndent), child: Divider(height: .5, thickness: .5, color: p.divider)));
      rows.add(children[i]);
    }
    return FadeSlideIn(
      index: entranceIndex,
      child: Padding(
      padding: margin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 7),
              child: Text(title!, style: context.text.labelMedium?.copyWith(color: p.textMuted, fontWeight: FontWeight.w500, fontSize: 13)),
            ),
          ClipRRect(
            borderRadius: Radii.group,
            child: Material(color: p.surface, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: rows)),
          ),
          if (footer != null)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 7, 16, 0),
              child: Text(footer!, style: context.text.bodySmall?.copyWith(color: p.textMuted, fontSize: 12.5)),
            ),
        ],
      ),
      ),
    );
  }
}

/// Telegram list row: optional tinted rounded-square icon, title, subtitle or trailing value.
class TgTile extends StatelessWidget {
  const TgTile({
    super.key,
    required this.title,
    this.icon,
    this.iconColor,
    this.leading,
    this.subtitle,
    this.value,
    this.trailing,
    this.onTap,
    this.danger = false,
    this.accent = false,
    this.chevron,
  });

  /// iOS disclosure chevron. Defaults to shown for tappable rows with no trailing widget.
  final bool? chevron;
  final String title;
  final IconData? icon;

  /// Fills a small rounded square behind [icon] (Telegram iOS style). Without it the icon is plain and muted.
  final Color? iconColor;
  final Widget? leading;
  final String? subtitle;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool danger;

  /// Title in the accent color (Telegram action rows such as "Add account").
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final titleColor = danger ? p.danger : (accent ? p.link : p.textPrimary);
    Widget? lead = leading;
    if (lead == null && icon != null) {
      lead = iconColor != null
          ? Container(
              width: 29,
              height: 29,
              decoration: BoxDecoration(color: iconColor, borderRadius: const BorderRadius.all(Radius.circular(7))),
              child: Icon(icon, size: 17, color: Colors.white),
            )
          : Icon(icon, size: 22, color: danger ? p.danger : (accent ? p.link : p.textMuted));
    }
    final showChevron = chevron ?? (onTap != null && trailing == null && !danger && !accent);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 46),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 7, 12, 7),
          child: Row(
            children: [
              if (lead != null) ...[SizedBox(width: 30, child: Center(child: lead)), const SizedBox(width: 16)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: context.text.titleMedium?.copyWith(fontWeight: FontWeight.w400, fontSize: 16, color: titleColor), maxLines: 1, overflow: TextOverflow.ellipsis),
                    if (subtitle != null) Text(subtitle!, style: context.text.bodySmall?.copyWith(color: p.textMuted), maxLines: 2, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              if (value != null) ...[const SizedBox(width: Space.xs), Text(value!, style: context.text.bodyMedium?.copyWith(color: p.textMuted))],
              if (trailing != null) ...[const SizedBox(width: Space.xs), trailing!],
              if (showChevron) ...[
                const SizedBox(width: 6),
                Icon(rtl ? FLucideIcons.chevronLeft : FLucideIcons.chevronRight, size: 18, color: p.textMuted.withValues(alpha: .7)),
              ],
            ],
          ),
        ),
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

/// iOS switch tuned to the palette (system green, as in Telegram for iOS).
class IosSwitch extends StatelessWidget {
  const IosSwitch({super.key, required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => CupertinoSwitch(value: value, onChanged: onChanged, activeTrackColor: context.palette.success);
}

/// iOS page with a large collapsing title, translucent blurred nav bar (no hairline) and grouped content.
class LargeTitleScaffold extends StatelessWidget {
  const LargeTitleScaffold({super.key, required this.title, required this.slivers, this.trailing, this.onRefresh, this.floatingActionButton});
  final String title;
  final List<Widget> slivers;
  final Widget? trailing;
  final Future<void> Function()? onRefresh;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      backgroundColor: p.background,
      floatingActionButton: floatingActionButton,
      body: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        slivers: [
          CupertinoSliverNavigationBar(
            largeTitle: Text(title),
            // Own back chevron (Lucide) so the bar never depends on the Cupertino icon font.
            automaticallyImplyLeading: false,
            leading: Navigator.of(context).canPop()
                ? IconButton(
                    tooltip: 'بازگشت',
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      Directionality.of(context) == TextDirection.rtl ? FLucideIcons.chevronRight : FLucideIcons.chevronLeft,
                      size: 28,
                      color: p.link,
                      textDirection: TextDirection.ltr, // the glyph already encodes the direction; do not mirror it
                    ),
                    onPressed: () => Navigator.of(context).maybePop(),
                  )
                : null,
            trailing: trailing,
            backgroundColor: p.glass,
            border: null,
            heroTag: 'nav-$title',
            transitionBetweenRoutes: false,
          ),
          if (onRefresh != null) CupertinoSliverRefreshControl(onRefresh: onRefresh),
          const SliverToBoxAdapter(child: SizedBox(height: Space.xs)),
          for (final s in slivers) SliverReadableWidth(sliver: s),
          SliverToBoxAdapter(child: SizedBox(height: MediaQuery.paddingOf(context).bottom + Space.xxl)),
        ],
      ),
    );
  }
}
