import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/arabic_utils.dart';
import '../data/models/surah.dart';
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

/// Surahs matching the filter by Arabic name, transliteration or number.
final filteredSurahsProvider = Provider<AsyncValue<List<Surah>>>((ref) {
  final query = ref.watch(surahFilterProvider).trim();
  return ref.watch(quranDataProvider).whenData((quran) {
    if (query.isEmpty) return quran.surahs;
    final normalized = ArabicUtils.normalize(query);
    final lower = query.toLowerCase();
    final number = int.tryParse(query);
    return quran.surahs
        .where(
          (s) =>
              s.number == number ||
              ArabicUtils.normalize(s.name).contains(normalized) ||
              s.transliteration.toLowerCase().contains(lower),
        )
        .toList();
  });
});
