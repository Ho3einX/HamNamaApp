import 'package:shared_preferences/shared_preferences.dart';

/// Non-sensitive user preferences (theme, subtitle style, capture protection toggle...).
class Preferences {
  Preferences(this._p);
  final SharedPreferencesWithCache _p;

  static Future<Preferences> create() async => Preferences(
    await SharedPreferencesWithCache.create(cacheOptions: const SharedPreferencesWithCacheOptions()),
  );

  String? getString(String k) => _p.getString(k);
  Future<void> setString(String k, String v) => _p.setString(k, v);
  bool? getBool(String k) => _p.getBool(k);
  Future<void> setBool(String k, bool v) => _p.setBool(k, v);
  double? getDouble(String k) => _p.getDouble(k);
  Future<void> setDouble(String k, double v) => _p.setDouble(k, v);
  Future<void> remove(String k) => _p.remove(k);

  static const themeMode = 'pref.theme_mode';
  static const subtitleStyle = 'pref.subtitle_style';
  static const captureProtection = 'pref.capture_protection';
  static const onboardingDone = 'pref.onboarding_done';
  static const notifyRoom = 'pref.notify.room';
  static const notifyChat = 'pref.notify.chat';
  static const notifySubscription = 'pref.notify.subscription';
}
