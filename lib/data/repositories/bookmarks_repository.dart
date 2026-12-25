import '../../core/constants.dart';
import '../datasources/preferences_datasource.dart';

/// Persists bookmarked page numbers.
class BookmarksRepository {
  const BookmarksRepository(this._prefs);
  final PreferencesDataSource _prefs;

  List<int> load() =>
      _prefs.bookmarks
          .map(int.tryParse)
          .whereType<int>()
          .where((page) => page >= 1 && page <= AppConstants.totalPages)
          .toSet()
          .toList()
        ..sort();

  Future<void> save(List<int> pages) =>
      _prefs.setBookmarks(pages.map((p) => '$p').toList());
}
