import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens.dart';

/// Animated brand splash shown while the session is restored.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final scale = CurvedAnimation(parent: _c, curve: const Interval(0, .6, curve: Curves.easeOutBack));
    final fade = CurvedAnimation(parent: _c, curve: const Interval(0, .4, curve: Curves.easeOut));
    final title = CurvedAnimation(parent: _c, curve: const Interval(.4, 1, curve: Curves.easeOutCubic));
    return Scaffold(
      backgroundColor: p.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: _c,
            builder: (_, _) => DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  radius: .4 + .5 * _c.value,
                  colors: [p.primary.withValues(alpha: .28 * fade.value), p.background],
                ),
              ),
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ScaleTransition(
                  scale: Tween(begin: .6, end: 1.0).animate(scale),
                  child: FadeTransition(opacity: fade, child: SvgPicture.asset('assets/brand/mark.svg', width: 132, height: 132, semanticsLabel: 'هم‌پرده')),
                ),
                const SizedBox(height: Space.lg),
                FadeTransition(
                  opacity: title,
                  child: SlideTransition(
                    position: Tween(begin: const Offset(0, .4), end: Offset.zero).animate(title),
                    child: Column(
                      children: [
                        Text('هم‌پرده', style: context.text.displayMedium),
                        const SizedBox(height: Space.xxs),
                        Text('با هم ببینیم، هم‌زمان', style: context.text.bodyMedium?.copyWith(color: p.gold)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
