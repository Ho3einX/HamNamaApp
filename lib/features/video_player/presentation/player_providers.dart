import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/providers.dart';
import '../../../core/storage/preferences.dart';
import '../domain/subtitle_style.dart';

class SubtitleStyleController extends Notifier<SubtitleStyle> {
  @override
  SubtitleStyle build() => SubtitleStyle.decode(ref.read(preferencesProvider).getString(Preferences.subtitleStyle));

  Future<void> update(SubtitleStyle s) async {
    state = s;
    await ref.read(preferencesProvider).setString(Preferences.subtitleStyle, s.encode());
  }
}

final subtitleStyleProvider = NotifierProvider<SubtitleStyleController, SubtitleStyle>(SubtitleStyleController.new);

/// Screen-capture protection for the player (on by default; can be turned off in settings).
class CaptureProtection extends Notifier<bool> {
  @override
  bool build() => ref.read(preferencesProvider).getBool(Preferences.captureProtection) ?? true;

  Future<void> set(bool v) async {
    state = v;
    await ref.read(preferencesProvider).setBool(Preferences.captureProtection, v);
  }
}

final captureProtectionProvider = NotifierProvider<CaptureProtection, bool>(CaptureProtection.new);
