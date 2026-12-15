# مصحف البِرّ — مصحف واضح وسهل لكبار السن

"البِرّ" من بِرّ الوالدين: مصحف بسيط تنزّله لأبوك وأمك وجدك وجدتك. خط واضح، وأزرار كبيرة، ومن غير إنترنت ولا إعلانات.

القرآن الكريم كامل: ١١٤ سورة في ٦٠٤ صفحة (مصحف المدينة).

## ليه مختلف

**صفر:**
- صفر إعلانات.
- صفر حسابات وتسجيل دخول.
- صفر بيانات بتتجمع.
- يشتغل من غير إنترنت أصلًا، ونسخة أندرويد مش بتطلب صلاحية الإنترنت.

**معمول لكبار السن من أول شاشة:**
- **الشاشة متطفيش** وانت بتقرأ (ومفعّلة لوحدها من البداية).
- **تكبير الأبلكيشن كله**، الكلام والأزرار والقوايم، مش القرآن بس: عادي، كبير، كبير جدًا.
- **وضع تباين عالي** لضعاف النظر: أبيض على أسود، وخط تقيل، وحدود واضحة.
- اختيارات كبيرة وواضحة، وزرار "تم" كبير يقفل الإعدادات.

**خط كبير بخط المصحف الأصلي:**
- وضع "خط كبير" بيكبّر الآيات بنفس خط مجمع الملك فهد. مش صورة متكبرة ومشوشة، ومش خط عادي.

**وِردي اليومي:**
- تختار تختم في ٧ أو ١٠ أو ١٥ أو ٣٠ (جزء كل يوم) أو ٦٠ يوم.
- يقولك "النهارده من صفحة كذا لصفحة كذا".
- زرار "ابدأ القراءة"، وشريط صغير وانت بتقرأ يقولك وصلت فين في ورد اليوم، و"تم" في آخر صفحة.
- يحسب التقدم وعدد الختمات، وفيه "تراجع" لو دوست غلط.

**باقي المزايا:**
- صفحات المصحف زي المطبوعة بالظبط، بخط مجمع الملك فهد، عن طريق مكتبة [qcf_quran_lite](https://pub.dev/packages/qcf_quran_lite).
- يفتح على آخر صفحة قريتها.
- أربع ألوان للصفحة: كريمي، أبيض، ليلي، تباين عالي.
- فهرس للسور والأجزاء، وعلامات لحفظ الصفحات.
- اضغط مطوّل على أي آية تنسخها أو تحفظ علامة على صفحتها.

نص صفحة المتجر في [`store/google_play_ar.md`](store/google_play_ar.md)، وسياسة الخصوصية في [`PRIVACY.md`](PRIVACY.md).

## الأيقونة

مصحف مفتوح بإطار مزخرف دهبي، وفوقه عدسة مكبّرة بتكبّر كلمة "ٱقْرَأْ"، على خلفية خضرا بباترن إسلامي خفيف.
المصدر في `assets/icon/app_icon_source.svg`، والمقاسات بتتولد بأمر `dart run flutter_launcher_icons`.

## Tech

- Flutter, **Riverpod 3** (Notifier / Provider), **MVVM**
- [qcf_quran_lite](https://pub.dev/packages/qcf_quran_lite) renders the Quran (QCF fonts, Madani layout, offline)
- `shared_preferences` for settings, last page, bookmarks and the daily wird
- `wakelock_plus` keeps the screen on while reading (no permission needed)

```
lib/
├── core/            # constants, theme (reader palettes), services (screen awake), Arabic helpers
├── data/
│   ├── models/      # SurahInfo, VerseRef, ReaderSettings, WirdPlan
│   ├── datasources/ # SharedPreferences
│   └── repositories/# Quran, settings, bookmarks, wird
├── providers/       # dependency injection (Riverpod providers)
├── viewmodels/      # Reader, Settings, Bookmarks, Index, Wird view models
└── views/           # reader (mushaf pages / large text), index, wird screens
```

## Run

```bash
flutter pub get
flutter run
flutter test
```

## Device tests

`.github/workflows/device-tests.yml` runs the app on an iOS Simulator and an Android Emulator
(GitHub Actions → Device tests → Run workflow) and pushes screenshots of each step to the
`screenshots-*` branches. The Android job also builds the release APKs, writes their sizes
and permissions to `apk_report.txt`, and fails if the release app asks for the INTERNET permission.

## Credits

- Quran text, fonts and page layout: [qcf_quran_lite](https://pub.dev/packages/qcf_quran_lite) (MIT), using the King Fahd Complex QCF fonts.
