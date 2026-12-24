import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

/// The whole app is Persian and right-to-left.
abstract final class AppLocale {
  static const fa = Locale('fa', 'IR');
  static const supported = [fa];
  static final delegates = <LocalizationsDelegate<dynamic>>[
    ...FLocalizations.localizationsDelegates,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];
}
