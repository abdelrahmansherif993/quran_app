import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_app/core/utils/arabic_utils.dart';
import 'package:quran_app/main.dart' as app;
import 'package:shared_preferences/shared_preferences.dart';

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

    // Long-press a verse: copy / bookmark actions, then bookmark the page.
    await tester.longPressAt(tester.getCenter(find.byType(PageView).first));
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
    await tester.tap(find.text('ليلي'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(20, 120)); // close the sheet
    await tester.pumpAndSettle();
    await shot(tester, '07_large_text_night');

    // The bookmark shows up in the index.
    await tester.tap(find.byTooltip('الفهرس'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('العلامات'));
    await tester.pumpAndSettle();
    expect(find.textContaining('الكهف'), findsWidgets);
    await shot(tester, '08_bookmarks');
  });
}
