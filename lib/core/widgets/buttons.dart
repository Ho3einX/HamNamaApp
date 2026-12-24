import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/tokens.dart';

/// Pill button on top of Forui [FButton]. Blocks duplicate taps while [loading].
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.expand = true,
    this.variant = FButtonVariant.primary,
    this.height = 52,
  });

  const AppButton.secondary({super.key, required this.label, required this.onPressed, this.icon, this.loading = false, this.expand = true, this.height = 52})
    : variant = FButtonVariant.secondary;

  /// Kept for call sites; rendered as a soft tonal button (the design has no outlines).
  const AppButton.outline({super.key, required this.label, required this.onPressed, this.icon, this.loading = false, this.expand = true, this.height = 52})
    : variant = FButtonVariant.secondary;

  const AppButton.ghost({super.key, required this.label, required this.onPressed, this.icon, this.loading = false, this.expand = false, this.height = 44})
    : variant = FButtonVariant.ghost;

  const AppButton.danger({super.key, required this.label, required this.onPressed, this.icon, this.loading = false, this.expand = true, this.height = 52})
    : variant = FButtonVariant.destructive;

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool expand;
  final FButtonVariant variant;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final p = context.palette;
    final spinnerColor = variant == FButtonVariant.primary || variant == FButtonVariant.destructive ? p.onPrimary : p.textPrimary;
    final button = FBasicTheme(
      data: AppTheme.forui(p),
      textDirection: Directionality.of(context),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: height),
        child: FButton(
          variant: variant,
          onPress: enabled
              ? () {
                  HapticFeedback.selectionClick();
                  onPressed!();
                }
              : null,
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          prefix: loading
              ? SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2.2, color: spinnerColor))
              : (icon == null ? null : Icon(icon, size: 19)),
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ),
    );
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: expand ? SizedBox(width: double.infinity, child: button) : button,
    );
  }
}

/// Round icon button (48dp touch target) used on posters, players and app bars.
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({super.key, required this.icon, required this.onPressed, required this.tooltip, this.size = 44, this.filled = true, this.color});
  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final double size;
  final bool filled;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Material(
          color: filled ? p.glass : Colors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox.square(
              dimension: size < 48 ? 48 : size,
              child: Center(child: Icon(icon, size: size * .48, color: color ?? p.textPrimary)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Telegram's round "next" button. Sits in [Scaffold.floatingActionButton]; mirrors with text direction.
class NextFab extends StatelessWidget {
  const NextFab({super.key, required this.onPressed, this.loading = false, this.tooltip = 'بعدی', this.icon, this.heroTag});
  final VoidCallback? onPressed;
  final bool loading;
  final String tooltip;
  final IconData? icon;
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final enabled = onPressed != null && !loading;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return AnimatedOpacity(
      duration: Motion.fast,
      opacity: onPressed == null && !loading ? .55 : 1,
      child: FloatingActionButton(
        heroTag: heroTag,
        tooltip: tooltip,
        onPressed: enabled
            ? () {
                HapticFeedback.selectionClick();
                onPressed!();
              }
            : (loading ? null : () {}),
        backgroundColor: p.primary,
        child: AnimatedSwitcher(
          duration: Motion.fast,
          child: loading
              ? SizedBox.square(key: const ValueKey('l'), dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: p.onPrimary))
              : Icon(icon ?? (rtl ? FLucideIcons.arrowLeft : FLucideIcons.arrowRight), key: const ValueKey('i'), size: 24),
        ),
      ),
    );
  }
}
