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

**دوسة مطوّلة على أي كلمة:**
- تطلع الكلمة كبيرة، وتحتها زرارين كبار: **المعنى** و**النطق**.
- **المعنى**: معنى الكلمة بكلام بسيط، ولو حبيت "معنى الآية كلها". من مركز تفسير للدراسات القرآنية.
- **النطق**: تسمع الكلمة بصوت قارئ. الأصوات كلها جوه التطبيق، فبتشتغل من غير إنترنت.

**باقي المزايا:**
- صفحات المصحف زي المطبوعة بالظبط، بخط مجمع الملك فهد، عن طريق مكتبة [qcf_quran_lite](https://pub.dev/packages/qcf_quran_lite).
- يفتح على آخر صفحة قريتها.
- أربع ألوان للصفحة: كريمي، أبيض، ليلي، تباين عالي.
- **بحث في خانة واحدة**: اكتب كلمة (زي ما بتكتبها عادي، من غير تشكيل)، أو اسم سورة، أو رقم صفحة، أو "البقرة ٢٥٥". النتيجة بخط المصحف والكلمة متلوّنة، ودوسة تفتح مكانها.
- **اضغط على رقم الصفحة** فوق تروح لأي صفحة: تكتب الرقم أو تسحب الشريط.
- فهرس للسور والأجزاء بيفتح على مكانك، وعلامات لحفظ الصفحات.
- اضغط مطوّل على رقم الآية (أو من شاشة الكلمة) تنسخ الآية أو تحفظ علامة على صفحتها.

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

## Release

- **Android:** create an upload key once with `keytool`, keep it and its passwords somewhere safe, and
  write `android/key.properties` (never committed): `storeFile`, `storePassword`, `keyAlias`, `keyPassword`.
  Then `flutter build appbundle --release`. Without that file the build is signed with the debug key,
  which Google Play does not accept.
- **iOS:** needs an Apple Developer account. In Xcode, set the Team and the App Group
  `group.com.quran.reader.quranApp` for both Runner and MushafWidgetExtension.
- `test/release_review_test.dart` holds a fingerprint of the reviewed Quran text: if an update of
  `qcf_quran_lite` changes a letter, it fails.

## Credits

- Quran text, fonts and page layout: [qcf_quran_lite](https://pub.dev/packages/qcf_quran_lite) (MIT), using the King Fahd Complex QCF fonts.
- Word meanings (معاني الكلمات) and verse meanings (المختصر في تفسير القرآن الكريم):
  **Tafsir Center for Quranic Studies — مركز تفسير للدراسات القرآنية** (https://tafsir.net),
  from its Quran database, licensed [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)
  (see [tafsircenter/tafsir-mcp](https://github.com/tafsircenter/tafsir-mcp), `LICENSE-DATA`).
  Changes: text kept word for word; only the character encoding was normalised (Unicode NFKC)
  and slips of punctuation tidied; one entry that was only a typing slip (7:68, وَأَنَا) shows the verse's meaning instead,
  and where the mushaf prints two words as one (12:11, 41:47, 41:51) their two meanings are shown together.
- Word pronunciation: **"QuranHive Word-by-Word Audio Dataset — © QuranHive, licensed under CC BY 4.0"**,
  https://quranhive.com. To report a problem with a recording: qh@quranhive.com.
  Changes: re-encoded to 12 kbps mono Opus, one recording kept per distinct written word,
  and the dataset's `fixes/` recordings used where available.
- How the word data is built: [`tool/word_data/`](tool/word_data/) (`build_word_data.py`).
