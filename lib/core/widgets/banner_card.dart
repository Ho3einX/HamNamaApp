import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import 'media_image.dart';

/// Wide landscape artwork with the title laid over a soft bottom fade. The building block of every movie card.
///
/// No frame, no outline: the artwork itself is the card. Portrait posters used as a fallback are cropped to cover,
/// biased towards the top where faces and titles usually are.
class MovieBanner extends StatelessWidget {
  const MovieBanner({
    super.key,
    required this.url,
    required this.title,
    this.subtitle,
    this.aspectRatio = 16 / 9,
    this.heroTag,
    this.badge,
    this.trailingBadge,
    this.radius = Radii.banner,
    this.fromPoster = false,
    this.dense = false,
  });

  final String url;
  final String title;
  final String? subtitle;
  final double aspectRatio;
  final String? heroTag;

  /// Small overlay at the top-start corner (e.g. a live dot or IMDb).
  final Widget? badge;

  /// Small overlay at the top-end corner.
  final Widget? trailingBadge;
  final BorderRadius radius;

  /// The image is a portrait poster standing in for a backdrop.
  final bool fromPoster;

  /// Smaller title for tight grids.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    Widget image = MediaImage(
      url: url,
      radius: BorderRadius.zero,
      background: false,
      // biased to the top: keeps faces/titles of portrait art and is neutral for real backdrops
      alignment: fromPoster ? const Alignment(0, -.35) : const Alignment(0, -.2),
      semanticLabel: title,
    );
    if (heroTag != null) image = Hero(tag: heroTag!, child: image);
    final titleStyle = (dense ? context.text.titleSmall : context.text.titleLarge)?.copyWith(
      color: Colors.white,
      height: 1.35,
      shadows: const [Shadow(color: Color(0x66000000), blurRadius: 12)],
    );
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            image,
            DecoratedBox(decoration: BoxDecoration(gradient: p.bannerScrim)),
            PositionedDirectional(
              start: dense ? Space.sm : Space.md,
              end: dense ? Space.sm : Space.md,
              bottom: dense ? Space.xs : Space.sm,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: titleStyle, maxLines: 2, overflow: TextOverflow.ellipsis),
                  if (subtitle != null && subtitle!.isNotEmpty)
                    Text(subtitle!, style: context.text.labelMedium?.copyWith(color: Colors.white.withValues(alpha: .78)), maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            if (badge != null) PositionedDirectional(top: Space.xs, start: Space.xs, child: badge!),
            if (trailingBadge != null) PositionedDirectional(top: Space.xs, end: Space.xs, child: trailingBadge!),
          ],
        ),
      ),
    );
  }
}

/// Banner on top, a row of compact soft pills, then (optionally) a full-width action.
///
/// [filled] wraps everything in a borderless tonal surface (hero cards); unfilled cards float on the page (rails, grids).
class BannerCard extends StatefulWidget {
  const BannerCard({super.key, required this.banner, this.pills = const [], this.action, this.onTap, this.width, this.filled = false, this.footer});

  final MovieBanner banner;
  final List<Widget> pills;
  final Widget? action;

  /// Free-form content between the pills and the action (e.g. member avatars).
  final Widget? footer;
  final VoidCallback? onTap;
  final double? width;
  final bool filled;

  @override
  State<BannerCard> createState() => _BannerCardState();
}

class _BannerCardState extends State<BannerCard> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onTap != null && _down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final inner = widget.filled ? Space.xxs : 0.0; // content inset beyond the card padding
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        widget.banner,
        if (widget.pills.isNotEmpty) ...[
          SizedBox(height: widget.filled ? Space.sm : Space.xs),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: inner),
            child: SizedBox(
              height: widget.filled ? 30 : 24,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                itemCount: widget.pills.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                // long values (e.g. a genre list) ellipsize instead of being cut at the card edge
                itemBuilder: (_, i) => Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 160), child: widget.pills[i])),
              ),
            ),
          ),
        ],
        if (widget.footer != null) ...[const SizedBox(height: Space.sm), Padding(padding: EdgeInsets.symmetric(horizontal: inner), child: widget.footer)],
        if (widget.action != null) ...[SizedBox(height: widget.filled ? Space.sm : Space.xs), Padding(padding: EdgeInsets.symmetric(horizontal: inner), child: widget.action)],
        if (widget.filled) SizedBox(height: widget.action != null ? Space.sm : Space.xs),
      ],
    );
    Widget card = widget.filled
        ? DecoratedBox(
            decoration: BoxDecoration(color: p.surface, borderRadius: Radii.banner),
            child: Padding(padding: const EdgeInsets.fromLTRB(Space.xs, Space.xs, Space.xs, 0), child: body),
          )
        : body;
    card = SizedBox(width: widget.width, child: card);
    if (widget.onTap == null) return card;
    return Semantics(
      button: true,
      label: widget.banner.title,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapCancel: () => _set(false),
        onTapUp: (_) => _set(false),
        onTap: widget.onTap,
        child: AnimatedScale(scale: _down ? .97 : 1, duration: Motion.fast, curve: Motion.curve, child: card),
      ),
    );
  }
}
