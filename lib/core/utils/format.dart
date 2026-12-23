import 'package:shamsi_date/shamsi_date.dart';

/// Persian formatting helpers.
abstract final class Fa {
  static const _fa = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];

  static String digits(Object? v) {
    final s = v?.toString() ?? '';
    final b = StringBuffer();
    for (final c in s.codeUnits) {
      b.write(c >= 48 && c <= 57 ? _fa[c - 48] : String.fromCharCode(c));
    }
    return b.toString();
  }

  /// Converts Persian/Arabic-Indic digits to ASCII (for phone/OTP input).
  static String toAscii(String s) {
    final b = StringBuffer();
    for (final c in s.runes) {
      if (c >= 0x06F0 && c <= 0x06F9) {
        b.writeCharCode(c - 0x06F0 + 48);
      } else if (c >= 0x0660 && c <= 0x0669) {
        b.writeCharCode(c - 0x0660 + 48);
      } else {
        b.writeCharCode(c);
      }
    }
    return b.toString();
  }

  static String money(int toman) {
    final s = toman.toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write('٬');
      b.write(s[i]);
    }
    return '${digits(b.toString())} تومان';
  }

  /// 1:02:03 / 02:03
  static String duration(Duration d, {bool persian = true}) {
    final h = d.inHours, m = d.inMinutes.remainder(60), s = d.inSeconds.remainder(60);
    String two(int n) => n.toString().padLeft(2, '0');
    final out = h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
    return persian ? digits(out) : out;
  }

  static String date(DateTime? d) {
    if (d == null) return '—';
    final j = Jalali.fromDateTime(d);
    final f = j.formatter;
    return digits('${f.d} ${f.mN} ${f.yyyy}');
  }

  static String time(DateTime d) => digits('${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}');

  static String relative(DateTime? d) {
    if (d == null) return '';
    final diff = DateTime.now().difference(d);
    if (diff.inSeconds < 60) return 'همین حالا';
    if (diff.inMinutes < 60) return '${digits(diff.inMinutes)} دقیقه پیش';
    if (diff.inHours < 24) return '${digits(diff.inHours)} ساعت پیش';
    if (diff.inDays < 7) return '${digits(diff.inDays)} روز پیش';
    return date(d);
  }

  /// Iranian mobile: 09xxxxxxxxx (accepts +98 / 0098 / 98 and Persian digits).
  static String? normalizePhone(String input) {
    var p = toAscii(input).replaceAll(RegExp(r'[\s\-()]'), '');
    if (p.startsWith('+98')) p = '0${p.substring(3)}';
    if (p.startsWith('0098')) p = '0${p.substring(4)}';
    if (p.startsWith('98') && p.length == 12) p = '0${p.substring(2)}';
    if (p.length == 10 && p.startsWith('9')) p = '0$p';
    return RegExp(r'^09\d{9}$').hasMatch(p) ? p : null;
  }
}
