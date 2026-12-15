import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qcf_quran_lite/qcf_quran_lite.dart';
import 'package:quran_app/app.dart';
import 'package:quran_app/core/utils/arabic_utils.dart';
import 'package:quran_app/providers/core_providers.dart';
import 'package:quran_app/viewmodels/reader_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProviderContainer> _pumpApp(
  WidgetTester tester, [
  Map<String, Object> prefs = const {},
]) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(prefs);
  final sp = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(sp)],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const QuranApp()),
  );
  await tester.pumpAndSettle();
  return container;
}

/// A long press on a word opens the word screen; its last button leads to
/// the verse actions (copy / bookmark).
Future<void> _openVerseActions(WidgetTester tester, Offset at) async {
  await tester.longPressAt(at);
  await tester.pumpAndSettle();
  final more = find.text('نسخ الآية أو حفظ علامة');
  if (more.evaluate().isNotEmpty) {
    await tester.tap(more);
    await tester.pumpAndSettle();
  }
}

Finder _page(int p) => find.text(ArabicUtils.toArabicDigits(p));

void main() {
  testWidgets('opens at the last page read', (tester) async {
    await _pumpApp(tester, {'reader.lastPage': 42});
    expect(find.byType(QuranPageView), findsOneWidget);
    expect(_page(42), findsWidgets);
    expect(find.text('سورة البقرة'), findsOneWidget);
  });

  testWidgets('large-text mode: surah list, next/previous surah', (
    tester,
  ) async {
    final c = await _pumpApp(tester, {
      'reader.lastPage': 1,
      'reader.mode': 'largeText',
    });
    expect(find.byType(QuranSurahListView), findsOneWidget);
    expect(find.byType(QuranPageView), findsNothing);

    await tester.tap(find.text('السورة التالية'));
    await tester.pumpAndSettle();
    expect(c.read(readerViewModelProvider).currentPage, 2); // Al-Baqarah
    final list = tester.widget<QuranSurahListView>(
      find.byType(QuranSurahListView),
    );
    expect(list.surahNumber, 2);

    await _openVerseActions(
      tester,
      tester.getCenter(find.byType(QuranSurahListView)),
    );
    expect(find.text('نسخ الآية'), findsOneWidget);
    await tester.tapAt(const Offset(20, 120)); // close the sheet
    await tester.pumpAndSettle();

    await tester.tap(find.text('السورة السابقة'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<QuranSurahListView>(find.byType(QuranSurahListView))
          .surahNumber,
      1,
    );
  });

  testWidgets('switching modes keeps the page', (tester) async {
    final c = await _pumpApp(tester, {'reader.lastPage': 293});
    await tester.tap(find.byTooltip('الإعدادات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('خط كبير'));
    await tester.pumpAndSettle();
    // Page 293 starts with the end of Al-Isra.
    expect(
      tester
          .widget<QuranSurahListView>(find.byType(QuranSurahListView))
          .surahNumber,
      17,
    );
    await tester.tap(find.text('صفحات المصحف'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('تم'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تم'));
    await tester.pumpAndSettle();
    expect(find.byType(QuranPageView), findsOneWidget);
    expect(c.read(readerViewModelProvider).currentPage, 293);
  });

  testWidgets('index: jump by juz', (tester) async {
    final c = await _pumpApp(tester);
    await tester.tap(find.byTooltip('الفهرس'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الأجزاء'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الجزء ٢'));
    await tester.pumpAndSettle();
    expect(c.read(readerViewModelProvider).currentPage, 22);
    expect(_page(22), findsWidgets);
  });

  testWidgets('long-press on a verse opens copy / bookmark actions', (
    tester,
  ) async {
    await _pumpApp(tester, {'reader.lastPage': 6});
    final view = find.byType(QuranPageView);
    await _openVerseActions(tester, tester.getCenter(view));
    expect(find.text('نسخ الآية'), findsOneWidget);
    expect(find.textContaining('سورة البقرة - الآية'), findsOneWidget);

    await tester.tap(find.text('حفظ علامة على الصفحة'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('إزالة العلامة'), findsOneWidget);
  });
}
