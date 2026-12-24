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

    Widget sw(String title, String key, {String? subtitle, bool def = true}) => SwitchListTile.adaptive(
      title: Text(title, style: context.text.titleSmall),
      subtitle: subtitle == null ? null : Text(subtitle, style: context.text.bodySmall),
      value: prefs.getBool(key) ?? def,
      onChanged: (v) async {
        await prefs.setBool(key, v);
        setState(() {});
      },
    );

    // borderless grouped surface for related rows
    Widget group(List<Widget> children) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.md),
      child: SurfaceCard(padding: const EdgeInsets.symmetric(vertical: Space.xxs), child: Column(children: children)),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('تنظیمات')),
      body: ListView(
        children: [
          const SectionHeader(title: 'ظاهر'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.md),
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.system, label: Text('سیستم'), icon: Icon(FLucideIcons.smartphone)),
                ButtonSegment(value: ThemeMode.light, label: Text('روشن'), icon: Icon(FLucideIcons.sun)),
                ButtonSegment(value: ThemeMode.dark, label: Text('تیره'), icon: Icon(FLucideIcons.moon)),
              ],
              selected: {mode},
              onSelectionChanged: (s) => ref.read(themeModeProvider.notifier).set(s.first),
            ),
          ),
          const SectionHeader(title: 'اعلان‌ها'),
          group([
            sw('رویدادهای اتاق', Preferences.notifyRoom, subtitle: 'درخواست پیوستن، تأیید، پایان اتاق'),
            sw('پیام‌های گفتگو', Preferences.notifyChat),
            sw('یادآوری انقضای اشتراک', Preferences.notifySubscription),
          ]),
          const SectionHeader(title: 'حریم خصوصی و امنیت'),
          group([
            SwitchListTile.adaptive(
            title: Text('محافظت در برابر ضبط صفحه', style: context.text.titleSmall),
            subtitle: Text(
              'اندروید: جلوگیری از اسکرین‌شات و ضبط هنگام پخش. iOS: پنهان کردن تصویر هنگام ضبط یا نمایش صفحه (جلوگیری کامل در iOS ممکن نیست).',
              style: context.text.bodySmall,
            ),
            value: capture,
            onChanged: (v) => ref.read(captureProtectionProvider.notifier).set(v),
            ),
          ]),
          if (risk != null && risk.isElevated)
            Padding(
              padding: const EdgeInsets.all(Space.md),
              child: Container(
                padding: const EdgeInsets.all(Space.sm),
                decoration: BoxDecoration(color: p.warning.withValues(alpha: .12), borderRadius: Radii.card),
                child: Text(
                  'نشانه‌هایی از روت/جیلبریک یا ابزارهای اشکال‌زدایی روی این دستگاه دیده شد. امنیت حساب روی چنین دستگاهی کمتر است.',
                  style: context.text.bodySmall?.copyWith(color: p.warning),
                ),
              ),
            ),
          const SectionHeader(title: 'درباره'),
          group([
            ListTile(
              leading: Icon(FLucideIcons.info, color: p.textSecondary),
              title: const Text('هم‌نما'),
              subtitle: Text(info == null ? '' : 'نسخهٔ ${Fa.digits(info.version)} (${Fa.digits(info.buildNumber)})'),
            ),
          ]),
          const SizedBox(height: Space.xxl),
        ],
      ),
    );
  }
}
