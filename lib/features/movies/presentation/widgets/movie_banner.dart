import 'dart:ui';

import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/router.dart';
import '../../../../app/theme/tokens.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/media_image.dart';
import '../../domain/models.dart';

/// Wide movie banner built from portrait artwork: a blurred, darkened copy fills the frame,
/// the sharp poster sits at the start edge, title and meta beside it. Flat, no outlines.
class MovieBanner extends StatefulWidget {
  const MovieBanner({super.key, required this.item, this.heroScope = 'banner', this.subtitle, this.radius = Radii.card, this.compact = false, this.onWatch});
  final CatalogItem item;
  final String heroScope;
  final String? subtitle;
  final BorderRadius radius;
  final bool compact;
  final VoidCallback? onWatch;

  @override
  State<MovieBanner> createState() => _MovieBannerState();
}

class _MovieBannerState extends State<MovieBanner> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final item = widget.item;
    final tag = 'poster-${widget.heroScope}-${item.id}';
    void open() => context.push(Routes.movie(item.id), extra: tag);
    return Semantics(
      button: true,
      label: item.title,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: open,
        child: AnimatedScale(
          scale: _down ? .98 : 1,
          duration: Motion.fast,
          child: ClipRRect(
            borderRadius: widget.radius,
            child: LayoutBuilder(
              builder: (context, c) {
                final posterH = c.maxHeight - (widget.compact ? 24 : 36);
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    ImageFiltered(
                      imageFilter: ImageFilter.blur(sigmaX: 22, sigmaY: 22, tileMode: TileMode.clamp),
                      child: Transform.scale(scale: 1.25, child: MediaImage(url: item.poster, radius: BorderRadius.zero, alignment: const Alignment(0, -.35))),
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: AlignmentDirectional.centerStart,
                          end: AlignmentDirectional.centerEnd,
                          colors: [Color(0x40000000), Color(0x99000000), Color(0xD9000000)],
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.all(widget.compact ? 12 : 18),
                      child: Row(
                        children: [
                          Hero(
                            tag: tag,
                            child: SizedBox(
                              height: posterH,
                              width: posterH * 2 / 3,
                              child: MediaImage(url: item.poster, radius: const BorderRadius.all(Radius.circular(10)), semanticLabel: item.title),
                            ),
                          ),
                          SizedBox(width: widget.compact ? 12 : 18),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                if (widget.subtitle != null)
                                  Text(widget.subtitle!, style: context.text.labelMedium?.copyWith(color: const Color(0xFF9CCBFF), fontWeight: FontWeight.w700)),
                                Text(
                                  item.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: (widget.compact ? context.text.titleMedium : context.text.headlineSmall)?.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    if (item.imdb.isNotEmpty && item.imdb != '0') ...[
                                      Icon(FLucideIcons.star, size: 13, color: p.gold),
                                      const SizedBox(width: 3),
                                      Text(Fa.digits(item.imdb), style: context.text.labelMedium?.copyWith(color: Colors.white)),
                                      const SizedBox(width: 10),
                                    ],
                                    if (item.year.isNotEmpty) Text(Fa.digits(item.year), style: context.text.labelMedium?.copyWith(color: Colors.white70)),
                                  ],
                                ),
                                if (!widget.compact) ...[
                                  const SizedBox(height: 12),
                                  Material(
                                    color: p.primary,
                                    shape: const StadiumBorder(),
                                    clipBehavior: Clip.antiAlias,
                                    child: InkWell(
                                      onTap: widget.onWatch ?? open,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(FLucideIcons.play, size: 16, color: Colors.white),
                                            const SizedBox(width: 6),
                                            Text('تماشا', style: context.text.labelLarge?.copyWith(color: Colors.white)),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Horizontal rail of wide banners (about 85% of the screen each).
class BannerRail extends StatelessWidget {
  const BannerRail({super.key, required this.items, required this.scope});
  final List<CatalogItem> items;
  final String scope;

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final cardW = (w * .82).clamp(260.0, 420.0);
    return SizedBox(
      height: cardW * .5,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Space.md),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: Space.sm),
        itemBuilder: (_, i) => SizedBox(width: cardW, child: MovieBanner(item: items[i], heroScope: scope, compact: true)),
      ),
    );
  }
}
