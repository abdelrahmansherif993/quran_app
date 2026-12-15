import 'package:qcf_quran_lite/qcf_quran_lite.dart' as qcf;

import '../../core/constants.dart';
import '../models/surah_info.dart';
import '../models/verse_ref.dart';

/// Quran text and metadata, all provided offline by the `qcf_quran_lite`
/// package (official King Fahd Complex QCF font, Madani 604-page layout).
class QuranRepository {
  QuranRepository();

  late final List<SurahInfo> surahs = List.unmodifiable([
    for (var n = 1; n <= AppConstants.totalSurahs; n++)
      SurahInfo(
        number: n,
        name: qcf.getSurahNameArabic(n),
        isMeccan: qcf.getPlaceOfRevelation(n) == 'Makkah',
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

  int juzOfPage(int page) => qcf.getCurrentJuzNumberForPage(page);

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

  /// Plain verse text (the library's text ends with the verse number,
  /// which is dropped here so copied verses read cleanly).
  String verseText(VerseRef ref) => qcf
      .getVerse(ref.surah, ref.verse)
      .replaceAll('\n', ' ')
      .replaceAll(_trailingNumber, '')
      .trim();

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

  /// Matches surah names while ignoring diacritics and letter forms.
  bool surahMatches(SurahInfo s, String query) {
    final q = query.trim();
    if (q.isEmpty) return true;
    if (int.tryParse(q) == s.number) return true;
    return qcf
        .normalizeArabicSearchText(s.name)
        .contains(qcf.normalizeArabicSearchText(q));
  }
}
