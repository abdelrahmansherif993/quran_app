import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_app/app.dart';
import 'package:quran_app/core/utils/arabic_utils.dart';
import 'package:quran_app/providers/core_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('main user flow: read, index, bookmark, settings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const QuranApp(),
      ),
    );
    for (var i = 0; i < 50 && find.byType(PageView).evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
    Finder pageNumber(int p) => find.text(ArabicUtils.toArabicDigits(p));
    expect(find.text('سورة الفاتحة'), findsWidgets);
    await tester.fling(find.byType(PageView), const Offset(400, 0), 1500);
    await tester.pumpAndSettle();
    expect(pageNumber(2), findsWidgets);
    await tester.tap(find.byTooltip('الفهرس'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'الكهف');
    await tester.pumpAndSettle();
    await tester.tap(find.text('سورة الكهف').first);
    await tester.pumpAndSettle();
    expect(pageNumber(293), findsWidgets);
    await tester.tap(find.byTooltip('حفظ الصفحة'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('إزالة العلامة'), findsOneWidget);
    await tester.tap(find.byTooltip('الإعدادات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('خط كبير'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 6; i++) {
      await tester.tap(find.text('تكبير'));
      await tester.pump();
    }
    await tester.ensureVisible(find.text('ليلي'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ليلي'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('تم'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('تم')); // close the sheet
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('الفهرس'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('العلامات'));
    await tester.pumpAndSettle();
    expect(find.textContaining('الكهف'), findsWidgets);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byTooltip('وِردي اليومي'), findsOneWidget);
  });
}
