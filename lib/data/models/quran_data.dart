import 'package:material_ui/material_ui.dart' show immutable;

import '../../core/constants.dart';
import 'ayah.dart';
import 'surah.dart';

/// The whole Quran, indexed by surah, page and juz.
@immutable
class QuranData {
  QuranData(this.surahs)
    : pages = _buildPages(surahs),
      juzStartPages = _buildJuzStarts(surahs);

  final List<Surah> surahs;

  /// `pages[i]` holds the verses of page `i + 1`.
  final List<List<Ayah>> pages;

  /// `juzStartPages[i]` is the first page of juz `i + 1`.
  final List<int> juzStartPages;

  Surah surah(int number) => surahs[number - 1];
  List<Ayah> ayahsOfPage(int page) => pages[page - 1];

  /// The surah shown on a page (the last one that starts on it or before it).
  Surah surahOfPage(int page) => surah(ayahsOfPage(page).first.surahNumber);
  int juzOfPage(int page) => ayahsOfPage(page).first.juz;

  /// Every surah that has verses on a page, in order (e.g. page 293 holds
  /// the end of Al-Isra and the start of Al-Kahf).
  List<Surah> surahsOfPage(int page) =>
      {for (final ayah in ayahsOfPage(page)) ayah.surahNumber}
          .map(surah)
          .toList();

  /// Label for a page: "سورة الكهف", or "الإسراء • الكهف" when several
  /// surahs share the page.
  String pageTitle(int page) {
    final surahs = surahsOfPage(page);
    return surahs.length == 1
        ? surahs.first.fullName
        : surahs.map((s) => s.name).join(' • ');
  }

  static List<List<Ayah>> _buildPages(List<Surah> surahs) {
    final pages = List.generate(AppConstants.totalPages, (_) => <Ayah>[]);
    for (final surah in surahs) {
      for (final ayah in surah.ayahs) {
        pages[ayah.page - 1].add(ayah);
      }
    }
    return pages;
  }

  static List<int> _buildJuzStarts(List<Surah> surahs) {
    final starts = List.filled(AppConstants.totalJuz, 0);
    for (final surah in surahs) {
      for (final ayah in surah.ayahs) {
        if (starts[ayah.juz - 1] == 0) starts[ayah.juz - 1] = ayah.page;
      }
    }
    return starts;
  }
}
