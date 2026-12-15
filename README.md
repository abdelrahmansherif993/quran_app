# المصحف — Quran Reader (Flutter)

تطبيق بسيط لقراءة القرآن الكريم كاملًا (١١٤ سورة، ٦٠٤ صفحة)، مصمم ليكون سهل الاستخدام لكبار السن.

- **يعمل بدون إنترنت**: نص المصحف والخط موجودين داخل التطبيق.
- **بدون إعلانات** وبدون أي تتبع.
- **خط عثماني واضح** (Amiri Quran) مع علامات آيات مزخرفة.
- **تكبير وتصغير الخط** بأزرار كبيرة، ويتم حفظ الحجم.
- **ثلاثة ألوان للصفحة**: كريمي، أبيض، ليلي.
- **يفتح على آخر صفحة** تمت قراءتها.
- **فهرس** للسور والأجزاء، و**علامات** لحفظ الصفحات.
- اضغط على أي آية لنسخها أو حفظ علامة على صفحتها.

## Tech

- Flutter, **Riverpod 3** (Notifier / FutureProvider), **MVVM**
- `shared_preferences` for settings, last page and bookmarks

```
lib/
├── core/            # constants, theme (reader palettes), Arabic helpers
├── data/
│   ├── models/      # Surah, Ayah, QuranData, ReaderSettings
│   ├── datasources/ # bundled JSON asset, SharedPreferences
│   └── repositories/# Quran, settings, bookmarks
├── providers/       # dependency injection (Riverpod providers)
├── viewmodels/      # Reader, Settings, Bookmarks, Index view models
└── views/           # reader (mushaf pages) + index screens
```

## Run

```bash
flutter pub get
flutter run
flutter test
```

## Data & font credits

- Quran text (Uthmani, Hafs) from [Tanzil](https://tanzil.net) via [quran-json](https://github.com/risan/quran-json) (CC BY-SA 4.0).
- Page / juz boundaries (Madani 604-page mushaf) from [quran-meta](https://www.npmjs.com/package/quran-meta).
- [Amiri Quran](https://github.com/aliftype/amiri) font — SIL Open Font License.
