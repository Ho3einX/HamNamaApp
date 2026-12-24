import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/router.dart';
import '../../../../app/theme/tokens.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/media_image.dart';
import '../../domain/models.dart';

/// Poster tile with a subtle press animation and a hero transition into the details page.
class PosterCard extends StatefulWidget {
  const PosterCard({super.key, required this.item, this.width = 128, this.heroScope = 'grid'});
  final CatalogItem item;
  final double? width;
  final String heroScope;

  @override
  State<PosterCard> createState() => _PosterCardState();
}

class _PosterCardState extends State<PosterCard> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final tag = 'poster-${widget.heroScope}-${widget.item.id}';
    return Semantics(
      button: true,
      label: widget.item.title,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: () => context.push(Routes.movie(widget.item.id), extra: tag),
        child: AnimatedScale(
          scale: _down ? .96 : 1,
          duration: Motion.fast,
          child: SizedBox(
            width: widget.width,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    Hero(tag: tag, child: MediaImage(url: widget.item.poster, aspectRatio: 2 / 3, semanticLabel: widget.item.title)),
                    if (widget.item.imdb.isNotEmpty && widget.item.imdb != '0')
                      PositionedDirectional(
                        top: 6,
                        start: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: p.scrim, borderRadius: Radii.pill),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(FLucideIcons.star, size: 11, color: p.gold),
                              const SizedBox(width: 3),
                              Text(Fa.digits(widget.item.imdb), style: context.text.labelSmall?.copyWith(color: Colors.white)),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: Space.xs),
                Text(widget.item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.text.titleSmall),
                if (widget.item.year.isNotEmpty) Text(Fa.digits(widget.item.year), style: context.text.labelSmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Horizontal rail of posters; poster width adapts to the screen.
class PosterRail extends StatelessWidget {
  const PosterRail({super.key, required this.items, required this.scope});
  final List<CatalogItem> items;
  final String scope;

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final cardW = (w / 3.2).clamp(104.0, 168.0);
    return SizedBox(
      height: cardW * 1.5 + 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Space.md),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: Space.sm),
        itemBuilder: (_, i) => PosterCard(item: items[i], width: cardW, heroScope: scope),
      ),
    );
  }
}

/// Responsive poster grid delegate (2–6 columns depending on width).
SliverGridDelegate posterGridDelegate(double width) {
  final cols = (width / 150).floor().clamp(2, 6);
  return SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cols, mainAxisSpacing: Space.md, crossAxisSpacing: Space.sm, childAspectRatio: 2 / 3.75);
}
