import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoThemeData, CupertinoTextThemeData, CupertinoPageTransitionsBuilder;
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
      focusedOutlineStyle: FFocusedOutlineStyle(color: p.link, borderRadius: radius.md),
      iconStyle: IconThemeData(color: p.textPrimary, size: 20),
      sizes: FSizes.inherit(touch: true),
      tappableStyle: FTappableStyle(),
      borderRadius: radius,
      shadow: const [BoxShadow(color: Color(0x1F000000), blurRadius: 12, offset: Offset(0, 4))],
    );
    return FThemeData(colors: colors, touch: true, typography: typography, style: style, debugLabel: 'Hamnama ${p.brightness.name}');
  }

  static ThemeData material(AppPalette p) {
    final base = forui(p).toApproximateMaterialTheme();
    final text = AppType.textTheme(p.textPrimary, p.textSecondary);
    return base.copyWith(
      // iOS behaviour everywhere: bouncing scroll, swipe-back page transitions, Cupertino adaptive controls,
      // iOS text selection and back chevrons.
      platform: TargetPlatform.iOS,
      cupertinoOverrideTheme: CupertinoThemeData(
        brightness: p.brightness,
        primaryColor: p.primary,
        scaffoldBackgroundColor: p.background,
        barBackgroundColor: p.glass,
        textTheme: CupertinoTextThemeData(
          primaryColor: p.primary,
          textStyle: TextStyle(fontFamily: AppType.family, fontSize: 16, color: p.textPrimary),
          navTitleTextStyle: TextStyle(fontFamily: AppType.family, fontSize: 17, fontWeight: FontWeight.w700, color: p.textPrimary),
          navLargeTitleTextStyle: TextStyle(fontFamily: AppType.family, fontSize: 32, fontWeight: FontWeight.w800, height: 1.25, color: p.textPrimary),
          actionTextStyle: TextStyle(fontFamily: AppType.family, fontSize: 16, color: p.link),
        ),
      ),
      highlightColor: p.textPrimary.withValues(alpha: .06),
      splashColor: Colors.transparent,
      brightness: p.brightness,
      scaffoldBackgroundColor: p.background,
      canvasColor: p.background,
      extensions: [p],
      colorScheme: base.colorScheme.copyWith(
        brightness: p.brightness,
        primary: p.primary,
        onPrimary: p.onPrimary,
        secondary: p.link,
        surface: p.surface,
        onSurface: p.textPrimary,
        error: p.danger,
      ),
      textTheme: text,
      iconTheme: IconThemeData(color: p.textPrimary, size: 22),
      dividerTheme: DividerThemeData(color: p.divider, thickness: 1, space: 1),
      splashFactory: NoSplash.splashFactory,
      actionIconTheme: ActionIconThemeData(
        // iOS back chevron (points right in RTL).
        backButtonIconBuilder: (context) => Icon(
          Directionality.of(context) == TextDirection.rtl ? FLucideIcons.chevronRight : FLucideIcons.chevronLeft,
          size: 28,
          color: p.link,
          textDirection: TextDirection.ltr, // the glyph already encodes the direction; do not mirror it
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(cursorColor: p.link, selectionColor: p.link.withValues(alpha: .3), selectionHandleColor: p.link),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        // Telegram-style soft field: no outline, the fill brightens on focus.
        fillColor: WidgetStateColor.resolveWith((s) => s.contains(WidgetState.focused) ? p.surfaceHighest : p.surfaceHigh),
        hintStyle: text.bodyMedium?.copyWith(color: p.textMuted),
        labelStyle: text.bodyMedium?.copyWith(color: p.textMuted),
        floatingLabelStyle: text.bodyMedium?.copyWith(color: p.link),
        prefixIconColor: WidgetStateColor.resolveWith((s) => s.contains(WidgetState.focused) ? p.link : p.textMuted),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(Radii.md)), borderSide: BorderSide.none),
        enabledBorder: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(Radii.md)), borderSide: BorderSide.none),
        focusedBorder: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(Radii.md)), borderSide: BorderSide.none),
        errorBorder: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(Radii.md)), borderSide: BorderSide.none),
        focusedErrorBorder: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(Radii.md)), borderSide: BorderSide.none),
        disabledBorder: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(Radii.md)), borderSide: BorderSide.none),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.primary,
        foregroundColor: p.onPrimary,
        // Flat FAB: no shadow ring, per the borderless design.
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: const CircleBorder(),
        extendedTextStyle: text.labelLarge?.copyWith(color: p.onPrimary),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: p.textMuted,
        textColor: p.textPrimary,
        tileColor: Colors.transparent,
        contentPadding: const EdgeInsetsDirectional.only(start: 18, end: 16),
        minVerticalPadding: 10,
        horizontalTitleGap: 18,
        titleTextStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w500),
        subtitleTextStyle: text.bodySmall?.copyWith(color: p.textMuted),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : (p.isDark ? const Color(0xFFB9C3CC) : Colors.white)),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.primary : p.surfaceHighest),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surfaceHigh,
        selectedColor: p.primary.withValues(alpha: p.isDark ? .28 : .14),
        side: BorderSide.none,
        shape: const StadiumBorder(),
        labelStyle: text.labelMedium?.copyWith(color: p.textPrimary),
        secondaryLabelStyle: text.labelMedium?.copyWith(color: p.link),
        checkmarkColor: p.link,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.link, linearTrackColor: p.surfaceHighest),
      tabBarTheme: TabBarThemeData(
        labelColor: p.link,
        unselectedLabelColor: p.textMuted,
        indicatorColor: p.link,
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.label,
        labelStyle: text.titleSmall,
        unselectedLabelStyle: text.titleSmall,
      ),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: p.isDark ? p.surface : p.background, modalBackgroundColor: p.isDark ? p.surface : p.background, shape: const RoundedRectangleBorder(borderRadius: Radii.sheet)),
      snackBarTheme: SnackBarThemeData(backgroundColor: p.isDark ? p.surfaceHighest : const Color(0xE6222B34), shape: const RoundedRectangleBorder(borderRadius: Radii.card), contentTextStyle: text.bodyMedium?.copyWith(color: Colors.white), behavior: SnackBarBehavior.floating),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {TargetPlatform.android: CupertinoPageTransitionsBuilder(), TargetPlatform.iOS: CupertinoPageTransitionsBuilder()},
      ),
      appBarTheme: AppBarTheme(
        // Telegram header: a solid surface bar with no shadow or divider.
        backgroundColor: p.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        foregroundColor: p.textPrimary,
        titleTextStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w700, fontSize: 17),
        iconTheme: IconThemeData(color: p.link, size: 24),
        actionsIconTheme: IconThemeData(color: p.link, size: 22),
        systemOverlayStyle: p.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      ),
    );
  }
}
