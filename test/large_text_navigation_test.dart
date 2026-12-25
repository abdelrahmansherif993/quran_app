import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qcf_quran_lite/qcf_quran_lite.dart';
import 'package:quran_app/data/models/verse_ref.dart';
import 'package:quran_app/data/repositories/quran_repository.dart';
import 'package:quran_app/providers/core_providers.dart';
import 'package:quran_app/viewmodels/reader_view_model.dart';

import 'support/pump_app.dart';

int _surah(WidgetTester tester) => tester
    .widget<QuranSurahListView>(find.byType(QuranSurahListView))
    .surahNumber;

/// The verses on screen in large-text mode (0 is the surah's title).
List<int> _visible(WidgetTester tester) {
  final list = tester.widget<QuranSurahListView>(
    find.byType(QuranSurahListView),
  );
  return list.itemPositionsListener!.itemPositions.value
      .where((p) => p.itemTrailingEdge > 0 && p.itemLeadingEdge < 1)
      .map((p) => p.index)
      .toList()
    ..sort();
}

void main() {
  setUpAll(loadAppFonts);
  final quran = QuranRepository();
  const large = {'reader.mode': 'largeText', 'reader.lastPage': 1};

  testWidgets('the "next surah" button goes through all 114 surahs', (
    tester,
  ) async {
    await pumpQuranApp(tester, prefs: large);
    final wrong = <String>[];
    for (var n = 2; n <= 114; n++) {
      if (_surah(tester) != n - 1) break; // stuck
      await tester.tap(find.text('السورة التالية'));
      await tester.pumpAndSettle();
      if (_surah(tester) != n || !_visible(tester).contains(0)) {
        wrong.add('next to $n shows ${_surah(tester)} at ${_visible(tester)}');
      }
    }
    expect(wrong, isEmpty);
  });

  testWidgets('the "previous surah" button goes back through all of them', (
    tester,
  ) async {
    await pumpQuranApp(tester, prefs: {...large, 'reader.lastPage': 604});
    while (_surah(tester) < 114) {
      final before = _surah(tester);
      await tester.tap(find.text('السورة التالية'));
      await tester.pumpAndSettle();
      expect(_surah(tester), before + 1);
    }
    for (var n = 113; n >= 1; n--) {
      await tester.tap(find.text('السورة السابقة'));
      await tester.pumpAndSettle();
      expect(_surah(tester), n);
      expect(_visible(tester), contains(0), reason: 'surah $n');
    }
  });

  testWidgets('choosing a surah in the index opens that surah', (tester) async {
    await pumpQuranApp(tester, prefs: large);
    final wrong = <String>[];
    for (final s in quran.surahs) {
      await tester.tap(find.byTooltip('الفهرس'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '${s.number}');
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.fullName).last);
      await tester.pumpAndSettle();
      if (_surah(tester) != s.number || !_visible(tester).contains(0)) {
        wrong.add('${s.number} shows ${_surah(tester)} ${_visible(tester)}');
      }
    }
    expect(wrong, isEmpty);
  });

  testWidgets('a jump to any page shows the start of that page', (
    tester,
  ) async {
    final c = await pumpQuranApp(tester, prefs: large);
    final wrong = <int>[];
    for (var page = 1; page <= 604; page++) {
      c.read(readerViewModelProvider.notifier).goToPage(page);
      await tester.pumpAndSettle();
      final VerseRef first = quran.firstVerseOnPage(page);
      if (_surah(tester) != first.surah ||
          !_visible(tester).contains(first.verse) ||
          c.read(readerViewModelProvider).currentPage != page) {
        wrong.add(page);
      }
    }
    expect(wrong, isEmpty, reason: '${wrong.length} pages');
  });

  testWidgets('scrolling keeps the page, and reopening returns to the verse', (
    tester,
  ) async {
    final c = await pumpQuranApp(tester, prefs: large);
    c.read(readerViewModelProvider.notifier).goToSurah(5);
    await tester.pumpAndSettle();
    expect(c.read(readerViewModelProvider).currentPage, 106);
    await tester.drag(find.byType(QuranSurahListView), const Offset(0, -9000));
    await tester.pumpAndSettle();
    final at = c.read(readerViewModelProvider);
    expect(at.verse.surah, 5);
    expect(at.verse.verse, greaterThan(1));
    expect(at.currentPage, quran.pageOf(at.verse));
    expect(_visible(tester), contains(at.verse.verse));

    // Closed and opened again.
    final saved = c.read(sharedPreferencesProvider);
    final again = await pumpQuranApp(
      tester,
      prefs: {for (final k in saved.getKeys()) k: saved.get(k)!},
    );
    expect(again.read(readerViewModelProvider).verse, at.verse);
    expect(_surah(tester), 5);
    expect(_visible(tester), contains(at.verse.verse));
  });
}
