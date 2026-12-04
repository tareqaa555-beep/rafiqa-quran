# رفيقة القرآن — تطبيق Flutter

تطبيق أندرويد/iOS لمنصة «رفيقة القرآن» النسائية: تسميع تشاركي، حلقات المعلمات
المتطوعات، رفيقة قرآن، و«رفيقتي الذكية».

هذه النسخة **واجهة حقيقية موصولة بالخادم**: كل البيانات تُقرأ وتُكتب عبر واجهة
`backend/` (NestJS). الألوان والخطوط والزوايا مأخوذة من التصميم المعتمد في
`design/ui.html` (أخضر `#12513E`، ذهبي `#D9B44A`، ورقي `#F4F1EA`، ليلي `#0F1714`)،
والتطبيق عربي كامل من اليمين إلى اليسار في الوضعين النهاري والليلي.

## المتطلبات

- Flutter مستقر حديث (Dart ‎3.4 أو أحدث).
- Android SDK (لبناء APK)، أو Xcode لأجهزة iOS.

## التشغيل السريع

```bash
cd app
flutter pub get

# محاكي أندرويد على نفس الجهاز (الخادم على المنفذ 3000)
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api

# جهاز حقيقي على نفس الشبكة
flutter run --dart-define=API_BASE_URL=http://<IP-الخادم>:3000/api
```

العنوان الافتراضي إن لم تُمرَّر أي قيمة هو `http://localhost:3000/api`
(معرّف في `lib/core/api_client.dart` عبر `String.fromEnvironment`).

## بناء APK

```bash
chmod +x android/gradlew      # قد يلزم مرة واحدة بعد النسخ
cd app
flutter build apk --release --dart-define=API_BASE_URL=https://<عنوان-الخادم>/api
```

الملف الناتج: `build/app/outputs/flutter-apk/app-release.apk`.

ملاحظات البناء:
- `applicationId = com.rafiqa.quran`، و`minSdk = 23`، والاسم الظاهر «رفيقة القرآن».
- نسخة `release` موقّعة بمفتاح debug مؤقتاً حتى تُبنى وتُثبّت. للنشر النهائي أنشئي
  keystore وضعي بياناته ثم بدّلي `signingConfig` في `android/app/build.gradle`.
- شاشة البداية و«edge-to-edge» غير مضافة بقرار من المواصفات؛ `MainActivity` تستضيف
  `FlutterActivity` فقط.
- إن لم يوجد `android/gradlew` قابل للتنفيذ، شغّلي `chmod +x android/gradlew`.

## بنية المشروع

```
lib/
  main.dart                 تهيئة التطبيق، اللغة العربية، الثيم النهاري/الليلي
  theme/app_theme.dart      الألوان والخطوط والزوايا وحقول الإدخال المشتركة
  core/
    api_client.dart         كل نداءات الخادم + حفظ JWT في shared_preferences
    surahs.dart             أسماء السور الـ١١٤ وعدد آياتها
    formatting.dart         أرقام وتواريخ عربية («اليوم ٩:٠٠ م»)
    json.dart               قراءة حقول JSON بأمان
    ui.dart                 رسائل قصيرة («قريباً»)
  models/models.dart        الحساب، الطلب، الحلقة، العضو، الشارة، الملف
  state/app_state.dart      الجلسة، المظهر، تفضيلات الإشعارات (provider)
  screens/
    splash.dart             البداية واستعادة الجلسة
    login_phone.dart        إدخال رقم الجوال وإرسال الرمز
    login_otp.dart          إدخال رمز التحقق (إعادة إرسال بعد ٦٠ ثانية)
    home.dart               التحية، ورد اليوم، طلبات وحلقات، تنقّل سفلي
    requests_list.dart      الطلبات المتاحة مع تصفية
    create_request.dart     إنشاء طلب تسميع (اختيار السورة والآيات والموعد)
    request_details.dart    تفاصيل الطلب وقبوله
    halaqa_list.dart        حلقات القرآن والانضمام
    halaqa_room.dart        الغرفة: الأسماء، المقاعد، أدوات الجلسة
    ai_chat.dart            «رفيقتي الذكية»: فقاعات محادثة + زر صوت («قريباً»)
    profile.dart            الملف والإنجازات والعدادات
    settings.dart           المظهر والإشعارات والخصوصية والخروج
  widgets/                  primary_button، empty_state، section_title،
                            request_card، halaqa_card، plus app_card/chip/avatar,
                            loading_state، error_state
```

كل شاشة تتعامل مع ثلاث حالات: **تحميل** (`LoadingState`)، **فراغ**
(`EmptyState`) و**خطأ** (`ErrorState`) برسائل عربية واضحة وزر إعادة محاولة،
إضافة إلى السحب للتحديث أينما وُجدت قائمة.

## واجهات الخادم المستخدمة

| الدالة | المسار |
| --- | --- |
| `requestOtp(phone)` | `POST /auth/request-otp` |
| `verifyOtp(phone, code)` | `POST /auth/verify-otp` |
| `me(token)` | `GET /auth/me` |
| `profile(token)` | `GET /users/me` |
| `listRequests(token)` | `GET /requests` |
| `createRequest(...)` | `POST /requests` |
| `acceptRequest(id)` | `POST /requests/:id/accept` |
| `listHalaqat(token)` | `GET /halaqa` |
| `halaqaDetail(id)` | `GET /halaqa/:id` |
| `joinHalaqa(id)` | `POST /halaqa/:id/join` |
| `aiChat(token, text)` | `POST /ai/chat` |

المعامل `token` اختياري في كل الدوال لأن العميل يحفظ JWT في
`shared_preferences` ويضيفه تلقائياً إلى ترويسة `Authorization`.

## الحزم

- `http`، `provider`، `shared_preferences`، `intl`، `google_fonts`
  (Tajawal للمتن، El Messiri للعناوين والآيات).
- `flutter_localizations` حزمة Flutter الرسمية (ليست خارجية) لتكون منتقيات
  التاريخ/الوقت وقوائم النسخ عربية. و`intl: any` لأنها تثبّت نسخة `intl` خاصة بها.
- خطوط google_fonts تُنزَّل عند أول تشغيل ثم تُخزَّن مؤقتاً؛ أول تشغيل بلا إنترنت
  يعرض الخط الافتراضي فقط.

## ما لم يُنجز في هذه النسخة (بصراحة)

- **الاتصال الصوتي والمرئي** (LiveKit) غير موصول: أزرار الميكروفون والكاميرا ومشاركة
  الشاشة تُظهر «قريباً»، والخادم يعيد اسم غرفة ورمزاً مؤقتاً فقط
  (`POST /sessions/start`) ولم يُستخدم بعد.
- **زر الصوت في رفيقتي الذكية** يعرض «قريباً» — المحادثة نصية فقط الآن.
- **الإشعارات**: التفضيل يُحفظ في الجهاز، لكن إشعارات النظام (Push) لم تُضف.
- **التسميع المسجل** و**الرفيقة الثابتة** و**لوحة المعلمة**: لا توجد لها مسارات
  خادم بعد، فلم تُبنَ شاشاتها بدل تمثيل بيانات وهمية.
- **حذف الحساب** يعرض «قريباً» حتى يُضاف مساره في الخادم.
- لم تُضف اختبارات واجهة (لا `flutter test`) في هذه النسخة.
