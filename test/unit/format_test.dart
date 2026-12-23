import 'package:flutter_test/flutter_test.dart';
import 'package:hampardeh/core/utils/format.dart';
import 'package:hampardeh/features/video_player/domain/subtitle_style.dart';

void main() {
  test('phone normalisation accepts common Iranian formats and Persian digits', () {
    expect(Fa.normalizePhone('09121234567'), '09121234567');
    expect(Fa.normalizePhone('+989121234567'), '09121234567');
    expect(Fa.normalizePhone('00989121234567'), '09121234567');
    expect(Fa.normalizePhone('9121234567'), '09121234567');
    expect(Fa.normalizePhone('۰۹۱۲ ۱۲۳ ۴۵۶۷'), '09121234567');
    expect(Fa.normalizePhone('0212345678'), isNull);
    expect(Fa.normalizePhone('0912'), isNull);
  });

  test('digits, money and durations are Persian', () {
    expect(Fa.digits(2026), '۲۰۲۶');
    expect(Fa.toAscii('۱۲۳٤٥'), '12345');
    expect(Fa.money(1250000), '۱٬۲۵۰٬۰۰۰ تومان');
    expect(Fa.duration(const Duration(minutes: 5, seconds: 7)), '۰۵:۰۷');
    expect(Fa.duration(const Duration(hours: 1, minutes: 2, seconds: 3), persian: false), '1:02:03');
  });

  test('subtitle preferences persist per device and survive bad input', () {
    const s = SubtitleStyle(fontSize: 30, color: 0xFFFFE27A, backgroundOpacity: .4, outline: false, bottomOffset: 60, visible: false);
    final d = SubtitleStyle.decode(s.encode());
    expect(d.fontSize, 30);
    expect(d.color, 0xFFFFE27A);
    expect(d.visible, isFalse);
    expect(SubtitleStyle.decode('{bad json').fontSize, 22);
    expect(SubtitleStyle.decode('{"f": 999}').fontSize, 40); // clamped
  });
}
