# المصحف — Quran Reader (Flutter)

تطبيق بسيط لقراءة القرآن الكريم كاملًا (١١٤ سورة، ٦٠٤ صفحة)، مصمم ليكون سهل الاستخدام لكبار السن.

- **يعمل بدون إنترنت**: نص المصحف والخط موجودين داخل التطبيق.
- **بدون إعلانات** وبدون أي تتبع.
- **صفحات المصحف كما هي مطبوعة** (مصحف المدينة، ٦٠٤ صفحة) بخط مجمع الملك فهد، عن طريق مكتبة [qcf_quran_lite](https://pub.dev/packages/qcf_quran_lite).
- **وضع "خط كبير"** لقراءة السورة بخط كبير يمكن تكبيره.
- **تكبير وتصغير الخط** بأزرار كبيرة (في وضع الخط الكبير)، ويتم حفظ الحجم.
- **ثلاثة ألوان للصفحة**: كريمي، أبيض، ليلي.
- **يفتح على آخر صفحة** تمت قراءتها.
- **فهرس** للسور والأجزاء، و**علامات** لحفظ الصفحات.
- اضغط مطولًا على أي آية (أو على رقمها) لنسخها أو حفظ علامة على صفحتها.

## Tech

- Flutter, **Riverpod 3** (Notifier / FutureProvider), **MVVM**
- [qcf_quran_lite](https://pub.dev/packages/qcf_quran_lite) renders the Quran (QCF fonts, Madani layout, offline)
- `shared_preferences` for settings, last page and bookmarks

```
lib/
├── core/            # constants, theme (reader palettes), Arabic helpers
├── data/
│   ├── models/      # SurahInfo, VerseRef, ReaderSettings
│   ├── datasources/ # SharedPreferences
│   └── repositories/# Quran, settings, bookmarks
├── providers/       # dependency injection (Riverpod providers)
├── viewmodels/      # Reader, Settings, Bookmarks, Index view models
└── views/           # reader (mushaf pages / large text) + index screens
```

## Run

```bash
flutter pub get
flutter run
flutter test
```

## Credits

- Quran text, fonts and page layout: [qcf_quran_lite](https://pub.dev/packages/qcf_quran_lite) (MIT), using the King Fahd Complex QCF fonts.

## Device tests

`.github/workflows/device-tests.yml` runs the app on an iOS Simulator and an Android Emulator
(GitHub Actions → Device tests → Run workflow) and uploads screenshots of each step.
