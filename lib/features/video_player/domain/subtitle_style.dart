import 'dart:convert';

/// Per-user subtitle preferences. Stored only on this device; never sent to other participants.
class SubtitleStyle {
  const SubtitleStyle({this.visible = true, this.fontSize = 22, this.color = 0xFFFFFFFF, this.backgroundOpacity = .0, this.outline = true, this.bottomOffset = 36});

  final bool visible;
  final double fontSize;
  final int color;
  final double backgroundOpacity;
  final bool outline;

  /// Distance from the bottom of the video in logical pixels.
  final double bottomOffset;

  static const colors = [0xFFFFFFFF, 0xFFFFE27A, 0xFFB9F6CA, 0xFF9AD0FF, 0xFFFFB4A8];

  SubtitleStyle copyWith({bool? visible, double? fontSize, int? color, double? backgroundOpacity, bool? outline, double? bottomOffset}) => SubtitleStyle(
    visible: visible ?? this.visible,
    fontSize: fontSize ?? this.fontSize,
    color: color ?? this.color,
    backgroundOpacity: backgroundOpacity ?? this.backgroundOpacity,
    outline: outline ?? this.outline,
    bottomOffset: bottomOffset ?? this.bottomOffset,
  );

  String encode() => jsonEncode({'v': visible, 'f': fontSize, 'c': color, 'b': backgroundOpacity, 'o': outline, 'y': bottomOffset});

  static SubtitleStyle decode(String? s) {
    if (s == null) return const SubtitleStyle();
    try {
      final j = jsonDecode(s) as Map<String, dynamic>;
      return SubtitleStyle(
        visible: j['v'] as bool? ?? true,
        fontSize: ((j['f'] as num?) ?? 22).toDouble().clamp(14, 40),
        color: (j['c'] as num?)?.toInt() ?? 0xFFFFFFFF,
        backgroundOpacity: ((j['b'] as num?) ?? 0).toDouble().clamp(0, 1),
        outline: j['o'] as bool? ?? true,
        bottomOffset: ((j['y'] as num?) ?? 36).toDouble().clamp(0, 200),
      );
    } catch (_) {
      return const SubtitleStyle();
    }
  }
}
