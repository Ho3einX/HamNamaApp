import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/router.dart';
import '../../../../app/theme/tokens.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/banner_card.dart';
import '../../../../core/widgets/surfaces.dart';
import '../../domain/models.dart';

/// Pills shown under a catalog banner: year and IMDb (the catalog list carries no genres).
List<Widget> catalogPills(BuildContext context, CatalogItem item, {bool large = false}) {
  final p = context.palette;
  return [
    if (item.imdb.isNotEmpty && item.imdb != '0') Pill(label: 'IMDb ${Fa.digits(item.imdb)}', icon: FLucideIcons.star, color: p.gold, large: large),
    if (item.year.isNotEmpty) Pill(label: Fa.digits(item.year), large: large),
  ];
}

/// Borderless landscape movie card: banner with the title over it, compact pills underneath.
/// Tapping opens the details page with a hero transition of the artwork.
class MovieBannerCard extends StatelessWidget {
  const MovieBannerCard({super.key, required this.item, this.width, this.heroScope = 'grid', this.dense = false});
  final CatalogItem item;
  final double? width;
  final String heroScope;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final tag = 'poster-$heroScope-${item.id}';
    return BannerCard(
      width: width,
      onTap: () => context.push(Routes.movie(item.id), extra: tag),
      banner: MovieBanner(url: item.banner, fromPoster: !item.hasBackdrop, title: item.title, heroTag: tag, dense: dense),
      pills: catalogPills(context, item),
    );
  }
}

/// Horizontal rail of banner cards; card width adapts to the screen (about one and a half cards visible).
class BannerRail extends StatelessWidget {
  const BannerRail({super.key, required this.items, required this.scope});
  final List<CatalogItem> items;
  final String scope;

  static double cardWidth(double screen) => (screen * .66).clamp(220.0, 340.0);

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final cardW = cardWidth(w);
    return SizedBox(
      height: cardW * 9 / 16 + Space.xs + 24 + 2,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Space.md),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: Space.sm),
        itemBuilder: (_, i) => MovieBannerCard(item: items[i], width: cardW, heroScope: scope),
      ),
    );
  }
}

/// Responsive banner grid (2–6 columns). [width] is the full available width; the grid is padded by [Space.md].
SliverGridDelegate bannerGridDelegate(double width) {
  final cols = (width / 170).floor().clamp(2, 6);
  final cell = (width - Space.md * 2 - Space.sm * (cols - 1)) / cols;
  return SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: cols,
    mainAxisSpacing: Space.lg,
    crossAxisSpacing: Space.sm,
    mainAxisExtent: cell * 9 / 16 + Space.xs + 24 + 2,
  );
}
