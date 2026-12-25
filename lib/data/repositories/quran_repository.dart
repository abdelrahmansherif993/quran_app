import 'package:qcf_quran_lite/qcf_quran_lite.dart' as qcf;

import '../../core/constants.dart';
import '../../core/utils/arabic_utils.dart';
import '../models/surah_info.dart';
import '../models/verse_ref.dart';

/// Quran text and metadata, all provided offline by the `qcf_quran_lite`
/// package (official King Fahd Complex QCF font, Madani 604-page layout).
class QuranRepository {
  QuranRepository() {
    _keepLettersInOrder();
  }

  static bool _inOrder = false;

  /// Words of the mushaf font start with a right-to-left mark. One word in
  /// the Complex's data lacks it, "كُلَّۢا" in Al-A'raf 46, and was drawn
  /// inside the word before it ("يَعۡرِفُونَ"). Adds the missing mark to the
  /// library's text, before anything is drawn from it.
  static void _keepLettersInOrder() {
    if (_inOrder) return;
    _inOrder = true;
    final bare = RegExp('(?<=^|\\s)[\uE000-\uF8FF]');
    for (final verse in qcf.quran.cast<Map<String, Object>>()) {
      final text = verse['aya_text_othmanic']! as String;
      if (bare.hasMatch(text)) {
        verse['aya_text_othmanic'] = text.replaceAllMapped(
          bare,
          (m) => '\u200F${m[0]}',
        );
      }
    }
  }

  late final List<SurahInfo> surahs = List.unmodifiable([
    for (var n = 1; n <= AppConstants.totalSurahs; n++)
      SurahInfo(
        number: n,
        name: qcf.getSurahNameArabic(n),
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
  String verseText(VerseRef ref) => qcf
      .getVerse(ref.surah, ref.verse)
      .replaceAll(_layoutMarks, ' ')
      .replaceAll(_trailingNumber, '')
      .trim();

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

  /// Matches a surah by its number (٣٦ or 36) or by any part of its name,
  /// with or without the word "سورة", marks, and exact letter forms.
  bool surahMatches(SurahInfo s, String query) {
    final q = ArabicUtils.searchKey(query)
        .replaceFirst(RegExp(r'^سوره(\s+|$)'), '');
    if (q.isEmpty) return true;
    final number = int.tryParse(ArabicUtils.toWesternDigits(q));
    if (number != null) return s.number == number;
    return ArabicUtils.searchKey(s.name).contains(q);
  }
}
