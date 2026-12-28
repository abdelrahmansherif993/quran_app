import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/surah_info.dart';
import '../providers/core_providers.dart';

/// Filter text typed in the surah index. Forgotten when the index closes,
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
  return repo.surahs.where((s) => repo.surahMatches(s, query)).toList();
});
