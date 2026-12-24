import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/router.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/services/providers.dart';
import '../../../core/storage/preferences.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/feedback.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _page = PageController();
  int _index = 0;

  static const _slides = [
    (Illustrations.createRoom, 'اتاق خودت را بساز', 'فیلم یا سریال را انتخاب کن، اتاق خصوصی بساز و دوستانت را با یک لینک دعوت کن.'),
    (Illustrations.emptyRooms, 'دقیقاً هم‌زمان', 'پخش، توقف و جابه‌جایی برای همه در یک لحظه انجام می‌شود؛ هرکس با زیرنویس دلخواه خودش.'),
    (Illustrations.chat, 'گفت‌وگو کنار پرده', 'وسط فیلم گپ بزنید، به پیام‌ها پاسخ دهید و صف پخش بعدی را بچینید.'),
  ];

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  Future<void> _done() async {
    await ref.read(preferencesProvider).setBool(Preferences.onboardingDone, true);
    if (mounted) context.go(Routes.phone);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final last = _index == _slides.length - 1;
    return Scaffold(
      backgroundColor: p.surface,
      floatingActionButton: NextFab(
        tooltip: last ? 'شروع کنیم' : 'بعدی',
        icon: last ? FLucideIcons.check : null,
        onPressed: last ? _done : () => _page.nextPage(duration: Motion.normal, curve: Motion.curve),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: AppButton.ghost(label: 'رد شدن', onPressed: _done),
            ),
            Expanded(
              child: PageView.builder(
                controller: _page,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) {
                  final (art, title, body) = _slides[i];
                  return LayoutBuilder(
                    builder: (context, c) => SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: Space.xl),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: c.maxHeight),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SvgPicture.asset(art, width: (c.maxWidth * .62).clamp(140, 280), excludeFromSemantics: true),
                            const SizedBox(height: Space.xl),
                            Text(title, style: context.text.headlineMedium, textAlign: TextAlign.center),
                            const SizedBox(height: Space.sm),
                            Text(body, style: context.text.bodyLarge?.copyWith(color: p.textSecondary), textAlign: TextAlign.center),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _slides.length; i++)
                  AnimatedContainer(
                    duration: Motion.normal,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _index ? 22 : 7,
                    height: 7,
                    decoration: BoxDecoration(color: i == _index ? p.primary : p.surfaceHighest, borderRadius: Radii.pill),
                  ),
              ],
            ),
            const SizedBox(height: 104),
          ],
        ),
      ),
    );
  }
}
