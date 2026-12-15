import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/utils/arabic_utils.dart';
import 'package:quran_app/data/models/verse_ref.dart';
import 'package:quran_app/providers/core_providers.dart';
import 'package:quran_app/viewmodels/bookmarks_view_model.dart';
import 'package:quran_app/viewmodels/index_view_model.dart';
import 'package:quran_app/viewmodels/reader_view_model.dart';
import 'package:quran_app/viewmodels/settings_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProviderContainer> _container([
  Map<String, Object> values = const {},
]) async {
  SharedPreferences.setMockInitialValues(values);
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('repository exposes the whole Quran from the library', () async {
    final c = await _container();
    final repo = c.read(quranRepositoryProvider);
    expect(repo.surahs.length, 114);
    expect(repo.surahs.fold<int>(0, (n, s) => n + s.verseCount), 6236);
    expect(repo.surah(2).name, 'البقرة');
    expect(repo.surah(2).isMeccan, isFalse);
    expect(repo.juzStartPages.first, 1);
    expect(repo.juzStartPages.length, 30);
    expect(repo.firstVerseOnPage(6), const VerseRef(2, 30));
    expect(repo.pageOf(const VerseRef(2, 255)), 42);
    expect(repo.pageTitle(293), 'الإسراء • الكهف');
    expect(repo.pageTitle(6), 'سورة البقرة');
    expect(repo.verseText(const VerseRef(1, 1)), isNotEmpty);
    final v = repo.verseText(const VerseRef(2, 33));
    expect(v, endsWith('تَكۡتُمُونَ'));
    expect(RegExp(r'[٠-٩۰-۹]').hasMatch(v), isFalse);
  });

  test('surah filter ignores diacritics and matches numbers', () async {
    final c = await _container();
    c.read(surahFilterProvider.notifier).update('الكهف');
    expect(c.read(filteredSurahsProvider).single.number, 18);
    c.read(surahFilterProvider.notifier).update('36');
    expect(c.read(filteredSurahsProvider).single.name, 'يس');
  });

  test('reader restores and saves the last page', () async {
    final c = await _container({'reader.lastPage': 50});
    expect(c.read(readerViewModelProvider).currentPage, 50);
    c.read(readerViewModelProvider.notifier).onPageChanged(51);
    expect(c.read(sharedPreferencesProvider).getInt('reader.lastPage'), 51);
    c.read(readerViewModelProvider.notifier).goToSurah(18);
    expect(c.read(readerViewModelProvider).currentPage, 293);
  });

  test('font size is clamped and bookmarks toggle', () async {
    final c = await _container();
    c.read(settingsViewModelProvider.notifier).setFontSize(999);
    expect(c.read(settingsViewModelProvider).fontSize, 56);

    final bookmarks = c.read(bookmarksViewModelProvider.notifier);
    bookmarks.toggle(10);
    bookmarks.toggle(3);
    expect(c.read(bookmarksViewModelProvider), [3, 10]);
    bookmarks.toggle(10);
    expect(c.read(bookmarksViewModelProvider), [3]);
  });

  test('arabic digits', () {
    expect(ArabicUtils.toArabicDigits(286), '٢٨٦');
  });
}
