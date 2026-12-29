import 'package:qcf_quran_lite/qcf_quran_lite.dart' as qcf;

import '../../core/constants.dart';
import '../../core/utils/arabic_utils.dart';
import '../models/surah_info.dart';
import '../models/verse_ref.dart';

/// Quran text and metadata, all provided offline by the `qcf_quran_lite`
/// package (official King Fahd Complex QCF font, Madani 604-page layout).
class QuranRepository {
  QuranRepository() {
    _repairMushafText();
  }

  static bool _repaired = false;

  /// Repairs two slips of typing in the Complex's data, in the library's text
  /// and before anything is drawn from it. No letter or sign is changed.
  static void _repairMushafText() {
    if (_repaired) return;
    _repaired = true;
    // Words of the mushaf font start with a right-to-left mark. One word lacks
    // it, "كُلَّۢا" in Al-A'raf 46, and was drawn inside the word before it
    // ("يَعۡرِفُونَ").
    final bare = RegExp('(?<=^|\\s)[\uE000-\uF8FF]');
    // The space goes before the verse number. In three verses (12:11, 41:47,
    // 41:51) it is after it, and the library took the number for a word: drawn
    // in the text color, and nothing happened when it was tapped.
    final numberThenSpace = RegExp(' ?(\u200F?[\uE000-\uF8FF])\u00A0(\n?)\$');
    for (final verse in qcf.quran.cast<Map<String, Object>>()) {
      final text = verse['aya_text_othmanic']! as String;
      if (!bare.hasMatch(text) && !numberThenSpace.hasMatch(text)) continue;
      verse['aya_text_othmanic'] = text
          .replaceAllMapped(bare, (m) => '\u200F${m[0]}')
          .replaceFirstMapped(numberThenSpace, (m) => '\u00A0${m[1]}${m[2]}');
    }
  }

  /// Names the library spells with the wrong hamza.
  static const _surahNames = {
    14: 'إبراهيم',
    76: 'الإنسان',
    82: 'الانفطار',
    84: 'الانشقاق',
  };

  late final List<SurahInfo> surahs = List.unmodifiable([
    for (var n = 1; n <= AppConstants.totalSurahs; n++)
      SurahInfo(
        number: n,
        name: _surahNames[n] ?? qcf.getSurahNameArabic(n),
        // The library writes "Makkah", and "makkah" for Al-Jinn.
        isMeccan: qcf.getPlaceOfRevelation(n).toLowerCase() == 'makkah',
        verseCount: qcf.getVerseCount(n),
        startPage: qcf.getPageNumber(n, 1),
      ),
  ]);

  /// First page of each juz (index 0 = juz 1).
  late final List<int> juzStartPages = List.unmodifiable([
    for (var j = 0; j < AppConstants.totalJuz; j++)
      qcf.getPageNumber(
        qcf.quarters[j * 8]['surah']!,
        qcf.quarters[j * 8]['ayah']!,
      ),
  ]);

  SurahInfo surah(int number) => surahs[number - 1];

  int pageOf(VerseRef ref) => qcf.getPageNumber(ref.surah, ref.verse);

  bool contains(VerseRef ref) =>
      ref.surah >= 1 &&
      ref.surah <= surahs.length &&
      ref.verse >= 1 &&
      ref.verse <= surah(ref.surah).verseCount;

  /// The juz of [page]; where a new juz starts mid-page it is the new one,
  /// as in the juz list and the daily wird.
  int juzOfPage(int page) => juzStartPages.lastIndexWhere((p) => p <= page) + 1;

  /// The first verse printed on [page].
  VerseRef firstVerseOnPage(int page) {
    final first = qcf.getPageData(page).first as Map;
    return VerseRef(first['surah'] as int, first['start'] as int);
  }

  /// Every verse printed on [page], in order.
  List<VerseRef> versesOnPage(int page) => [
    for (final segment in qcf.getPageData(page).cast<Map>())
      for (var v = segment['start'] as int; v <= (segment['end'] as int); v++)
        VerseRef(segment['surah'] as int, v),
  ];

  /// What a screen reader says for a verse, with the surah's name before its
  /// first verse.
  String spokenVerse(VerseRef ref) =>
      '${ref.verse == 1 ? '${surah(ref.surah).fullName}. ' : ''}'
      '${verseText(ref)}. الآية ${ArabicUtils.toArabicDigits(ref.verse)}';

  /// Surahs that have verses on [page], in order.
  List<SurahInfo> surahsOnPage(int page) => [
    for (final segment in qcf.getPageData(page))
      surah((segment as Map)['surah'] as int),
  ];

  String firstSurahName(int page) => surahsOnPage(page).first.fullName;

