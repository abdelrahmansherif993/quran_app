import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/core_providers.dart';

/// Holds the sorted list of bookmarked page numbers.
class BookmarksViewModel extends Notifier<List<int>> {
  @override
  List<int> build() => ref.read(bookmarksRepositoryProvider).load();

  bool isBookmarked(int page) => state.contains(page);

  void toggle(int page) {
    final next = [...state];
    next.contains(page) ? next.remove(page) : next.add(page);
    next.sort();
    state = next;
    ref.read(bookmarksRepositoryProvider).save(next);
  }

  void remove(int page) {
    if (!state.contains(page)) return;
    toggle(page);
  }
}

final bookmarksViewModelProvider =
    NotifierProvider<BookmarksViewModel, List<int>>(BookmarksViewModel.new);

/// Whether a given page is bookmarked.
final isPageBookmarkedProvider = Provider.family<bool, int>(
  (ref, page) => ref.watch(bookmarksViewModelProvider).contains(page),
);
