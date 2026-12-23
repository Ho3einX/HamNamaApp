import 'package:material_ui/material_ui.dart';

/// Persian type scale (Vazirmatn). Sizes are tuned for small phones and respect the user's text scaling.
abstract final class AppType {
  static const family = 'Vazirmatn';

  static TextTheme textTheme(Color primary, Color secondary) => TextTheme(
    displayLarge: TextStyle(fontFamily: family, fontSize: 34, fontWeight: FontWeight.w800, height: 1.25, color: primary, letterSpacing: -.2),
    displayMedium: TextStyle(fontFamily: family, fontSize: 28, fontWeight: FontWeight.w800, height: 1.3, color: primary),
    headlineMedium: TextStyle(fontFamily: family, fontSize: 22, fontWeight: FontWeight.w700, height: 1.35, color: primary),
    headlineSmall: TextStyle(fontFamily: family, fontSize: 19, fontWeight: FontWeight.w700, height: 1.4, color: primary),
    titleLarge: TextStyle(fontFamily: family, fontSize: 17, fontWeight: FontWeight.w700, height: 1.45, color: primary),
    titleMedium: TextStyle(fontFamily: family, fontSize: 15, fontWeight: FontWeight.w600, height: 1.5, color: primary),
    titleSmall: TextStyle(fontFamily: family, fontSize: 13.5, fontWeight: FontWeight.w600, height: 1.5, color: primary),
    bodyLarge: TextStyle(fontFamily: family, fontSize: 15, fontWeight: FontWeight.w400, height: 1.75, color: primary),
    bodyMedium: TextStyle(fontFamily: family, fontSize: 13.5, fontWeight: FontWeight.w400, height: 1.7, color: secondary),
    bodySmall: TextStyle(fontFamily: family, fontSize: 12, fontWeight: FontWeight.w400, height: 1.6, color: secondary),
    labelLarge: TextStyle(fontFamily: family, fontSize: 14.5, fontWeight: FontWeight.w700, height: 1.4, color: primary),
    labelMedium: TextStyle(fontFamily: family, fontSize: 12, fontWeight: FontWeight.w600, height: 1.4, color: secondary),
    labelSmall: TextStyle(fontFamily: family, fontSize: 10.5, fontWeight: FontWeight.w500, height: 1.3, color: secondary, letterSpacing: .1),
  );
}