  /// "سورة الكهف", or "الإسراء • الكهف" when a page holds two surahs.
  String pageTitle(int page) {
    final onPage = surahsOnPage(page);
    return onPage.length == 1
        ? onPage.first.fullName
        : onPage.map((s) => s.name).join(' • ');
  }

  /// Plain verse text. The library's text also has the verse number and the
  /// rub el hizb sign (۞), which are marks on the page and not words of the
  /// verse, so they are dropped here.
  ///
  /// This is the text for other apps, which draw it with the phone's own font.
  /// The library writes three tanween signs with letters that only the King
  /// Fahd Complex fonts draw as tanween (elsewhere "هُدٗى" gets an inverted
  /// damma), so they become the standard ones.
  /// Inside the app, draw a verse with [glyphText] instead.
  String verseText(VerseRef ref) =>
      uthmanicText(ref)
          .replaceAll('\u0657', '\u064B')
          .replaceAll('\u065E', '\u064C')
          .replaceAll('\u0656', '\u064D');

  /// [verseText] for the King Fahd Complex font, which the home screen widget
  /// uses: it keeps the mushaf's two shapes of each tanween apart.
  String uthmanicText(VerseRef ref) {
    final text = qcf
        .getVerse(ref.surah, ref.verse)
        .replaceAll(_layoutMarks, ' ')
        .replaceAll(_trailingNumber, '')
        // "كَلَّا" is written with a stretched kaf in 33 verses.
        .replaceAll('\u0643\u0640\u064E', '\u0643\u064E')
        .trim();
    // "ٱلۡمُصَۣيۡطِرُونَ" (52:37): the small seen goes below the sad, as on the
    // mushaf page. The library's text has it above.
    return ref == const VerseRef(52, 37)
        ? text.replaceAll('\u06DC', '\u06E3')
        : text;
  }

  /// The verse as the mushaf draws it, for `QuranTextStyles.hafsStyle`.
  String glyphText(VerseRef ref) => glyphWords(ref).join(' ');

  static final _layoutMarks = RegExp('[\n\u00A0۞]+');
  static final _trailingNumber = RegExp(
    r'[\s\u06DD]*[\u0660-\u0669\u06F0-\u06F9]+\s*$',
  );

  late final List<int> _firstVerseOfSurah = [
    for (
      var s = 0, sum = 0;
      s < surahs.length;
      sum += surahs[s].verseCount, s++
    )
      sum,
  ];

  /// The words of a verse as the mushaf draws them (one font glyph string
  /// per word, without the ayah-number ornament).
  List<String> glyphWords(VerseRef ref) {
    final verse =
        qcf.activeQuran[_firstVerseOfSurah[ref.surah - 1] + ref.verse - 1]
            as Map;
    assert(verse['sora'] == ref.surah && verse['aya_no'] == ref.verse);
    final words = verse['aya_text_othmanic']
        .toString()
        .replaceAll('\n', ' ')
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    return words..removeLast(); // the ayah-number ornament
  }

  /// Other names readers know a surah by.
  static const _otherNames = {
    9: ['براءة'],
    17: ['بني إسرائيل'],
    36: ['ياسين'],
    38: ['صاد'],
    40: ['المؤمن'],
    50: ['قاف'],
    67: ['تبارك'],
    68: ['نون'],
    76: ['الدهر'],
    78: ['عم'],
    111: ['تبت'],
  };

  static String _nameKey(String query) =>
      ArabicUtils.searchKey(query).replaceFirst(RegExp(r'^سوره(\s+|$)'), '');

  /// Matches a surah by its number (٣٦ or 36) or by any part of its name,
  /// with or without the word "سورة", marks, and exact letter forms.
  bool surahMatches(SurahInfo s, String query) {
    final q = _nameKey(query);
    if (q.isEmpty) return true;
    final number = int.tryParse(ArabicUtils.toWesternDigits(q));
    if (number != null) return s.number == number;
    return ArabicUtils.searchKey(s.name).contains(q) || isNameOf(s, query);
  }

  /// Whether [query] is the surah's whole name, with or without "ال".
  bool isNameOf(SurahInfo s, String query) {
    final q = _nameKey(query);
    return [
      s.name,
      ...?_otherNames[s.number],
    ].map(ArabicUtils.searchKey).any((name) => name == q || name == 'ال$q');
  }

  /// The one surah of this name or number, or null.
  SurahInfo? surahNamed(String query) {
    final q = _nameKey(query);
    if (q.isEmpty) return null;
    for (final s in surahs) {
      if (isNameOf(s, query)) return s;
    }
    final found = surahs.where((s) => surahMatches(s, query)).toList();
    return found.length == 1 ? found.single : null;
  }
}
