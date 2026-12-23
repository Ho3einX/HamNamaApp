import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';

/// Lightweight shimmer: one shared animation, a gradient shader, no extra package.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});
  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) => ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (rect) => LinearGradient(
          colors: [p.shimmerBase, p.shimmerHighlight, p.shimmerBase],
          stops: const [.25, .5, .75],
          begin: Alignment(-1.5 + 3 * _c.value, -.3),
          end: Alignment(-.5 + 3 * _c.value, .3),
        ).createShader(rect),
        child: child,
      ),
    );
  }
}

class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.width, this.height, this.radius = Radii.md});
  final double? width;
  final double? height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(color: context.palette.shimmerBase, borderRadius: BorderRadius.circular(radius)),
  );
}
