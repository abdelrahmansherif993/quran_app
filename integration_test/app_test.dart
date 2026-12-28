import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_app/app.dart';
import 'package:quran_app/core/services/word_audio_player.dart';
import 'package:quran_app/core/utils/arabic_utils.dart';
import 'package:quran_app/main.dart' as app;
import 'package:quran_app/data/models/reader_settings.dart';
import 'package:quran_app/providers/core_providers.dart';
import 'package:quran_app/viewmodels/reader_view_model.dart';
import 'package:quran_app/viewmodels/settings_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/support/word_spans.dart';

/// Runs the real app on a simulator / emulator and walks through the main
/// flows, saving a screenshot after each step.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final platform = Platform.operatingSystem; // ios / android
  var surfaceConverted = false;

  Future<void> shot(WidgetTester tester, String name) async {
    if (Platform.isAndroid && !surfaceConverted) {
      await binding.convertFlutterSurfaceToImage();
      surfaceConverted = true;
    }
    await tester.pumpAndSettle();
    await binding.takeScreenshot('$platform/$name');
  }

  Finder pageNumber(int page) => find.text(ArabicUtils.toArabicDigits(page));

  testWidgets('read, navigate, bookmark and change settings', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    app.main();
    // Wait for the Quran asset to load.
    for (var i = 0; i < 50 && find.byType(PageView).evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    await tester.pumpAndSettle();
    expect(find.byType(PageView), findsOneWidget);
    expect(find.text('سورة الفاتحة'), findsWidgets);
    await shot(tester, '01_al_fatiha');

    // Swipe to the next page (Arabic books turn right-to-left).
    await tester.fling(find.byType(PageView), const Offset(400, 0), 1500);
    await tester.pumpAndSettle();
    expect(pageNumber(2), findsWidgets);
    await shot(tester, '02_next_page');

    // Open the index and jump to Al-Kahf by searching for it.
    await tester.tap(find.byTooltip('الفهرس'));
    await tester.pumpAndSettle();
    await shot(tester, '03_index');
    await tester.enterText(find.byType(TextField), 'الكهف');
    await tester.pumpAndSettle();
    await tester.tap(find.text('سورة الكهف').first);
    await tester.pumpAndSettle();
    expect(pageNumber(293), findsWidgets);
    await shot(tester, '04_al_kahf');

    // Long-press a word, then open the verse actions and bookmark the page.
    await tester.pump(const Duration(seconds: 1)); // the keyboard closes
    await tester.pumpAndSettle();
    await tester.longPressAt(drawnWords(tester)[9].center);
    await tester.pumpAndSettle();
    expect(find.text('المعنى'), findsOneWidget); // the word screen
    await tester.tap(find.text('نسخ الآية أو حفظ علامة'));
    await tester.pumpAndSettle();
    expect(find.text('نسخ الآية'), findsOneWidget);
    await shot(tester, '05_verse_actions');
    await tester.tap(find.text('حفظ علامة على الصفحة'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('إزالة العلامة'), findsOneWidget);

    // Make the text bigger and switch to the night theme.
    await tester.tap(find.byTooltip('الإعدادات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('خط كبير'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 6; i++) {
      await tester.tap(find.text('تكبير'));
      await tester.pump();
    }
    await shot(tester, '06_settings_large_text');
    await tester.ensureVisible(find.text('ليلي'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ليلي'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('تم'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تم')); // close the sheet
    await tester.pumpAndSettle();
    await shot(tester, '07_large_text_night');

    // The bookmark shows up in the index.
    await tester.tap(find.byTooltip('الفهرس'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('العلامات'));
    await tester.pumpAndSettle();
    expect(find.textContaining('الكهف'), findsWidgets);
    await shot(tester, '08_bookmarks');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    Future<void> setting(String label) async {
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    // Older readers: high contrast, bigger words and buttons, mushaf pages.
    await tester.tap(find.byTooltip('الإعدادات'));
    await tester.pumpAndSettle();
    await setting('صفحات المصحف');
    await setting('تباين عالي');
    await setting('كبير جدًا');
    await shot(tester, '09_settings_high_contrast');
    await setting('تم');
    await shot(tester, '10_high_contrast_page');

    // Daily wird: pick 30 days (a juz a day), start reading.
    await tester.tap(find.byTooltip('وِردي اليومي'));
    await tester.pumpAndSettle();
    await shot(tester, '11_wird_choose');
    await tester.tap(find.textContaining('جزء كل يوم'));
    await tester.pumpAndSettle();
    expect(find.text('من صفحة ١\nإلى صفحة ٢١'), findsOneWidget);
    await shot(tester, '12_wird_today');
    await tester.tap(find.text('ابدأ القراءة'));
    await tester.pumpAndSettle();
    expect(find.text('ورد اليوم: صفحة ١ من ٢١'), findsOneWidget);
    await shot(tester, '13_wird_reading');

    // Long press on a word: its meaning, and how it is said.
    await tester.tap(find.byTooltip('الإعدادات'));
    await tester.pumpAndSettle();
    await setting('كريمي');
    await setting('كبير');
    await setting('تم');
    Future<void> wait(bool Function() done) async {
      for (var i = 0; i < 100 && !done(); i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pumpAndSettle();
    }

    final words = drawnWords(tester);
    expect(words.length, greaterThan(20));
    await tester.longPressAt(words[9].center);
    await tester.pumpAndSettle();
    expect(find.text('المعنى'), findsOneWidget);
    await shot(tester, '14_word_sheet');

    await tester.tap(find.text('المعنى'));
    await wait(
      () => find.byKey(const Key('word-meaning')).evaluate().isNotEmpty,
    );
    expect(find.byKey(const Key('word-meaning')), findsOneWidget);
    await tester.tap(find.text('معنى الآية كلها'));
    await wait(
      () => find.byKey(const Key('verse-meaning')).evaluate().isNotEmpty,
    );
    await shot(tester, '15_word_meaning');

    final container = ProviderScope.containerOf(
      tester.element(find.byType(QuranApp)),
    );
    final player =
        container.read(wordAudioPlayerProvider) as DeviceWordAudioPlayer;
    await tester.tap(find.text('النطق'));
    await wait(() => player.finishedPlays > 0);
    await shot(tester, '16_word_pronounced');
    expect(find.text('تعذّر تشغيل الصوت.'), findsNothing);
    expect(player.finishedPlays, 1, reason: 'the clip played to its end');
    expect(player.lastDuration, isNotNull);
    // ignore: avoid_print
    print('word clip played, decoder length: ${player.lastDuration}');
    await tester.tapAt(const Offset(20, 60)); // close the word screen
    await tester.pumpAndSettle();

    // Al-A'raf 46, where the mushaf's data lacks a letter-order mark.
    container.read(readerViewModelProvider.notifier).goToPage(156);
    await tester.pumpAndSettle();
    expect(pageNumber(156), findsWidgets);
    await tester.pump(const Duration(seconds: 1));
    await shot(tester, '17_page_156');
    container
        .read(settingsViewModelProvider.notifier)
        .setReadingMode(ReadingMode.largeText);
    await shot(tester, '18_large_text_page_156');

    // The index opens the surah asked for, at its first verse.
    await tester.tap(find.byTooltip('الفهرس'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'سورة الفلق');
    await tester.pumpAndSettle();
    // The surah in the list, not the same words in the search box.
    await tester.tap(find.widgetWithText(ListTile, 'سورة الفلق'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    final reader = container.read(readerViewModelProvider);
    expect((reader.verse.surah, reader.verse.verse), (113, 1));
    await tester.pump(const Duration(seconds: 1));
    await shot(tester, '19_large_text_al_falaq');

    // Search for a word, the way people type it, and open its verse.
    container
        .read(settingsViewModelProvider.notifier)
        .setReadingMode(ReadingMode.mushaf);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('بحث'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'الحي القيوم');
    await tester.pumpAndSettle();
    await shot(tester, '20_search_word');
    await tester.tap(find.textContaining('الآية ٢٥٥').first);
    await tester.pumpAndSettle();
    expect(container.read(readerViewModelProvider).currentPage, 42);
    await tester.pump(const Duration(seconds: 1)); // the keyboard closes
    await shot(tester, '21_search_opened');

    // The page number goes to any page.
    await tester.tap(find.byTooltip('الذهاب إلى صفحة'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '604');
    await tester.pumpAndSettle();
    await shot(tester, '22_go_to_page');
    await tester.ensureVisible(find.text('اذهب'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('اذهب'));
    await tester.pumpAndSettle();
    expect(container.read(readerViewModelProvider).currentPage, 604);
  });
}
