import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';
import '../../../../core/layout/responsive.dart';
import '../../../movies/domain/models.dart';
import '../../../movies/presentation/providers.dart';
import '../../../movies/presentation/widgets/movie_banner.dart';

/// Featured carousel of wide movie banners, auto-advance (paused while touching) and dot indicators.
class FeaturedCarousel extends StatefulWidget {
  const FeaturedCarousel({super.key, required this.items});
  final List<CatalogItem> items;

  @override
  State<FeaturedCarousel> createState() => _FeaturedCarouselState();
}

class _FeaturedCarouselState extends State<FeaturedCarousel> {
  PageController _page = PageController(viewportFraction: .92);
  double _fraction = .92;
  Timer? _auto;
  int _index = 0;
  bool _touching = false;

  @override
  void initState() {
    super.initState();
    _auto = Timer.periodic(const Duration(seconds: 7), (_) {
      if (_touching || !mounted || widget.items.length < 2 || !_page.hasClients) return;
      if (MediaQuery.disableAnimationsOf(context)) return;
      _page.animateToPage((_index + 1) % widget.items.length, duration: Motion.slow, curve: Motion.emphasized);
    });
  }

  @override
  void dispose() {
    _auto?.cancel();
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final size = MediaQuery.sizeOf(context);
    // Phones show one banner with a peek of the next; tablets show ~1.6, desktop ~2.2.
    final fraction = responsive(context, compact: .92, medium: .62, expanded: .46);
    if (fraction != _fraction) {
      final old = _page;
      _fraction = fraction;
      _page = PageController(viewportFraction: fraction, initialPage: _index);
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
    final h = (size.width * fraction * .62).clamp(200.0, 360.0);
    return Column(
      children: [
        SizedBox(
          height: h,
          child: RepaintBoundary(
          child: Listener(
            onPointerDown: (_) => _touching = true,
            onPointerUp: (_) => _touching = false,
            onPointerCancel: (_) => _touching = false,
            child: PageView.builder(
              controller: _page,
              itemCount: widget.items.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (context, i) => AnimatedBuilder(
                animation: _page,
                // The card is built once and only transformed per frame.
                child: _FeaturedCard(item: widget.items[i], active: i == _index),
                builder: (context, child) {
                  double delta = 0;
                  if (_page.hasClients && _page.position.haveDimensions) delta = (_page.page ?? 0) - i;
                  final scale = 1 - (delta.abs() * .04).clamp(0.0, .04);
                  return Transform.scale(scale: scale, child: child);
                },
              ),
            ),
          ),
          ),
        ),
        const SizedBox(height: Space.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < widget.items.length; i++)
              AnimatedContainer(
                duration: Motion.normal,
                curve: Motion.curve,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _index ? 16 : 6,
                height: 6,
                decoration: BoxDecoration(color: i == _index ? p.primary : p.surfaceHighest, borderRadius: Radii.pill),
              ),
          ],
        ),
      ],
    );
  }
}

class _FeaturedCard extends ConsumerWidget {
  const _FeaturedCard({required this.item, required this.active});
  final CatalogItem item;
  final bool active;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Rich metadata (genres) is loaded only for the visible banner.
    final details = active ? ref.watch(movieDetailsProvider(item.id)).value : null;
    final genres = (details?.genres ?? const <String>[]).take(2).join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: MovieBanner(item: item, heroScope: 'featured', subtitle: genres.isEmpty ? 'پیشنهاد ویژه' : genres, radius: const BorderRadius.all(Radius.circular(Radii.lg))),
    );
  }
}
