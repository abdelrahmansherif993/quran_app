import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show immutable;

import '../core/constants.dart';
import '../core/utils/arabic_utils.dart';
import '../data/models/surah_info.dart';
import '../data/models/verse_ref.dart';
import '../data/repositories/verse_search_repository.dart';
import '../providers/core_providers.dart';

/// Text typed in the index's search box. Forgotten when the index closes,
/// like the search box itself.
class SurahFilterViewModel extends Notifier<String> {
  @override
  String build() => '';
  void update(String query) => state = query;
}

final surahFilterProvider =
    NotifierProvider.autoDispose<SurahFilterViewModel, String>(
      SurahFilterViewModel.new,
    );

/// Surahs matching the filter by Arabic name or number.
final filteredSurahsProvider = Provider.autoDispose<List<SurahInfo>>((ref) {
  final query = ref.watch(surahFilterProvider);
  final repo = ref.watch(quranRepositoryProvider);
  final found = repo.surahs.where((s) => repo.surahMatches(s, query)).toList();
  // The surah of exactly this name comes first ("ق", "النور").
  final exact = found.where((s) => repo.isNameOf(s, query)).toList();
  return exact.isEmpty
      ? found
      : [...exact, ...found.where((s) => !exact.contains(s))];
});

/// Everything the search box finds, for one box that takes a word, a surah,
/// a page number, or a surah and a verse number.
@immutable
class SearchResults {
  const SearchResults({
    this.page,
    this.juz,
    this.verse,
    this.surahs = const [],
    this.verses = const [],
  });

  final int? page;
  final int? juz;

  /// "البقرة ٢٥٥" or "٢:٢٥٥".
  final VerseRef? verse;
  final List<SurahInfo> surahs;
  final List<VerseMatch> verses;

  bool get isEmpty =>
      page == null &&
      juz == null &&
      verse == null &&
      surahs.isEmpty &&
      verses.isEmpty;
}

final searchResultsProvider = Provider.autoDispose<SearchResults>((ref) {
  final typed = ref.watch(surahFilterProvider);
  final repo = ref.watch(quranRepositoryProvider);
  final query = ArabicUtils.toWesternDigits(ArabicUtils.searchKey(typed));

  int? upTo(int max, String? digits) {
    final n = int.tryParse(digits ?? '');
    return n != null && n >= 1 && n <= max ? n : null;
  }

  if (_juzQuery.firstMatch(query) case final m?) {
    return SearchResults(juz: upTo(AppConstants.totalJuz, m[1]));
  }
  if (int.tryParse(query) != null) {
    return SearchResults(
      page: upTo(AppConstants.totalPages, query),
      surahs: ref.watch(filteredSurahsProvider),
      juz: upTo(AppConstants.totalJuz, query),
    );
  }
  // "ص ٨٨" is page 88, and also verse 88 of the surah Sad.
  final page = upTo(AppConstants.totalPages, _pageQuery.firstMatch(query)?[1]);
  if (_verseQuery.firstMatch(query) case final m?) {
    final surah = repo.surahNamed(m[1]!);
    if (surah != null) {
      final number = upTo(surah.verseCount, m[2]);
      return SearchResults(
        page: page,
        verse: number == null ? null : VerseRef(surah.number, number),
        surahs: [surah],
      );
    }
  }
  if (_pageQuery.hasMatch(query)) return SearchResults(page: page);
  return SearchResults(
    surahs: ref.watch(filteredSurahsProvider),
    verses: ref.watch(verseSearchRepositoryProvider).search(typed),
  );
});

// Written as `ArabicUtils.searchKey` leaves them (ه for ة, no hamza).
final _pageQuery = RegExp(r'^(?:ال)?(?:صفحه|ص) ?(\d+)$');
final _juzQuery = RegExp(r'^(?:ال)?جز ?(\d+)$');
final _verseQuery = RegExp(r'^(.+?)(?: ?[:/،,-] ?| (?:ال)?ايه | )(\d+)$');
