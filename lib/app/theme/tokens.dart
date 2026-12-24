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
    required this.link,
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

  /// Telegram-style accent for links, focus, selection and active states.
  final Color link;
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

  /// Signature gradient: Telegram blues.
  LinearGradient get brandGradient => LinearGradient(
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
    colors: [primaryStrong, primary, ember],
    stops: const [0, .55, 1],
  );

  /// Poster overlay that keeps text readable on any artwork.
  LinearGradient get posterScrim => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Colors.transparent, background.withValues(alpha: .35), background.withValues(alpha: .92), background],
    stops: const [0, .45, .82, 1],
  );

  /// Dark cinematic scrim for text over artwork, identical in both themes (white text stays legible on light).
  LinearGradient get cinemaScrim => const LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x00000000), Color(0x59000000), Color(0xD1000000)],
    stops: [0, .42, 1],
  );

  static const dark = AppPalette(
    brightness: Brightness.dark,
    background: Color(0xFF0E1621),
    surface: Color(0xFF17212B),
    surfaceHigh: Color(0xFF202B36),
    surfaceHighest: Color(0xFF2B3846),
    primary: Color(0xFF5288C1),
    primaryStrong: Color(0xFF3F74AD),
    onPrimary: Color(0xFFFFFFFF),
    gold: Color(0xFFF5C33B),
    link: Color(0xFF6AB2F2),
    ember: Color(0xFF64B5EF),
    textPrimary: Color(0xFFF5F5F5),
    textSecondary: Color(0xFFA9B4BF),
    textMuted: Color(0xFF708499),
    divider: Color(0xFF101921),
    success: Color(0xFF5FBF7A),
    warning: Color(0xFFE7A93F),
    danger: Color(0xFFEC5F5F),
    glass: Color(0xE617212B),
    scrim: Color(0xCC060A0F),
    shimmerBase: Color(0xFF1B2631),
    shimmerHighlight: Color(0xFF253241),
  );

  /// Telegram day theme: gray canvas, white section cells, blue accent.
  static const light = AppPalette(
    brightness: Brightness.light,
    background: Color(0xFFF0F2F5),
    surface: Color(0xFFFFFFFF),
    surfaceHigh: Color(0xFFF1F3F6),
    surfaceHighest: Color(0xFFE3E7EC),
    primary: Color(0xFF3390EC),
    primaryStrong: Color(0xFF2A7BD1),
    onPrimary: Color(0xFFFFFFFF),
    gold: Color(0xFFE5A50A),
    link: Color(0xFF2481CC),
    ember: Color(0xFF4FA6F2),
    textPrimary: Color(0xFF111418),
    textSecondary: Color(0xFF5E6670),
    textMuted: Color(0xFF8A9199),
    divider: Color(0xFFE6E8EC),
    success: Color(0xFF2E9E5B),
    warning: Color(0xFFD58A00),
    danger: Color(0xFFE0393E),
    glass: Color(0xF2FFFFFF),
    scrim: Color(0x99000000),
    shimmerBase: Color(0xFFE9ECF0),
    shimmerHighlight: Color(0xFFF7F8FA),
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
      link: l(link, other.link),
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
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const card = BorderRadius.all(Radius.circular(md));
  static const poster = BorderRadius.all(Radius.circular(10));
  static const sheet = BorderRadius.vertical(top: Radius.circular(lg));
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
