import 'package:cached_network_image/cached_network_image.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import 'shimmer.dart';

/// Poster / backdrop image: cached on disk, decoded at display size (saves memory), shimmer placeholder.
/// Only http(s) URLs coming from the catalog API are loaded.
class MediaImage extends StatelessWidget {
  const MediaImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.radius = Radii.poster,
    this.aspectRatio,
    this.semanticLabel,
    this.alignment = Alignment.center,
    this.background = true,
  });
  final String url;
  final BoxFit fit;
  final BorderRadius radius;
  final double? aspectRatio;
  final String? semanticLabel;

  /// Which part of the artwork stays visible when cropped (a portrait poster shown as a wide banner keeps faces).
  final Alignment alignment;

  /// Paint a tonal box behind the artwork. Off for hero banners, so the page shows through transparent art.
  final bool background;

  /// Test-only hook (screenshot rendering, golden tests): resolves catalog URLs to local images. Never set in the app.
  @visibleForTesting
  static ImageProvider? Function(String url)? debugImageOverride;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final ok = Uri.tryParse(url)?.hasScheme == true && (url.startsWith('https://') || url.startsWith('http://'));
    Widget child = LayoutBuilder(
      builder: (context, c) {
        final dpr = MediaQuery.devicePixelRatioOf(context);
        final w = c.maxWidth.isFinite ? (c.maxWidth * dpr).round() : null;
        if (!ok) return _fallback(p);
        final override = debugImageOverride?.call(url);
        if (override != null) return Image(image: override, fit: fit, alignment: alignment, errorBuilder: (_, _, _) => _fallback(p));
        return CachedNetworkImage(
          imageUrl: url,
          fit: fit,
          alignment: alignment,
          memCacheWidth: w,
          fadeInDuration: Motion.normal,
          placeholder: (_, _) => const Shimmer(child: SkeletonBox(radius: 0)),
          errorWidget: (_, _, _) => _fallback(p),
        );
      },
    );
    child = ClipRRect(borderRadius: radius, child: background ? ColoredBox(color: p.surfaceHigh, child: child) : child);
    if (aspectRatio != null) child = AspectRatio(aspectRatio: aspectRatio!, child: child);
    return Semantics(image: true, label: semanticLabel, child: child);
  }

  Widget _fallback(AppPalette p) => DecoratedBox(
    decoration: BoxDecoration(gradient: LinearGradient(colors: [p.surfaceHigh, p.surfaceHighest])),
    child: Center(child: Icon(FLucideIcons.clapperboard, color: p.textMuted, size: 28)),
  );
}
