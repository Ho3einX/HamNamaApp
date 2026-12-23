import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import 'tokens.dart';
import 'typography.dart';

/// Builds the Forui theme (component foundation) and a matching Material theme (scaffolding, text fields, routes)
/// from the same palette, for dark (primary experience) and light.
abstract final class AppTheme {
  static FColors _colors(AppPalette p) => FColors(
    brightness: p.brightness,
    systemOverlayStyle: p.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
    barrier: p.scrim,
    background: p.background,
    foreground: p.textPrimary,
    primary: p.primary,
    primaryForeground: p.onPrimary,
    secondary: p.surfaceHighest,
    secondaryForeground: p.textPrimary,
    muted: p.surfaceHigh,
    mutedForeground: p.textMuted,
    destructive: p.danger,
    destructiveForeground: Colors.white,
    error: p.danger,
    errorForeground: Colors.white,
    card: p.surface,
    border: p.divider,
  );

  static FThemeData forui(AppPalette p, {bool pill = false}) {
    final colors = _colors(p);
    final typeface = FTypeface.inherit(colors: colors, touch: true, fontFamily: AppType.family);
    final typography = FTypography(display: typeface, body: typeface);
    final radius = pill
        ? const FBorderRadius(xs: Radii.pill, sm: Radii.pill, md: Radii.pill, lg: Radii.pill, xl: Radii.pill)
        : const FBorderRadius(
            sm: BorderRadius.all(Radius.circular(Radii.sm)),
            md: BorderRadius.all(Radius.circular(Radii.md)),
            lg: BorderRadius.all(Radius.circular(Radii.lg)),
            xl: BorderRadius.all(Radius.circular(Radii.xl)),
          );
    final style = FStyle(
      formFieldStyle: FFormFieldStyle.inherit(colors: colors, typography: typography, touch: true),
      focusedOutlineStyle: FFocusedOutlineStyle(color: p.gold, borderRadius: radius.md),
      iconStyle: IconThemeData(color: p.textPrimary, size: 20),
      sizes: FSizes.inherit(touch: true),
      tappableStyle: FTappableStyle(),
      borderRadius: radius,
      shadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 18, offset: Offset(0, 8))],
    );
    return FThemeData(colors: colors, touch: true, typography: typography, style: style, debugLabel: 'Hampardeh ${p.brightness.name}');
  }

  static ThemeData material(AppPalette p) {
    final base = forui(p).toApproximateMaterialTheme();
    final text = AppType.textTheme(p.textPrimary, p.textSecondary);
    return base.copyWith(
      brightness: p.brightness,
      scaffoldBackgroundColor: p.background,
      canvasColor: p.background,
      extensions: [p],
      colorScheme: base.colorScheme.copyWith(
        brightness: p.brightness,
        primary: p.primary,
        onPrimary: p.onPrimary,
        secondary: p.gold,
        surface: p.surface,
        onSurface: p.textPrimary,
        error: p.danger,
      ),
      textTheme: text,
      iconTheme: IconThemeData(color: p.textPrimary, size: 22),
      dividerTheme: DividerThemeData(color: p.divider, thickness: 1, space: 1),
      splashFactory: InkSparkle.splashFactory,
      textSelectionTheme: TextSelectionThemeData(cursorColor: p.gold, selectionColor: p.gold.withValues(alpha: .3), selectionHandleColor: p.gold),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: p.surfaceHigh,
        hintStyle: text.bodyMedium?.copyWith(color: p.textMuted),
        labelStyle: text.bodyMedium,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(Radii.md)), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: const BorderRadius.all(Radius.circular(Radii.md)), borderSide: BorderSide(color: p.divider)),
        focusedBorder: OutlineInputBorder(borderRadius: const BorderRadius.all(Radius.circular(Radii.md)), borderSide: BorderSide(color: p.gold, width: 1.4)),
        errorBorder: OutlineInputBorder(borderRadius: const BorderRadius.all(Radius.circular(Radii.md)), borderSide: BorderSide(color: p.danger)),
        focusedErrorBorder: OutlineInputBorder(borderRadius: const BorderRadius.all(Radius.circular(Radii.md)), borderSide: BorderSide(color: p.danger, width: 1.4)),
      ),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: p.surface, modalBackgroundColor: p.surface, shape: const RoundedRectangleBorder(borderRadius: Radii.sheet)),
      snackBarTheme: SnackBarThemeData(backgroundColor: p.surfaceHighest, contentTextStyle: text.bodyMedium?.copyWith(color: p.textPrimary), behavior: SnackBarBehavior.floating),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder(), TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder()},
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        foregroundColor: p.textPrimary,
        titleTextStyle: text.titleLarge,
        systemOverlayStyle: p.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      ),
    );
  }
}
