import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';

import 'app/app.dart';
import 'core/config/app_config.dart';
import 'core/services/providers.dart';
import 'core/storage/preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppConfig.validate();
  MediaKit.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp, DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final prefs = await Preferences.create();

  if (kReleaseMode) {
    // never leak internals in release builds
    debugPrint = (String? message, {int? wrapWidth}) {};
    ErrorWidget.builder = (_) => const SizedBox.shrink();
  }

  runApp(ProviderScope(overrides: [preferencesProvider.overrideWithValue(prefs)], child: const HampardehApp()));
}
