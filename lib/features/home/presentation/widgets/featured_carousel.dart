import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/router.dart';
import '../../../../app/theme/tokens.dart';
import '../../../../core/widgets/buttons.dart';
import '../../../../core/widgets/banner_card.dart';
import '../../../../core/widgets/surfaces.dart';
import '../../../movies/domain/models.dart';
import '../../../movies/presentation/providers.dart';
import '../../../movies/presentation/widgets/movie_banner_card.dart';

/// Featured carousel of borderless banner cards, auto-advance (paused while touching) and quiet pill indicators.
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
    final width = MediaQuery.sizeOf(context).width;
    final cardW = width * .88 - 12;
    // banner + pills + action, all inside one borderless tonal card
    final h = (cardW - Space.xs * 2) / _FeaturedCard.aspect + Space.xs + Space.sm + 30 + Space.sm + 48 + Space.sm;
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
                  final scale = 1 - (delta.abs() * .05).clamp(0.0, .05);
                  return Transform.scale(scale: scale, alignment: Alignment.topCenter, child: child);
                },
                child: _FeaturedCard(item: widget.items[i], active: i == _index),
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
                margin: const EdgeInsets.symmetric(horizontal: 2.5),
                width: i == _index ? 16 : 5,
                height: 5,
                decoration: BoxDecoration(color: i == _index ? p.textPrimary.withValues(alpha: .8) : p.surfaceHighest, borderRadius: Radii.pill),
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

  static const aspect = 16 / 10;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    // Rich metadata (genres, wide artwork) is loaded only for the visible card.
    final details = active ? ref.watch(movieDetailsProvider(item.id)).value : null;
    final tag = 'poster-featured-${item.id}';
    final wide = item.hasBackdrop ? item.backdrop : (details != null && details.thumbnail.isNotEmpty ? details.thumbnail : null);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Align(
        alignment: Alignment.topCenter,
        child: BannerCard(
          filled: true,
          onTap: () => context.push(Routes.movie(item.id), extra: tag),
          banner: MovieBanner(
            url: wide ?? item.poster,
            fromPoster: wide == null,
            title: item.title,
            heroTag: tag,
            aspectRatio: aspect,
            radius: Radii.bannerInner,
          ),
          pills: [
            ...catalogPills(context, item, large: true),
            for (final g in (details?.genres ?? const <String>[]).take(2)) Pill(label: g, large: true),
          ],
          action: Row(
            children: [
              Expanded(
                child: AppButton(label: 'تماشا', icon: FLucideIcons.play, height: 48, onPressed: () => context.push(Routes.movie(item.id), extra: tag)),
              ),
              const SizedBox(width: Space.xs),
              _SoftSquare(icon: FLucideIcons.users, tooltip: 'ساخت اتاق', color: p.textPrimary, onTap: () => context.push(Routes.createRoom(item.id))),
            ],
          ),
        ),
      ),
    );
  }
}

/// 48dp soft-filled square action next to a primary button (no outline).
class _SoftSquare extends StatelessWidget {
  const _SoftSquare({required this.icon, required this.tooltip, required this.onTap, required this.color});
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Material(
          color: p.surfaceHigh,
          borderRadius: Radii.pill,
          clipBehavior: Clip.antiAlias,
          child: InkWell(onTap: onTap, child: SizedBox(width: 56, height: 48, child: Icon(icon, size: 20, color: color))),
        ),
      ),
    );
  }
}
