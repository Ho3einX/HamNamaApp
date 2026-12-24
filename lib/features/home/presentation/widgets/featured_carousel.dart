import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/router.dart';
import '../../../../app/theme/tokens.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/buttons.dart';
import '../../../../core/widgets/media_image.dart';
import '../../../../core/widgets/surfaces.dart';
import '../../../movies/domain/models.dart';
import '../../../movies/presentation/providers.dart';

/// Cinematic featured carousel with parallax posters, auto-advance (paused while touching) and pill indicators.
class FeaturedCarousel extends StatefulWidget {
  const FeaturedCarousel({super.key, required this.items});
  final List<CatalogItem> items;

  @override
  State<FeaturedCarousel> createState() => _FeaturedCarouselState();
}

class _FeaturedCarouselState extends State<FeaturedCarousel> {
  late final PageController _page = PageController(viewportFraction: .88);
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
    final h = (size.width * 1.12).clamp(360.0, size.height * .62);
    return Column(
      children: [
        SizedBox(
          height: h,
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
                builder: (context, child) {
                  double delta = 0;
                  if (_page.hasClients && _page.position.haveDimensions) delta = (_page.page ?? 0) - i;
                  final scale = 1 - (delta.abs() * .06).clamp(0.0, .06);
                  return Transform.scale(scale: scale, child: _FeaturedCard(item: widget.items[i], parallax: delta, active: i == _index));
                },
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
                width: i == _index ? 20 : 6,
                height: 6,
                decoration: BoxDecoration(color: i == _index ? p.gold : p.surfaceHighest, borderRadius: Radii.pill),
              ),
          ],
        ),
      ],
    );
  }
}

class _FeaturedCard extends ConsumerWidget {
  const _FeaturedCard({required this.item, required this.parallax, required this.active});
  final CatalogItem item;
  final double parallax;
  final bool active;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    // Rich metadata (genres, synopsis) is loaded only for the visible card.
    final details = active ? ref.watch(movieDetailsProvider(item.id)).value : null;
    final tag = 'poster-featured-${item.id}';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: GestureDetector(
        onTap: () => context.push(Routes.movie(item.id), extra: tag),
        child: ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(Radii.lg)),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Transform.translate(
                offset: Offset(parallax * 40, 0),
                child: Transform.scale(scale: 1.12, child: Hero(tag: tag, child: MediaImage(url: item.poster, radius: BorderRadius.zero))),
              ),
              DecoratedBox(decoration: BoxDecoration(gradient: p.cinemaScrim)),
              PositionedDirectional(
                start: Space.lg,
                end: Space.lg,
                bottom: Space.lg,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (item.imdb.isNotEmpty && item.imdb != '0') Pill(label: 'IMDb ${Fa.digits(item.imdb)}', icon: FLucideIcons.star, color: p.gold, background: p.scrim),
                        if (item.year.isNotEmpty) Pill(label: Fa.digits(item.year), background: p.scrim, color: Colors.white),
                        for (final g in (details?.genres ?? const <String>[]).take(2)) Pill(label: g, background: p.scrim, color: Colors.white),
                      ],
                    ),
                    const SizedBox(height: Space.xs),
                    Text(item.title, style: context.text.headlineMedium?.copyWith(color: Colors.white), maxLines: 2, overflow: TextOverflow.ellipsis),
                    AnimatedSize(
                      duration: Motion.normal,
                      child: details == null || details.description.isEmpty
                          ? const SizedBox(width: double.infinity)
                          : Padding(
                              padding: const EdgeInsets.only(top: Space.xxs),
                              child: Text(details.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: context.text.bodySmall?.copyWith(color: Colors.white70)),
                            ),
                    ),
                    const SizedBox(height: Space.sm),
                    Row(
                      children: [
                        Expanded(
                          child: AppButton(label: 'تماشا', icon: FLucideIcons.play, height: 46, onPressed: () => context.push(Routes.movie(item.id), extra: tag)),
                        ),
                        const SizedBox(width: Space.xs),
                        Expanded(
                          child: AppButton.secondary(label: 'ساخت اتاق', icon: FLucideIcons.users, height: 46, onPressed: () => context.push(Routes.createRoom(item.id))),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
