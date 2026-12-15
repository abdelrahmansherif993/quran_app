import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/surah_info.dart';
import '../providers/core_providers.dart';

/// Filter text typed in the surah index.
class SurahFilterViewModel extends Notifier<String> {
  @override
  String build() => '';
  void update(String query) => state = query;
}

final surahFilterProvider = NotifierProvider<SurahFilterViewModel, String>(
  SurahFilterViewModel.new,
);

/// Surahs matching the filter by Arabic name or number.
final filteredSurahsProvider = Provider<List<SurahInfo>>((ref) {
  final query = ref.watch(surahFilterProvider);
  final repo = ref.watch(quranRepositoryProvider);
  return repo.surahs.where((s) => repo.surahMatches(s, query)).toList();
});
