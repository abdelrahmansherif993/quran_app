import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_app/core/theme/reader_palette.dart';
import 'package:quran_app/viewmodels/wird_view_model.dart';

import 'support/pump_app.dart';
import 'support/word_spans.dart';

/// In every page colour, words stand out enough from what is behind them
/// (WCAG AA) and buttons are big enough for a finger.
void main() {
  setUpAll(loadAppFonts);

  for (final theme in ReaderThemeMode.values) {
    testWidgets('${theme.name}: readable words, big buttons', (tester) async {
      final semantics = tester.ensureSemantics();
      final c = await pumpQuranApp(
        tester,
        prefs: {
          'reader.theme': theme.name,
          'reader.bookmarks': ['293'],
        },
      );
      Future<void> check(String screen, {bool taps = true}) async {
        await expectLater(
          tester,
          meetsGuideline(textContrastGuideline),
          reason: '$screen: words too faint',
        );
        if (!taps) return;
        await expectLater(
          tester,
          meetsGuideline(androidTapTargetGuideline),
          reason: '$screen: button too small',
        );
      }

      Future<void> open(Finder f) async {
        await tester.tap(f);
        await settleWithAssets(tester);
      }

      Future<void> back() async {
        tester.state<NavigatorState>(find.byType(Navigator)).pop();
        await tester.pumpAndSettle();
      }

      await open(find.byTooltip('الإعدادات'));
      await check('settings');
      await back();
      await open(find.byTooltip('الذهاب إلى صفحة'));
      await check('go to page');
      await back();
      await open(find.byTooltip('الفهرس'));
      await check('surahs');
      await tester.enterText(find.byType(TextField), 'نور');
      await tester.pumpAndSettle();
      await check('search', taps: false);
      await open(find.byTooltip('مسح البحث'));
      await open(find.text('الأجزاء'));
      await check('juz');
      await open(find.text('العلامات'));
      await check('bookmarks');
      await back();
      await open(find.byTooltip('وِردي اليومي'));
      await check('wird plans');
      c.read(wirdViewModelProvider.notifier).start(30);
      await tester.pumpAndSettle();
      await check('wird today');
      await back();
      await tester.longPressAt(drawnWords(tester)[2].center);
      await settleWithAssets(tester);
      await open(find.text('المعنى'));
      await check('meaning', taps: false);
      semantics.dispose();
    });
  }
}
