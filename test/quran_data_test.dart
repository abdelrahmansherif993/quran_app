import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/utils/arabic_utils.dart';
import 'package:quran_app/providers/core_providers.dart';
import 'package:quran_app/viewmodels/bookmarks_view_model.dart';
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

  test('loads the whole Quran: 114 surahs, 6236 verses, 604 pages', () async {
    final c = await _container();
    final quran = await c.read(quranDataProvider.future);
    expect(quran.surahs.length, 114);
    expect(quran.surahs.fold<int>(0, (n, s) => n + s.ayahCount), 6236);
    expect(quran.pages.length, 604);
    expect(quran.pages.every((p) => p.isNotEmpty), isTrue);
    expect(quran.juzStartPages.first, 1);
    expect(quran.ayahsOfPage(6).first.number, 30); // Al-Baqarah 30
    expect(quran.surahOfPage(604).number, 112);
    expect(quran.pageTitle(293), 'الإسراء • الكهف');
    expect(quran.pageTitle(6), 'سورة البقرة');
  });

  test('reader restores and saves the last page', () async {
    final c = await _container({'reader.lastPage': 50});
    expect(c.read(readerViewModelProvider).currentPage, 50);
    c.read(readerViewModelProvider.notifier).onPageChanged(51);
    final prefs = c.read(sharedPreferencesProvider);
    expect(prefs.getInt('reader.lastPage'), 51);
  });

  test('font size is clamped and bookmarks toggle', () async {
    final c = await _container();
    c.read(settingsViewModelProvider.notifier).setFontSize(999);
    expect(c.read(settingsViewModelProvider).fontSize, 50);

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
