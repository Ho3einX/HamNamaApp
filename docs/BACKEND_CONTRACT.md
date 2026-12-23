# قرارداد بک‌اند (بررسی‌شده با کد HamNmaBackend)

همه پاسخ‌ها `{ok:true,data}` یا `{ok:false,error:{code,message,details?}}` و رمزنگاری‌شده‌اند.

| بخش | مسیرها |
|---|---|
| رمزنگاری | `GET /crypto/public-key`، `POST /crypto/handshake` (عمومی، بدون رمز) |
| احراز | `POST /auth/send-otp`، `/auth/resend-otp`، `/auth/verify-otp` (`device:{label,platform,appVersion}`)، `/auth/refresh`، `/auth/logout`، `GET /auth/me`، `POST /auth/complete-profile`، `GET/DELETE /auth/sessions` |
| کاربر | `GET /users/avatars/presets`، `PUT /users/me/avatar`، `GET /users/:id/avatar` |
| کاتالوگ | `GET /movies`، `/movies/search`، `/movies/categories`، `/movies/:id`، علاقه‌مندی، امتیاز، نظرات |
| رسانه | `GET /media/:id/source` (لینک امضاشده CDN)، `GET /media/:id/info` (ترک‌های واقعی با ffprobe) |
| اتاق | `POST /rooms`، `GET /rooms/me`، `POST /rooms/me/leave`، `POST /rooms/invite/preview`، `POST /rooms/join`، `GET/PATCH/DELETE /rooms/:id`، دعوت، درخواست‌ها، اعضا، اخراج، بی‌صدا، صف، پیام‌ها |
| اشتراک | `GET /subscriptions/plans|me|history`، `POST /subscriptions/purchase`، `GET /payments/methods|me`، `POST /payments/card-to-card` |

رویدادهای سوکت (`/rooms`): `time:ping`، `room:join|leave|sync_request|play|pause|restart|seek|skip_forward|skip_backward|rate|change_media|media_ended`، `player:status`، `playlist:add|remove|reorder`، `chat:send|delete` و رویدادهای سرور `room:snapshot|sync|playback_updated|media_changed|playlist_updated|join_request|join_accepted|join_rejected|member_joined|member_left|kicked|muted|unmuted|updated|expired`، `chat:message|message_deleted`.

## تفاوت‌ها با پرامپت و محدودیت‌های فعلی بک‌اند

- **اتاق عمومی وجود ندارد**: طبق تصمیم شما بک‌اند فقط اتاق خصوصی دارد؛ بنابراین بخش «اتاق‌های عمومی» خانه و انتخاب visibility حذف و به‌جای آن کارت «اتاق فعال من» و ورود با لینک دعوت گذاشته شد.
- **remux/استخراج زیرنویس سمت سرور** حذف شده (پخش مستقیم CDN). پلیر native ترک‌های داخلی را خودش می‌خواند؛ `GET /media/:id/info` ترک‌ها را از قبل نشان می‌دهد.
- **لینک CDN**: لینک امضاشده و کوتاه‌عمر فقط در حافظه نگه داشته و هرگز ذخیره/لاگ نمی‌شود؛ هنگام انقضا خودکار تازه می‌شود. CDN فقط `http` دارد؛ استثنای امنیت شبکه فقط برای `bazigah.xyz` تعریف شده.
- **اعلان push (FCM/APNs)**: بک‌اند ثبت توکن دستگاه و ارسال push ندارد؛ اعلان‌ها هنگام باز بودن اپ از سوکت نمایش داده می‌شوند. برای push باید endpoint ثبت توکن و ارسال FCM به بک‌اند اضافه شود.
- **Idempotency-Key** در بک‌اند پشتیبانی نمی‌شود؛ برای همین فقط عملیات ذاتاً تکرارپذیر صف آفلاین دارند و ساخت اتاق تکراری را خود بک‌اند (یک عضویت برای هر کاربر) جلوگیری می‌کند.
- **وضعیت آنلاین اعضا** فقط برای سازنده (از `room:sync.members`) موجود است.
- **فهرست بر اساس ژانر** endpoint ندارد؛ ژانر جستجو را باز می‌کند.
- **تاریخچه تماشا / ادامه تماشا** در بک‌اند نیست و نمایش داده نمی‌شود.
- **توکن دعوت** فقط هنگام ساخت برگردانده می‌شود؛ بعداً اپ با «ساخت لینک جدید» آن را می‌گیرد (لینک قبلی باطل می‌شود).
