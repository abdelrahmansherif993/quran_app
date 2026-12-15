import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qcf_quran_lite/qcf_quran_lite.dart';
import 'package:quran_app/app.dart';
import 'package:quran_app/core/services/screen_awake.dart';
import 'package:quran_app/core/theme/reader_palette.dart';
import 'package:quran_app/data/models/reader_settings.dart';
import 'package:quran_app/data/models/wird_plan.dart';
import 'package:quran_app/providers/core_providers.dart';
import 'package:quran_app/viewmodels/reader_view_model.dart';
import 'package:quran_app/viewmodels/settings_view_model.dart';
import 'package:quran_app/viewmodels/wird_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAwake implements ScreenAwake {
  final calls = <bool>[];
  @override
  Future<void> set({required bool on}) async => calls.add(on);
}

Future<ProviderContainer> _container([
  Map<String, Object> prefs = const {},
  _FakeAwake? awake,
]) async {
  SharedPreferences.setMockInitialValues(prefs);
  final sp = await SharedPreferences.getInstance();
  final c = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(sp),
      screenAwakeProvider.overrideWithValue(awake ?? _FakeAwake()),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

Future<ProviderContainer> _pumpApp(
  WidgetTester tester, [
  Map<String, Object> prefs = const {},
]) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final c = await _container(prefs);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: c, child: const QuranApp()),
  );
  await tester.pumpAndSettle();
  return c;
}

Future<void> _openSettingsAndTap(WidgetTester tester, String label) async {
  await tester.tap(find.byTooltip('الإعدادات'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('تم'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('تم'));
  await tester.pumpAndSettle();
}

void main() {
  group('wird plan portions', () {
    final juz = <int>[];
    setUpAll(() async {
      final c = await _container();
      juz.addAll(c.read(quranRepositoryProvider).juzStartPages);
    });

    test('30 days = one juz a day', () {
      const plan = WirdPlan(days: 30);
      final d1 = plan.portion(1, juz);
      expect((d1.fromPage, d1.toPage), (1, 21));
      final d2 = plan.portion(2, juz);
      expect((d2.fromPage, d2.toPage), (22, 41));
      expect(plan.portion(30, juz).toPage, 604);
    });

    test('every plan covers all 604 pages with no gaps', () {
      for (final days in WirdPlan.choices) {
        final plan = WirdPlan(days: days);
        var next = 1;
        for (var d = 1; d <= days; d++) {
          final p = plan.portion(d, juz);
          expect(p.fromPage, next, reason: '$days days, day $d');
          expect(p.toPage, greaterThanOrEqualTo(p.fromPage));
          next = p.toPage + 1;
        }
        expect(next, 605, reason: '$days days');
      }
    });
  });

  test('wird: start, done, undo, khatma, saved', () async {
    final c = await _container();
    final vm = c.read(wirdViewModelProvider.notifier);
    expect(c.read(wirdViewModelProvider), isNull);
    vm.start(7);
    expect(c.read(wirdTodayProvider)!.fromPage, 1);
    vm.markTodayDone();
    expect(c.read(wirdViewModelProvider)!.today, 2);
    vm.undo();
    expect(c.read(wirdViewModelProvider)!.done, 0);
    for (var i = 0; i < 7; i++) {
      vm.markTodayDone();
    }
    final plan = c.read(wirdViewModelProvider)!;
    expect(plan.isFinished, isTrue);
    expect(plan.khatmas, 1);
    expect(c.read(wirdTodayProvider), isNull);
    // Saved across restarts.
    await pumpEventQueue();
    final again = c.read(wirdRepositoryProvider).load()!;
    expect((again.days, again.done, again.khatmas), (7, 7, 1));
    vm.restart();
    expect(c.read(wirdViewModelProvider)!.done, 0);
    expect(c.read(wirdViewModelProvider)!.khatmas, 1);
  });

  test('screen stays on by default and can be turned off', () async {
    final awake = _FakeAwake();
    final c = await _container(const {}, awake);
    expect(c.read(settingsViewModelProvider).keepScreenOn, isTrue);
    expect(awake.calls, [true]);
    c.read(settingsViewModelProvider.notifier).setKeepScreenOn(false);
    expect(awake.calls, [true, false]);
    await pumpEventQueue();
    expect(c.read(settingsRepositoryProvider).load().keepScreenOn, isFalse);
  });

  testWidgets('app-wide size scales words but not the mushaf page', (
    tester,
  ) async {
    final c = await _pumpApp(tester);
    await _openSettingsAndTap(tester, 'كبير جدًا');
    expect(c.read(settingsViewModelProvider).uiScale, UiScale.extraLarge);
    final topBar = tester.element(find.byTooltip('الفهرس'));
    expect(MediaQuery.textScalerOf(topBar).scale(10), closeTo(13, 0.01));
    final page = tester.element(find.byType(QuranPageView));
    expect(MediaQuery.textScalerOf(page).scale(10), 10);
  });

  testWidgets('high contrast: black page, bold Quran text', (tester) async {
    final c = await _pumpApp(tester);
    await _openSettingsAndTap(tester, 'تباين عالي');
    expect(
      c.read(settingsViewModelProvider).themeMode,
      ReaderThemeMode.highContrast,
    );
    final view = tester.widget<QuranPageView>(find.byType(QuranPageView));
    expect(view.isDarkMode, isTrue);
    expect(view.pageBackgroundColor, const Color(0xFF000000));
    expect(view.ayahStyle?.fontWeight, FontWeight.w700);
  });

  testWidgets('wird: choose a plan, read, mark today done', (tester) async {
    final c = await _pumpApp(tester, {'reader.lastPage': 100});
    await tester.tap(find.byTooltip('وِردي اليومي'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('جزء كل يوم'));
    await tester.pumpAndSettle();
    expect(find.text('من صفحة ١\nإلى صفحة ٢١'), findsOneWidget);
    expect(find.text('من سورة الفاتحة إلى سورة البقرة'), findsOneWidget);

    await tester.tap(find.text('ابدأ القراءة'));
    await tester.pumpAndSettle();
    expect(c.read(readerViewModelProvider).currentPage, 1);
    expect(find.text('ورد اليوم: صفحة ١ من ٢١'), findsOneWidget);

    c.read(readerViewModelProvider.notifier).goToPage(21);
    await tester.pumpAndSettle();
    expect(find.text('ورد اليوم: صفحة ٢١ من ٢١'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'تم'));
    await tester.pumpAndSettle();
    expect(c.read(wirdViewModelProvider)!.done, 1);
    // Day 2 starts on the next page: the bar is gone from page 21.
    expect(find.textContaining('ورد اليوم: صفحة'), findsNothing);
  });
}
