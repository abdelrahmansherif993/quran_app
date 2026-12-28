import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qcf_quran_lite/qcf_quran_lite.dart';
import 'package:quran_app/data/models/verse_ref.dart';
import 'package:quran_app/providers/core_providers.dart';
import 'package:quran_app/viewmodels/reader_view_model.dart';
import 'package:quran_app/viewmodels/wird_view_model.dart';

import 'support/pump_app.dart';
import 'support/word_spans.dart';

/// Every screen on every size of phone and tablet, upright and sideways, at
/// the smallest and largest text: nothing may overflow or be cut off.
void main() {
  setUpAll(loadAppFonts);

  const screens = {
    'small or zoomed phone': Size(320, 568),
    'narrow Android phone': Size(360, 640),
    'iPhone SE': Size(375, 667),
    'iPhone': Size(390, 844),
    'big phone': Size(430, 932),
    'tablet': Size(820, 1180),
    'small phone sideways': Size(568, 320),
    'phone sideways': Size(844, 390),
    'tablet sideways': Size(1180, 820),
  };
  for (final MapEntry(key: name, value: size) in screens.entries) {
    for (final (uiScale, phoneScale) in const [
      ('normal', 1.0),
      ('extraLarge', 1.0),
      ('extraLarge', 2.0),
    ]) {
      for (final mode in const ['mushaf', 'largeText']) {
        testWidgets('$name, $uiScale x$phoneScale, $mode', (tester) async {
          tester.platformDispatcher.textScaleFactorTestValue = phoneScale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final problems = <String>[];
          final c = await pumpQuranApp(
            tester,
            size: size,
            prefs: {
              'reader.mode': mode,
              'reader.lastPage': 293,
              'app.uiScale': uiScale,
              'reader.fontSize': uiScale == 'extraLarge' ? 56.0 : 32.0,
              'reader.theme': 'highContrast',
              'reader.bookmarks': ['1', '293', '604'],
            },
          );
          // Read the word files now: they load outside the test's clock.
          const longVerse = VerseRef(2, 282);
          await tester.runAsync(() async {
            final words = c.read(wordInfoRepositoryProvider);
            await words.meaning(const WordRef(longVerse, 0));
            await words.verseMeaning(longVerse);
          });

          void check(String screen) {
            final error = tester.takeException();
            if (error != null) {
              problems.add('$screen: ${'$error'.split('\n').first}');
            }
            for (final p
                in tester.allRenderObjects.whereType<RenderParagraph>()) {
              if (hasLabelFont &&
                  p.attached &&
                  p.hasSize &&
                  p.didExceedMaxLines) {
                problems.add('$screen: cut "${p.text.toPlainText()}"');
              }
            }
          }

          Future<void> tap(Finder f) async {
            await tester.ensureVisible(f);
            await tester.pumpAndSettle();
            await tester.tap(f);
            await tester.pumpAndSettle();
          }

          Future<void> back() async {
            final nav = tester.state<NavigatorState>(find.byType(Navigator));
            nav.pop();
            await tester.pumpAndSettle();
          }

          check('reader');
          await tap(find.byTooltip('الإعدادات'));
          check('settings');
          final list = find.byType(Scrollable).last;
          await tester.drag(list, const Offset(0, -2000));
          await tester.pumpAndSettle();
          check('settings, end');
          expect(find.text('تم').hitTestable(), findsOneWidget);
          await back();

          await tap(find.byTooltip('الذهاب إلى صفحة'));
          check('go to page');
          expect(find.text('اذهب'), findsOneWidget);
          await back();

          await tap(find.byTooltip('الفهرس'));
          check('index');
          await tester.enterText(find.byType(TextField), 'المؤمنون');
          await tester.pumpAndSettle();
          check('index search');
          await tester.enterText(find.byType(TextField), 'الجنة');
          await tester.pumpAndSettle();
          check('word search');
          await tester.enterText(find.byType(TextField), '٣٠');
          await tester.pumpAndSettle();
          check('number search');
          await tester.enterText(find.byType(TextField), 'ظظظ');
          await tester.pumpAndSettle();
          check('nothing found');
          await tap(find.byTooltip('مسح البحث'));
          await tap(find.text('الأجزاء'));
          check('juz list');
          await tap(find.text('العلامات'));
          check('bookmarks');
          await back();

          await tap(find.byTooltip('وِردي اليومي'));
          check('wird plans');
          c.read(wirdViewModelProvider.notifier).start(30);
          await tester.pumpAndSettle();
          check('wird today');
          for (var day = 0; day < 15; day++) {
            c.read(wirdViewModelProvider.notifier).markTodayDone();
          }
          await tester.pumpAndSettle();
          check('wird half way');
          await back();
          // The last page of day 16, with the "done" button in the wird bar.
          c.read(readerViewModelProvider.notifier).goToPage(321);
          await tester.pumpAndSettle();
          expect(find.text('تم'), findsOneWidget);
          check('wird bar');
          for (var day = 0; day < 15; day++) {
            c.read(wirdViewModelProvider.notifier).markTodayDone();
          }
          await tap(find.byTooltip('وِردي اليومي'));
          check('wird finished');
          await back();

          c
              .read(readerViewModelProvider.notifier)
              .goToPage(c.read(quranRepositoryProvider).pageOf(longVerse));
          await tester.pumpAndSettle();
          await tester.longPressAt(drawnWords(tester)[2].center);
          await tester.pumpAndSettle();
          check('word');
          expect(find.text('المعنى'), findsOneWidget);
          await tester.tap(find.text('المعنى'));
          await settleWithAssets(tester);
          check('meaning');
          expect(find.byKey(const Key('word-meaning')), findsOneWidget);
          await tester.ensureVisible(find.text('معنى الآية كلها'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('معنى الآية كلها'));
          await settleWithAssets(tester);
          check('verse meaning');
          expect(find.byKey(const Key('verse-meaning')), findsOneWidget);
          await tap(find.text('نسخ الآية أو حفظ علامة'));
          check('verse actions');
          await tester.ensureVisible(find.text('نسخ الآية'));
          await tester.pumpAndSettle();
          expect(find.text('نسخ الآية').hitTestable(), findsOneWidget);
          await back();

          expect(problems, isEmpty, reason: problems.join('\n'));
          expect(
            find.byType(QuranPageView).evaluate().isEmpty,
            mode != 'mushaf',
          );
        });
      }
    }
  }
}
