/// A failure the UI can show. [message] is always Persian and safe to display.
class AppFailure implements Exception {
  const AppFailure(this.code, this.message, {this.status, this.details, this.retryAfter});

  final String code;
  final String message;
  final int? status;
  final Map<String, dynamic>? details;
  final Duration? retryAfter;

  bool get isNetwork => code == 'NETWORK' || code == 'TIMEOUT';
  bool get isAuth => code == 'UNAUTHORIZED' || code == 'SESSION_REVOKED' || code == 'TOKEN_EXPIRED';
  bool get isEncryptionKey => code == 'ENC_KEY_EXPIRED' || code == 'ENC_INVALID';
  bool get isBanned => code == 'USER_BANNED' || code == 'IP_BANNED' || code == 'DEVICE_BANNED';
  bool get isRateLimited => code == 'RATE_LIMITED' || status == 429;
  bool get isFeatureLocked => code == 'FEATURE_LOCKED' || code == 'ROOM_QUOTA';

  static const network = AppFailure('NETWORK', 'اتصال اینترنت برقرار نیست. دوباره تلاش کنید.');
  static const timeout = AppFailure('TIMEOUT', 'پاسخی از سرور دریافت نشد. دوباره تلاش کنید.');
  static const unknown = AppFailure('UNKNOWN', 'خطای غیرمنتظره‌ای رخ داد.');
  static const security = AppFailure('SECURITY', 'ارتباط امن با سرور برقرار نشد.');
  static const invalidResponse = AppFailure('BAD_RESPONSE', 'پاسخ نامعتبر از سرور دریافت شد.');

  /// Persian fallback text for backend codes (the backend already sends Persian, this is only a fallback).
  static String messageFor(String code) => switch (code) {
    'OTP_INVALID' => 'کد واردشده صحیح نیست.',
    'OTP_EXPIRED' => 'کد منقضی شده است. کد جدید بگیرید.',
    'OTP_LOCKED' => 'به‌دلیل تلاش‌های ناموفق، کمی بعد دوباره تلاش کنید.',
    'OTP_COOLDOWN' => 'لطفاً پیش از درخواست کد جدید کمی صبر کنید.',
    'OTP_RESEND_LIMIT' => 'سقف ارسال مجدد کد برای این شبکه پر شده است.',
    'RATE_LIMITED' => 'تعداد درخواست‌ها زیاد است. کمی صبر کنید.',
    'ROOM_FULL' => 'ظرفیت اتاق تکمیل است.',
    'ROOM_NOT_FOUND' => 'اتاق پیدا نشد یا به پایان رسیده است.',
    'ROOM_BANNED' => 'شما از این اتاق اخراج شده‌اید.',
    'ROOM_ALREADY_MEMBER' => 'شما هم‌اکنون عضو یک اتاق هستید.',
    'ROOM_REQUEST_EXISTS' => 'درخواست شما قبلاً ثبت شده و منتظر تأیید است.',
    'FEATURE_LOCKED' => 'این امکان مخصوص اشتراک ویژه است.',
    'ROOM_QUOTA' => 'سهمیه ساخت اتاق این هفته شما تمام شده است.',
    'USER_BANNED' => 'حساب شما مسدود شده است.',
    'IP_BANNED' || 'DEVICE_BANNED' => 'دسترسی از این شبکه یا دستگاه مسدود شده است.',
    'UNAUTHORIZED' => 'نشست شما منقضی شده است. دوباره وارد شوید.',
    _ => 'خطایی رخ داد. دوباره تلاش کنید.',
  };

  @override
  String toString() => 'AppFailure($code, $status)';
}
