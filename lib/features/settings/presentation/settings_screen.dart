import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../app/theme/theme_controller.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/services/providers.dart';
import '../../../core/storage/preferences.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/surfaces.dart';
import '../../video_player/presentation/player_providers.dart';

final _packageInfoProvider = FutureProvider((ref) => PackageInfo.fromPlatform());

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final mode = ref.watch(themeModeProvider);
    final prefs = ref.read(preferencesProvider);
    final capture = ref.watch(captureProtectionProvider);
    final risk = ref.watch(deviceRiskProvider).value;
    final info = ref.watch(_packageInfoProvider).value;

    Widget sw(String title, String key, {String? subtitle, bool def = true}) {
      final v = prefs.getBool(key) ?? def;
      Future<void> set(bool x) async {
        await prefs.setBool(key, x);
        setState(() {});
      }

      return TgTile(title: title, subtitle: subtitle, chevron: false, onTap: () => set(!v), trailing: IosSwitch(value: v, onChanged: set));
    }

    Widget themeRow(ThemeMode m, IconData icon, String label, Color color) => TgTile(
      icon: icon,
      iconColor: color,
      title: label,
      onTap: () => ref.read(themeModeProvider.notifier).set(m),
      chevron: false,
      trailing: AnimatedOpacity(duration: Motion.fast, opacity: mode == m ? 1 : 0, child: Icon(FLucideIcons.check, color: p.link, size: 20)),
    );

    return LargeTitleScaffold(
      title: 'تنظیمات',
      slivers: [
        SliverList.list(
        children: [
          TgSection(
            entranceIndex: 0,
            title: 'ظاهر',
            children: [
              themeRow(ThemeMode.system, FLucideIcons.smartphone, 'هماهنگ با سیستم', const Color(0xFF8E8E93)),
              themeRow(ThemeMode.light, FLucideIcons.sun, 'روشن', const Color(0xFFFF9500)),
              themeRow(ThemeMode.dark, FLucideIcons.moon, 'تیره', const Color(0xFF5856D6)),
            ],
          ),
          TgSection(
            entranceIndex: 1,
            title: 'اعلان‌ها',
            dividerIndent: 14,
            children: [
              sw('رویدادهای اتاق', Preferences.notifyRoom, subtitle: 'درخواست پیوستن، تأیید، پایان اتاق'),
              sw('پیام‌های گفتگو', Preferences.notifyChat),
              sw('یادآوری انقضای اشتراک', Preferences.notifySubscription),
            ],
          ),
          TgSection(
            entranceIndex: 2,
            title: 'حریم خصوصی و امنیت',
            footer: risk != null && risk.isElevated
                ? 'نشانه‌هایی از روت/جیلبریک یا ابزارهای اشکال‌زدایی روی این دستگاه دیده شد. امنیت حساب روی چنین دستگاهی کمتر است.'
                : 'اندروید: جلوگیری از اسکرین‌شات و ضبط هنگام پخش. iOS: پنهان کردن تصویر هنگام ضبط یا نمایش صفحه (جلوگیری کامل در iOS ممکن نیست).',
            children: [
              TgTile(
                title: 'محافظت در برابر ضبط صفحه',
                chevron: false,
                onTap: () => ref.read(captureProtectionProvider.notifier).set(!capture),
                trailing: IosSwitch(value: capture, onChanged: (v) => ref.read(captureProtectionProvider.notifier).set(v)),
              ),
            ],
          ),
          TgSection(
            entranceIndex: 3,
            title: 'درباره',
            children: [
              TgTile(icon: FLucideIcons.info, iconColor: p.primary, title: 'هم‌نما', subtitle: info == null ? null : 'نسخهٔ ${Fa.digits(info.version)} (${Fa.digits(info.buildNumber)})'),
            ],
          ),
        ],
        ),
      ],
    );
  }
}
