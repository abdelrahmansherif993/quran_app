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
