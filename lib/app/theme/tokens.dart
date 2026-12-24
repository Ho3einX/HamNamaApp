import 'package:material_ui/material_ui.dart';

/// Design tokens of هم‌نما. Every color used by widgets comes from here (never hard-coded in screens).
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceHigh,
    required this.surfaceHighest,
    required this.primary,
    required this.primaryStrong,
    required this.onPrimary,
    required this.gold,
    required this.ember,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.divider,
    required this.success,
    required this.warning,
    required this.danger,
    required this.glass,
    required this.scrim,
    required this.shimmerBase,
    required this.shimmerHighlight,
  });

  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color surfaceHigh;
  final Color surfaceHighest;
  final Color primary;
  final Color primaryStrong;
  final Color onPrimary;
  final Color gold;
  final Color ember;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color divider;
  final Color success;
  final Color warning;
  final Color danger;
  final Color glass;
  final Color scrim;
  final Color shimmerBase;
  final Color shimmerHighlight;

  bool get isDark => brightness == Brightness.dark;

  /// Signature gradient: deep red to warm gold.
  LinearGradient get brandGradient => LinearGradient(
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
    colors: [primaryStrong, primary, ember, gold],
    stops: const [0, .35, .7, 1],
  );

  /// Poster overlay that keeps text readable on any artwork.
  LinearGradient get posterScrim => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Colors.transparent, background.withValues(alpha: .35), background.withValues(alpha: .92), background],
    stops: const [0, .45, .82, 1],
  );

  /// Soft bottom fade used on movie banners: artwork stays clean on top, the title sits on the darker bottom.
  /// Identical in both themes because the title over artwork is always white.
  LinearGradient get bannerScrim => const LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x00000000), Color(0x14000000), Color(0x8C000000), Color(0xC7000000)],
    stops: [0, .4, .78, 1],
  );

  /// Fades a full-bleed header image into the page background (title then sits on the page, readable in both themes).
  LinearGradient get headerFade => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [background.withValues(alpha: .0), background.withValues(alpha: .0), background.withValues(alpha: .78), background, background],
    stops: const [0, .4, .78, .93, 1],
  );

  /// Soft fill for chips, info pills and secondary controls (no outlines anywhere in the app).
  Color get softFill => surfaceHigh;

  /// Dark cinematic scrim for text over artwork, identical in both themes (white text stays legible on light).
  LinearGradient get cinemaScrim => const LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x00000000), Color(0x59000000), Color(0xD1000000)],
    stops: [0, .42, 1],
  );

  static const dark = AppPalette(
    brightness: Brightness.dark,
    background: Color(0xFF0B0B0D),
    surface: Color(0xFF141416),
    surfaceHigh: Color(0xFF1B1B1E),
    surfaceHighest: Color(0xFF25252A),
    primary: Color(0xFFC23E26),
    primaryStrong: Color(0xFF8E2515),
    onPrimary: Color(0xFFFFF7F2),
    gold: Color(0xFFD9A55A),
    ember: Color(0xFFE0703A),
    textPrimary: Color(0xFFF4F1EC),
    textSecondary: Color(0xFFBCB9B4),
    textMuted: Color(0xFF8F898F),
    divider: Color(0x1FFFFFFF),
    success: Color(0xFF4FBF8B),
    warning: Color(0xFFE8B04B),
    danger: Color(0xFFEF5A4C),
    glass: Color(0x991C191D),
    scrim: Color(0xCC050405),
    shimmerBase: Color(0xFF1C1A1D),
    shimmerHighlight: Color(0xFF2B282C),
  );

  /// Light theme designed on its own: warm paper whites, deeper accents for contrast (not an inversion of dark).
  static const light = AppPalette(
    brightness: Brightness.light,
    background: Color(0xFFF6F4F1),
    surface: Color(0xFFFFFFFF),
    surfaceHigh: Color(0xFFEEEBE7),
    surfaceHighest: Color(0xFFE4E0DB),
    primary: Color(0xFFA9311C),
    primaryStrong: Color(0xFF7E2010),
    onPrimary: Color(0xFFFFFFFF),
    gold: Color(0xFFA8722A),
    ember: Color(0xFFC85A26),
    textPrimary: Color(0xFF1C1719),
    textSecondary: Color(0xFF524B50),
    textMuted: Color(0xFF7D767B),
    divider: Color(0x1A1C1719),
    success: Color(0xFF23845A),
    warning: Color(0xFFA66F08),
    danger: Color(0xFFC6352A),
    glass: Color(0xB3FFFFFF),
    scrim: Color(0x99000000),
    shimmerBase: Color(0xFFECE7E1),
    shimmerHighlight: Color(0xFFF8F5F1),
  );

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      brightness: t < .5 ? brightness : other.brightness,
      background: l(background, other.background),
      surface: l(surface, other.surface),
      surfaceHigh: l(surfaceHigh, other.surfaceHigh),
      surfaceHighest: l(surfaceHighest, other.surfaceHighest),
      primary: l(primary, other.primary),
      primaryStrong: l(primaryStrong, other.primaryStrong),
      onPrimary: l(onPrimary, other.onPrimary),
      gold: l(gold, other.gold),
      ember: l(ember, other.ember),
      textPrimary: l(textPrimary, other.textPrimary),
      textSecondary: l(textSecondary, other.textSecondary),
      textMuted: l(textMuted, other.textMuted),
      divider: l(divider, other.divider),
      success: l(success, other.success),
      warning: l(warning, other.warning),
      danger: l(danger, other.danger),
      glass: l(glass, other.glass),
      scrim: l(scrim, other.scrim),
      shimmerBase: l(shimmerBase, other.shimmerBase),
      shimmerHighlight: l(shimmerHighlight, other.shimmerHighlight),
    );
  }
}

abstract final class Space {
  static const xxs = 4.0;
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 20.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const xxxl = 48.0;
}

abstract final class Radii {
  static const sm = 10.0;
  static const md = 14.0;
  static const lg = 20.0;
  static const xl = 28.0;
  static const card = BorderRadius.all(Radius.circular(lg));
  static const banner = BorderRadius.all(Radius.circular(lg));

  /// Banner nested inside a filled card (card radius minus its padding, so the corners stay concentric).
  static const bannerInner = BorderRadius.all(Radius.circular(lg - 8));
  static const poster = BorderRadius.all(Radius.circular(14));
  static const sheet = BorderRadius.vertical(top: Radius.circular(xl));
  static const pill = BorderRadius.all(Radius.circular(999));
}

abstract final class Motion {
  static const fast = Duration(milliseconds: 160);
  static const normal = Duration(milliseconds: 260);
  static const slow = Duration(milliseconds: 420);
  static const curve = Curves.easeOutCubic;
  static const emphasized = Cubic(.2, 0, 0, 1);
}

extension PaletteX on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>() ?? AppPalette.dark;
  TextTheme get text => Theme.of(this).textTheme;
}
