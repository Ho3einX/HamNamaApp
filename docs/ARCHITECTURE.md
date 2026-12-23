# معماری

Feature-first Clean Architecture با Riverpod 3، GoRouter، Dio، Forui.

```
lib/
  app/            app.dart، router (redirect بر اساس نشست + دعوت معلق)، theme (توکن‌ها، تم روشن/تیره)، localization
  core/
    config/       AppConfig (همه از --dart-define)
    errors/       AppFailure با پیام فارسی
    network/      ApiClient (رمزنگاری، refresh تک‌پرواز، re-key)، TransportSession، TokenStore، OfflineQueue
    realtime/     SocketClient (فریم‌های AES-GCM، seq، reconnect با backoff+jitter)
    security/     TransportCrypto (RSA-OAEP-SHA256، AES-256-GCM، HMAC)، DeviceSecurity (کانال native)
    storage/      SecureStore (Keystore/Keychain)، EncryptedCache (AES-GCM روی دیسک)، Preferences
    services/     providers، deep links، lifecycle، connectivity، installation id
    widgets/      دکمه‌ها، وضعیت‌ها (خالی/خطا/بارگذاری)، shimmer، تصویر، آواتار، سطوح
  features/<feature>/{data,domain,presentation}
```

## جریان داده

1. `TransportSession` کلید عمومی سرور را می‌گیرد، **پین** آن را بررسی می‌کند، کلید AES تصادفی را با RSA-OAEP می‌فرستد و `proof` (HMAC) را تأیید می‌کند.
2. `ApiClient` هر درخواست را در پاکت `{v,ts,n,d}` با AAD = `METHOD path|ts|n|kid` می‌بندد؛ GET/DELETE در هدر `X-Enc-Query`. پاسخ با AAD = `resp|n` باز می‌شود.
3. `verify-otp` / `refresh` کلید را به نشست حساب گره می‌زنند. در `TOKEN_EXPIRED` یک refresh تک‌پرواز انجام و درخواست تکرار می‌شود؛ در `ENC_KEY_EXPIRED` دست‌دهی تازه + refresh (bind دوباره).
4. `SocketClient` برای هر اتصال احراز تازه (`token + HMAC(ws|ts|nonce|kid)`) می‌سازد؛ پس از اتصال مجدد سرور snapshot کامل می‌فرستد و `RoomController`/`ChatController` داده را از نو بارگذاری می‌کنند (هیچ وضعیت قبلی معتبر فرض نمی‌شود).

## پخش هم‌زمان

- سرور مرجع است؛ کلاینت فقط snapshot را دنبال می‌کند (`SyncEngine`، تست‌شده):
  - |drift| ≤ ۱۵۰ms: کاری نمی‌کند
  - کمتر از ۱.۵s: سرعت را حداکثر ±۵٪ تغییر می‌دهد (بدون پرش)
  - بیشتر: seek (حداکثر یک بار در ۱.۲ ثانیه)
- `ClockSync` اختلاف ساعت را با کم‌تأخیرترین نمونه‌های `time:ping` تخمین می‌زند؛ شروع زمان‌بندی‌شده (`anchorAt` در آینده) برای همه در یک لحظه آغاز می‌شود.
- به‌روزرسانی با version کمتر رد می‌شود؛ فرمان‌ها با `baseVersion` ارسال و `STALE_STATE` با گرفتن snapshot تازه مدیریت می‌شود.
- پلیر زیر `GlobalKey` است؛ تمام‌صفحه/چرخش آن را از نو نمی‌سازد و تایپ در گفتگو فقط ویجت ورودی را rebuild می‌کند.

## چرا media_kit (libmpv) به‌جای ExoPlayer/AVPlayer

فایل‌های RubyBox عمدتاً MKV با HEVC/H.264، صدای AC3/DTS/AAC و زیرنویس داخلی SRT/ASS هستند. AVPlayer اصلاً MKV پخش نمی‌کند و ExoPlayer زیرنویس ASS و برخی کدک‌های صدا را ندارد؛ بنابراین لازمه‌اش remux/transcode سمت سرور برای هر کاربر بود که با تصمیم «پخش مستقیم از CDN بدون بار روی سرور» در تضاد است. libmpv با رمزگشایی سخت‌افزاری (MediaCodec / VideoToolbox) و درخواست‌های Range مستقیم از CDN همه این فرمت‌ها را پخش می‌کند و همه ترک‌های صدا/زیرنویس را در اختیار می‌گذارد.

## صف آفلاین

فقط عملیات ذاتاً idempotent (علاقه‌مندی، امتیاز) صف می‌شوند، با کلید ادغام، ترتیب FIFO، انقضای ۲۴ ساعته و backoff نمایی با jitter؛ روی دیسک رمزنگاری‌شده. ساخت اتاق، پیام، فرمان پخش و پرداخت هرگز صف نمی‌شوند (پیام ناموفق با وضعیت «ارسال نشد» و دکمه تلاش دوباره نمایش داده می‌شود).
