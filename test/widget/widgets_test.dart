import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hamnama/app/theme/app_theme.dart';
import 'package:hamnama/app/theme/tokens.dart';
import 'package:hamnama/core/widgets/buttons.dart';
import 'package:hamnama/core/widgets/feedback.dart';
import 'package:hamnama/features/movies/domain/models.dart';
import 'package:hamnama/features/movies/presentation/widgets/movie_banner_card.dart';
import 'package:hamnama/features/video_player/presentation/widgets/seek_bar.dart';
import 'package:material_ui/material_ui.dart';

Widget host(Widget child, {AppPalette palette = AppPalette.dark, Size size = const Size(360, 740)}) => MediaQuery(
  data: MediaQueryData(size: size),
  child: MaterialApp(
    theme: AppTheme.material(palette),
    home: FTheme(
      data: AppTheme.forui(palette),
      textDirection: TextDirection.rtl,
      child: FToaster(child: Scaffold(body: child)),
    ),
  ),
);

void main() {
  for (final palette in [AppPalette.dark, AppPalette.light]) {
    testWidgets('state views render without overflow on a small phone (${palette.brightness.name})', (t) async {
      t.view.physicalSize = const Size(320 * 2, 568 * 2);
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      await t.pumpWidget(host(
        StateView(title: 'عنوانی نسبتاً طولانی برای آزمایش شکستن خط در صفحه‌های کوچک', message: 'توضیح ' * 30, action: AppButton(label: 'تلاش دوباره', onPressed: () {})),
        palette: palette,
      ));
      await t.pump(const Duration(milliseconds: 500));
      expect(t.takeException(), isNull);
      expect(find.text('تلاش دوباره'), findsOneWidget);
    });
  }

  testWidgets('a loading button ignores taps (no duplicate submissions)', (t) async {
    var taps = 0;
    await t.pumpWidget(host(Center(child: AppButton(label: 'ارسال', loading: true, onPressed: () => taps++))));
    await t.tap(find.byType(AppButton), warnIfMissed: false);
    await t.pump(const Duration(milliseconds: 100));
    expect(taps, 0);
  });

  testWidgets('banner grid adapts its column count to the width', (t) async {
    expect((bannerGridDelegate(320) as SliverGridDelegateWithFixedCrossAxisCount).crossAxisCount, 2);
    expect((bannerGridDelegate(600) as SliverGridDelegateWithFixedCrossAxisCount).crossAxisCount, 3);
    expect((bannerGridDelegate(2000) as SliverGridDelegateWithFixedCrossAxisCount).crossAxisCount, 6);
    t.view.physicalSize = const Size(320 * 2, 640 * 2);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(host(
      LayoutBuilder(
        builder: (context, c) => GridView.builder(
          padding: const EdgeInsets.all(Space.md),
          gridDelegate: bannerGridDelegate(c.maxWidth),
          itemCount: 6,
          itemBuilder: (_, i) => MovieBannerCard(item: CatalogItem(id: '$i', title: 'فیلمی با نام بسیار بلند شماره $i', poster: '', year: '2024', imdb: '7.9'), dense: true),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 600));
    expect(t.takeException(), isNull);
  });

  testWidgets('seek bar is read-only for members and interactive for the owner', (t) async {
    int? sought;
    await t.pumpWidget(host(SeekBar(positionMs: 1000, durationMs: 100000, bufferedMs: 5000, enabled: false, onChanged: (_) {}, onChangeEnd: (v) => sought = v)));
    await t.tap(find.byType(Slider));
    expect(sought, isNull);
    await t.pumpWidget(host(SeekBar(positionMs: 1000, durationMs: 100000, bufferedMs: 5000, enabled: true, onChanged: (_) {}, onChangeEnd: (v) => sought = v)));
    await t.tap(find.byType(Slider));
    await t.pump();
    expect(sought, isNotNull);
  });
}
