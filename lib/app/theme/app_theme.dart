import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import 'tokens.dart';
import 'typography.dart';

/// Builds the Forui theme (component foundation) and a matching Material theme (scaffolding, text fields, routes)
/// from the same palette, for dark (primary experience) and light.
abstract final class AppTheme {
  static const _none = OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(Radii.md)), borderSide: BorderSide.none);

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
    // No strokes anywhere: Forui components separate surfaces by fill only.
    border: Colors.transparent,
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
      focusedOutlineStyle: FFocusedOutlineStyle(color: p.primary.withValues(alpha: .6), borderRadius: radius.md),
      iconStyle: IconThemeData(color: p.textPrimary, size: 20),
      sizes: FSizes.inherit(touch: true),
      tappableStyle: FTappableStyle(),
      borderRadius: radius,
      shadow: const [BoxShadow(color: Color(0x1F000000), blurRadius: 24, offset: Offset(0, 10))],
    );
    return FThemeData(colors: colors, touch: true, typography: typography, style: style, debugLabel: 'Hamnama ${p.brightness.name}');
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
      // Minimal, borderless: dividers are invisible spacing, surfaces are told apart by tone only.
      dividerTheme: const DividerThemeData(color: Colors.transparent, thickness: 0, space: Space.sm),
      splashFactory: InkSparkle.splashFactory,
      textSelectionTheme: TextSelectionThemeData(cursorColor: p.primary, selectionColor: p.primary.withValues(alpha: .25), selectionHandleColor: p.primary),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: WidgetStateColor.resolveWith((s) {
          if (s.contains(WidgetState.error)) return p.danger.withValues(alpha: p.isDark ? .14 : .08);
          if (s.contains(WidgetState.focused)) return p.surfaceHighest;
          return p.surfaceHigh;
        }),
        hoverColor: Colors.transparent,
        hintStyle: text.bodyMedium?.copyWith(color: p.textMuted),
        labelStyle: text.bodyMedium,
        floatingLabelStyle: text.labelMedium?.copyWith(color: p.textSecondary),
        prefixIconColor: p.textMuted,
        suffixIconColor: p.textMuted,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: _none,
        enabledBorder: _none,
        focusedBorder: _none,
        errorBorder: _none,
        focusedErrorBorder: _none,
        disabledBorder: _none,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surfaceHigh,
        selectedColor: p.primary.withValues(alpha: p.isDark ? .22 : .14),
        disabledColor: p.surface,
        side: BorderSide.none,
        shape: const StadiumBorder(),
        showCheckmark: false,
        labelStyle: text.labelMedium?.copyWith(color: p.textPrimary),
        secondaryLabelStyle: text.labelMedium?.copyWith(color: p.primary),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        iconTheme: IconThemeData(color: p.textSecondary, size: 15),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          side: const WidgetStatePropertyAll(BorderSide.none),
          shape: const WidgetStatePropertyAll(StadiumBorder()),
          backgroundColor: WidgetStateColor.resolveWith((s) => s.contains(WidgetState.selected) ? p.primary.withValues(alpha: p.isDark ? .22 : .14) : p.surfaceHigh),
          foregroundColor: WidgetStateColor.resolveWith((s) => s.contains(WidgetState.selected) ? p.textPrimary : p.textSecondary),
          minimumSize: const WidgetStatePropertyAll(Size(0, 46)),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        dividerColor: Colors.transparent,
        dividerHeight: 0,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(color: p.surfaceHighest, borderRadius: Radii.pill),
        labelColor: p.textPrimary,
        unselectedLabelColor: p.textMuted,
        labelStyle: text.labelLarge,
        unselectedLabelStyle: text.labelLarge,
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        splashFactory: NoSplash.splashFactory,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: p.textSecondary,
        shape: const RoundedRectangleBorder(borderRadius: Radii.card),
        titleTextStyle: text.titleSmall,
        subtitleTextStyle: text.bodySmall?.copyWith(color: p.textMuted),
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        thumbColor: WidgetStateColor.resolveWith((s) => s.contains(WidgetState.selected) ? p.onPrimary : p.textMuted),
        trackColor: WidgetStateColor.resolveWith((s) => s.contains(WidgetState.selected) ? p.primary : p.surfaceHighest),
      ),
      popupMenuTheme: PopupMenuThemeData(color: p.surfaceHigh, elevation: 0, shape: const RoundedRectangleBorder(borderRadius: Radii.card), textStyle: text.bodyMedium),
      dialogTheme: DialogThemeData(backgroundColor: p.surface, elevation: 0, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(Radii.xl)))),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.primary, linearTrackColor: p.surfaceHighest, circularTrackColor: Colors.transparent),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: p.surface, modalBackgroundColor: p.surface, elevation: 0, modalElevation: 0, shape: const RoundedRectangleBorder(borderRadius: Radii.sheet)),
      snackBarTheme: SnackBarThemeData(backgroundColor: p.surfaceHighest, elevation: 0, shape: const RoundedRectangleBorder(borderRadius: Radii.card), contentTextStyle: text.bodyMedium?.copyWith(color: p.textPrimary), behavior: SnackBarBehavior.floating),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder(), TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder()},
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        foregroundColor: p.textPrimary,
        titleTextStyle: text.titleMedium,
        scrolledUnderElevation: 0,
        systemOverlayStyle: p.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      ),
    );
  }
}
