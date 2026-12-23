import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/providers.dart';
import '../../core/storage/preferences.dart';

/// System / light / dark, persisted locally.
class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => switch (ref.read(preferencesProvider).getString(Preferences.themeMode)) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    'system' => ThemeMode.system,
    _ => ThemeMode.dark, // dark is the primary experience
  };

  Future<void> set(ThemeMode m) async {
    state = m;
    await ref.read(preferencesProvider).setString(Preferences.themeMode, m.name);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(ThemeModeController.new);
