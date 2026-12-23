# انتشار

## Android
1. کلید امضا بسازید و `android/key.properties` (در git نیست):
```
storeFile=/abs/path/upload.jks
storePassword=...
keyAlias=upload
keyPassword=...
expectedSignatureSha256=<SHA-256 گواهی امضا، بدون دونقطه>
```
`expectedSignatureSha256` را از `keytool -list -v -keystore upload.jks` بگیرید (اگر از Play App Signing استفاده می‌کنید، SHA-256 «App signing key» کنسول Play).
2. دامنه لینک دعوت: `flutter build apk -PDEEP_LINK_HOST=hampardeh.ir ...` (پیش‌فرض همین است).
3. فایل `docs/well-known/assetlinks.json` را با SHA-256 کلید امضا در `https://hampardeh.ir/.well-known/assetlinks.json` منتشر کنید.

## iOS
1. Team و Bundle ID (`ir.hampardeh.hampardeh`) را در Xcode تنظیم کنید؛ قابلیت Associated Domains (فایل `Runner.entitlements`) فعال است.
2. `docs/well-known/apple-app-site-association` را با Team ID در `https://hampardeh.ir/.well-known/apple-app-site-association` (بدون پسوند، `application/json`) منتشر کنید.

## دامنه دعوت
صفحه `https://hampardeh.ir/room/<token>` اگر اپ نصب نباشد باید صفحه دانلود نمایش دهد (روی سرور وب).

## آیکون‌ها
`python3 tool/gen_assets.py && python3 tool/gen_icons.py` (نیازمند `cairosvg`) همه آیکون‌ها را از SVG برداری می‌سازد.
