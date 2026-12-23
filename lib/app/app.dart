import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../core/services/app_lifecycle.dart';
import '../features/notifications/presentation/notice_listener.dart';
import 'localization/locale.dart';
import 'router/router.dart';
import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';
import 'theme/tokens.dart';

class HampardehApp extends ConsumerWidget {
  const HampardehApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final mode = ref.watch(themeModeProvider);
    ref.watch(appLifecycleProvider);
    return MaterialApp.router(
      title: 'هم‌پرده',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      locale: AppLocale.fa,
      supportedLocales: AppLocale.supported,
      localizationsDelegates: AppLocale.delegates,
      theme: AppTheme.material(AppPalette.light),
      darkTheme: AppTheme.material(AppPalette.dark),
      themeMode: mode,
      themeAnimationDuration: Motion.slow,
      themeAnimationCurve: Motion.curve,
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        final palette = Theme.of(context).extension<AppPalette>() ?? AppPalette.dark;
        // Respect accessibility text scaling while keeping layouts usable.
        return MediaQuery(
          data: mq.copyWith(textScaler: mq.textScaler.clamp(minScaleFactor: .85, maxScaleFactor: 1.5)),
          child: FTheme(
            data: AppTheme.forui(palette),
            textDirection: TextDirection.rtl,
            child: FToaster(child: NoticeListener(child: child ?? const SizedBox.shrink())),
          ),
        );
      },
    );
  }
}
