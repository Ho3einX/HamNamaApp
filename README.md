# هم‌پرده — اپلیکیشن Flutter

کلاینت موبایل (Android / iOS) پلتفرم تماشای گروهی هم‌پرده، متصل به [HamNmaBackend](https://github.com/Ho3einX/HamNmaBackend).

## امکانات

- ورود با موبایل و کد پیامکی (شمارش معکوس، ارسال مجدد با سقف هر شبکه، پیام محدودیت نرخ)، بازیابی خودکار نشست
- تکمیل پروفایل: نام، آواتارهای آماده (۱۶ آواتار اختصاصی SVG) یا آپلود تصویر (روی سرور رمزنگاری می‌شود)
- خانه سینمایی: کاروسل ویژه با پارالاکس، ژانرها، ردیف‌های کاتالوگ RubyBox، کارت «اتاق فعال من»
- جستجو با debounce و لغو درخواست، دسته‌بندی‌ها، صفحه فیلم با Hero، نسخه‌ها/کیفیت‌ها/فصل‌ها، امتیاز، نظرات، علاقه‌مندی‌ها
- ساخت اتاق (همیشه خصوصی، حداکثر ۱۰ نفر)، لینک دعوت (کپی/اشتراک/باطل‌سازی)، App Links / Universal Links / `hampardeh://`
- لابی: اعضا، درخواست‌های پیوستن (پذیرش/رد)، اخراج، بستن گفتگو، تغییر نام، ترک/بستن اتاق
- پلیر هم‌زمان (media_kit / libmpv با رمزگشایی سخت‌افزاری): MKV/HEVC/AAC/AC3، ترک صدا و زیرنویس داخلی، تنظیم ظاهر زیرنویس برای هر نفر، تمام‌صفحه/افقی، بازیابی خطا
- همگام‌سازی سرورمحور: ساعت سرور با `time:ping`، اصلاح drift با تغییر نرم سرعت، seek برای اختلاف زیاد، رد به‌روزرسانی‌های قدیمی بر اساس version
- گفتگو: پاسخ، حذف، مدیریت سازنده، صفحه‌بندی تاریخچه، نشانگر پیام جدید و خوانده‌نشده، وضعیت ارسال واقعی
- صف پخش با drag & drop، اشتراک‌ها (زرین‌پال و کارت‌به‌کارت)، سوابق پرداخت، نشست‌ها، تنظیمات، تم روشن/تیره/سیستم

## اجرا

```bash
flutter pub get
cp config/dev.example.json config/dev.json   # مقادیر را تنظیم کنید
flutter run --dart-define-from-file=config/dev.json
```

| کلید | توضیح |
|---|---|
| `API_BASE_URL` | آدرس بک‌اند؛ در release فقط `https` |
| `RSA_KEY_PINS` | پین کلید RSA سرور (`sha256` خروجی `GET /crypto/public-key`)؛ در release الزامی؛ چند مقدار با کاما برای چرخش کلید |
| `TLS_PINS` | اختیاری: SHA-256 گواهی TLS (base64) |
| `DEEP_LINK_HOST` | دامنه لینک دعوت (پیش‌فرض `hampardeh.ir`) |

بیلد release:

```bash
flutter build apk --release --dart-define-from-file=config/prod.json --obfuscate --split-debug-info=build/symbols
flutter build ipa --release --dart-define-from-file=config/prod.json --obfuscate --split-debug-info=build/symbols
```

## تست

```bash
flutter analyze
flutter test test/unit test/widget                 # ۴۳ تست
HAMNMA_E2E_URL=http://127.0.0.1:3000 flutter test test/e2e   # ۶ تست روی بک‌اند واقعی
```

اگر پروکسی HTTP در محیط تنظیم است، `NO_PROXY=127.0.0.1,localhost` را ست کنید.

## مستندات

- [معماری](docs/ARCHITECTURE.md)
- [قرارداد بک‌اند و محدودیت‌ها](docs/BACKEND_CONTRACT.md)
- [امنیت کلاینت](docs/SECURITY.md)
- [انتشار، امضا و Deep Link](docs/RELEASE.md)
