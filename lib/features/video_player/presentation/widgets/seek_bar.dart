import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/tokens.dart';

/// Timeline (always left-to-right like every video timeline) with buffered range and drag preview.
class SeekBar extends StatelessWidget {
  const SeekBar({
    super.key,
    required this.positionMs,
    required this.durationMs,
    required this.bufferedMs,
    required this.enabled,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final int positionMs;
  final int durationMs;
  final int bufferedMs;
  final bool enabled;
  final ValueChanged<int> onChanged;
  final ValueChanged<int> onChangeEnd;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final max = durationMs <= 0 ? 1.0 : durationMs.toDouble();
    return Directionality(
      textDirection: TextDirection.ltr,
      child: SliderTheme(
        data: SliderTheme.of(context).copyWith(
          trackHeight: 3.5,
          activeTrackColor: p.primary,
          inactiveTrackColor: Colors.white24,
          secondaryActiveTrackColor: Colors.white38,
          thumbColor: Colors.white,
          overlayColor: Colors.white.withValues(alpha: .16),
          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
          disabledActiveTrackColor: p.primary,
          disabledThumbColor: Colors.transparent,
          disabledSecondaryActiveTrackColor: Colors.white38,
        ),
        child: Semantics(
          label: 'نوار زمان',
          child: Slider(
            value: positionMs.clamp(0, max).toDouble(),
            secondaryTrackValue: bufferedMs.clamp(0, max).toDouble(),
            max: max,
            onChanged: enabled && durationMs > 0 ? (v) => onChanged(v.round()) : null,
            onChangeEnd: enabled && durationMs > 0 ? (v) => onChangeEnd(v.round()) : null,
          ),
        ),
      ),
    );
  }
}
