# هم‌نما — اپلیکیشن Flutter

کلاینت موبایل (Android / iOS) پلتفرم تماشای گروهی هم‌نما، متصل به [HamNmaBackend](https://github.com/Ho3einX/HamNmaBackend).

## امکانات

- ورود با موبایل و کد پیامکی (شمارش معکوس، ارسال مجدد با سقف هر شبکه، پیام محدودیت نرخ)، بازیابی خودکار نشست
- تکمیل پروفایل: نام، آواتارهای آماده (۱۶ آواتار اختصاصی SVG) یا آپلود تصویر (روی سرور رمزنگاری می‌شود)
- خانه سینمایی: کاروسل ویژه با پارالاکس، ژانرها، ردیف‌های کاتالوگ RubyBox، کارت «اتاق فعال من»
- جستجو با debounce و لغو درخواست، دسته‌بندی‌ها، صفحه فیلم با Hero، نسخه‌ها/کیفیت‌ها/فصل‌ها، امتیاز، نظرات، علاقه‌مندی‌ها
- ساخت اتاق (همیشه خصوصی، حداکثر ۱۰ نفر)، لینک دعوت (کپی/اشتراک/باطل‌سازی)، App Links / Universal Links / `hamnama://`
- لابی: اعضا، درخواست‌های پیوستن (پذیرش/رد)، اخراج، بستن گفتگو، تغییر نام، ترک/بستن اتاق
- پلیر هم‌زمان (media_kit / libmpv با رمزگشایی سخت‌افزاری): MKV/HEVC/AAC/AC3، ترک صدا و زیرنویس داخلی، تنظیم ظاهر زیرنویس برای هر نفر، تمام‌صفحه/افقی، بازیابی خطا
- همگام‌سازی سرورمحور: ساعت سرور با `time:ping`، اصلاح drift با تغییر نرم سرعت، seek برای اختلاف زیاد، رد به‌روزرسانی‌های قدیمی بر اساس version
- گفتگو: پاسخ، حذف، مدیریت سازنده، صفحه‌بندی تاریخچه، نشانگر پیام جدید و خوانده‌نشده، وضعیت ارسال واقعی
- صف پخش با drag & drop، اشتراک‌ها (زرین‌پال و کارت‌به‌کارت)، سوابق پرداخت، نشست‌ها، تنظیمات، تم روشن/تیره/سیستم

## اسکرین‌شات‌ها

طراحی فعلی: مینیمال و بدون حاشیه (border)؛ سطح‌ها فقط با تُن رنگ و فاصله از هم جدا می‌شوند و فیلم‌ها به‌شکل بنر افقی با عنوان روی تصویر نمایش داده می‌شوند.

**منبع داده در این تصاویر — بک‌اند زنده نیست:** این تصاویر بدون اتصال به بک‌اند و با `test/screenshots/fixture_capture_test.dart` رندر شده‌اند. کاتالوگ فقط دو عنوانِ فیکسچرهای پاک‌سازی‌شدهٔ RubyBox در تست‌های خود HamNmaBackend است (همان خروجی `buildDetails` بک‌اند، در `test/screenshots/fixtures/catalog_details.json`) و تصویرها از آدرس پوستر همان فیکسچرها دریافت شده‌اند؛ برای همین در ردیف‌ها همین دو عنوان تکرار می‌شوند. کاربران، اتاق، گفتگو، نظرات، طرح‌ها و پرداخت‌ها دادهٔ نمایشی‌اند. کاتالوگ بک‌اند تصویر افقی (backdrop) جدا ندارد، پس بنرها از برش پوستر ساخته می‌شوند. تصویر داخل پلیر هم جایگزین است: libmpv داخل رندرر تست اجرا نمی‌شود، پس به‌جای فریم ویدیو، تصویر همان فیلم زیر کنترل‌های واقعی پلیر نمایش داده شده.

| اسپلش | معرفی | ورود |
|---|---|---|
| <img src="docs/screenshots/01_splash.png" width="240"> | <img src="docs/screenshots/02_onboarding.png" width="240"> | <img src="docs/screenshots/03_phone.png" width="240"> |
| کد تأیید | تکمیل پروفایل | خانه |
| <img src="docs/screenshots/04_otp.png" width="240"> | <img src="docs/screenshots/05_profile_setup.png" width="240"> | <img src="docs/screenshots/10_home.png" width="240"> |
| ردیف‌های خانه | خانه (روشن) | جستجو |
| <img src="docs/screenshots/11_home_rows.png" width="240"> | <img src="docs/screenshots/10_home_light.png" width="240"> | <img src="docs/screenshots/12_search.png" width="240"> |
| جستجو (روشن) | دسته‌بندی‌ها | علاقه‌مندی‌ها |
| <img src="docs/screenshots/12_search_light.png" width="240"> | <img src="docs/screenshots/15_categories.png" width="240"> | <img src="docs/screenshots/16_favorites.png" width="240"> |
| جزئیات فیلم | جزئیات فیلم (روشن) | نسخه‌ها و کیفیت‌ها |
| <img src="docs/screenshots/20_movie.png" width="240"> | <img src="docs/screenshots/20_movie_light.png" width="240"> | <img src="docs/screenshots/21_movie_versions.png" width="240"> |
| جزئیات سریال | | |
| <img src="docs/screenshots/23_series.png" width="240"> | | |
| نظرات | ساخت اتاق | لینک دعوت |
| <img src="docs/screenshots/22_comments.png" width="240"> | <img src="docs/screenshots/34_create_room.png" width="240"> | <img src="docs/screenshots/35_invite.png" width="240"> |
| اتاق من | اتاق من (روشن) | اتاق: گفتگو |
| <img src="docs/screenshots/13_rooms.png" width="240"> | <img src="docs/screenshots/13_rooms_light.png" width="240"> | <img src="docs/screenshots/30_room_chat.png" width="240"> |
| اتاق: گفتگو (روشن) | اتاق: اعضا و درخواست‌ها | اتاق: صف پخش |
| <img src="docs/screenshots/30_room_chat_light.png" width="240"> | <img src="docs/screenshots/31_room_members.png" width="240"> | <img src="docs/screenshots/32_room_playlist.png" width="240"> |
| اتاق: تنظیمات و دعوت | اشتراک‌ها | سوابق پرداخت |
| <img src="docs/screenshots/33_room_info.png" width="240"> | <img src="docs/screenshots/40_plans.png" width="240"> | <img src="docs/screenshots/41_payments.png" width="240"> |
| کارت‌به‌کارت | پروفایل | پروفایل (روشن) |
| <img src="docs/screenshots/42_card_to_card.png" width="240"> | <img src="docs/screenshots/14_profile.png" width="240"> | <img src="docs/screenshots/14_profile_light.png" width="240"> |
| تنظیمات | دستگاه‌ها و نشست‌ها | ویرایش پروفایل |
| <img src="docs/screenshots/50_settings.png" width="240"> | <img src="docs/screenshots/51_sessions.png" width="240"> | <img src="docs/screenshots/52_edit_profile.png" width="240"> |

بازتولید بدون بک‌اند (همین تصاویر): `NO_PROXY=127.0.0.1,localhost flutter test test/screenshots/fixture_capture_test.dart --dart-define=SHOTS=true`

بازتولید با بک‌اند واقعی (نیازمند HamNmaBackend در حال اجرا با کاتالوگ RubyBox): `flutter test test/screenshots/capture_test.dart --dart-define=SHOTS=true --dart-define=API_BASE_URL=... --dart-define=RSA_KEY_PINS=...`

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
| `DEEP_LINK_HOST` | دامنه لینک دعوت (پیش‌فرض `hamnama.ir`) |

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
