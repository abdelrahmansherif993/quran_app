import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qcf_quran_lite/qcf_quran_lite.dart';
import 'package:quran_app/app.dart';
import 'package:quran_app/core/audio/opus_clip.dart';
import 'package:quran_app/core/services/word_audio_player.dart';
import 'package:quran_app/data/models/wird_plan.dart';
import 'package:quran_app/data/repositories/quran_repository.dart';
import 'package:quran_app/providers/core_providers.dart';
import 'package:quran_app/viewmodels/bookmarks_view_model.dart';
import 'package:quran_app/viewmodels/index_view_model.dart';
import 'package:quran_app/viewmodels/reader_view_model.dart';
import 'package:quran_app/viewmodels/wird_view_model.dart';
import 'package:quran_app/views/reader/widgets/mushaf_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/pump_app.dart';
import 'support/word_spans.dart';

/// A player that keeps "playing" until it is told to stop.
class _SlowPlayer implements WordAudioPlayer {
  int playing = 0, most = 0, started = 0;
  Completer<void>? _now;

  @override
  Future<void> play(OpusClip clip) async {
    await stop();
    started++;
    most = max(most, ++playing);
    final now = _now = Completer<void>();
    await now.future;
    playing--;
  }

  @override
  Future<void> stop() async {
    final now = _now;
    _now = null;
    now?.complete();
  }
}

class _BrokenPlayer implements WordAudioPlayer {
  @override
  Future<void> play(OpusClip clip) async => throw PlatformException(code: 'x');
  @override
  Future<void> stop() async {}
}

void main() {
  setUpAll(loadAppFonts);
  final quran = QuranRepository();

  group('damaged or odd saved data never stops the app', () {
    const cases = <String, Map<String, Object>>{
      'page 0': {'reader.lastPage': 0},
      'page 9999': {'reader.lastPage': 9999},
      'page -3': {'reader.lastPage': -3},
      'unknown colour, mode and size': {
        'reader.theme': 'pink',
        'reader.mode': '?',
        'app.uiScale': '',
      },
      'bookmarks out of the mushaf': {
        'reader.bookmarks': ['0', '-1', '605', 'x', '', '7', '7'],
      },
      'a verse that does not exist': {
        'reader.mode': 'largeText',
        'reader.lastPage': 50,
        'reader.lastVerse': '3:999',
      },
      'a verse of another page': {
        'reader.mode': 'largeText',
        'reader.lastPage': 50,
        'reader.lastVerse': '114:1',
      },
      'a verse in the wrong form': {'reader.lastVerse': 'abc:-'},
      'font size 0': {'reader.mode': 'largeText', 'reader.fontSize': 0.0},
      'a wird of 0 days': {'wird.days': 0, 'wird.done': 5},
      'a wird done more than its days': {'wird.days': 7, 'wird.done': 99},
      'a wird of minus days done': {'wird.days': 30, 'wird.done': -4},
      'a wird of a length no longer offered': {'wird.days': 700},
      'fewer than zero khatmas': {'wird.days': 7, 'wird.khatmas': -2},
    };
    for (final MapEntry(key: name, value: prefs) in cases.entries) {
      testWidgets(name, (tester) async {
        final c = await pumpQuranApp(tester, prefs: prefs);
        final page = c.read(readerViewModelProvider).currentPage;
        expect(page, inInclusiveRange(1, 604));
        await tester.tap(find.byTooltip('الفهرس'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('العلامات'));
        await tester.pumpAndSettle();
        final saved = c.read(bookmarksViewModelProvider);
        expect(saved.every((p) => p >= 1 && p <= 604), isTrue);
        expect(saved.toSet().length, saved.length);
        tester.state<NavigatorState>(find.byType(Navigator)).pop();
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('وِردي اليومي'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('saved values of another type', (tester) async {
      await pumpQuranApp(
        tester,
        prefs: {
          'reader.lastPage': 'ten',
          'reader.fontSize': 'big',
          'reader.theme': 4,
          'reader.bookmarks': 'none',
          'wird.days': 'x',
          'app.keepScreenOn': 'yes',
        },
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(QuranPageView), findsOneWidget);
    });
  });

  group('turning pages', () {
    testWidgets('a swipe to the right goes to the next page, and back', (
      tester,
    ) async {
      final c = await pumpQuranApp(tester, prefs: {'reader.lastPage': 10});
      int page() => c.read(readerViewModelProvider).currentPage;
      await tester.fling(find.byType(MushafView), const Offset(300, 0), 1500);
      await tester.pumpAndSettle();
      expect(page(), 11);
      await tester.fling(find.byType(MushafView), const Offset(-300, 0), 1500);
      await tester.pumpAndSettle();
      expect(page(), 10);
    });

    testWidgets('the first and last pages have nothing beyond them', (
      tester,
    ) async {
      final c = await pumpQuranApp(tester);
      await tester.fling(find.byType(MushafView), const Offset(-300, 0), 1500);
      await tester.pumpAndSettle();
      expect(c.read(readerViewModelProvider).currentPage, 1);
      c.read(readerViewModelProvider.notifier).goToPage(604);
      await tester.pumpAndSettle();
      await tester.fling(find.byType(MushafView), const Offset(300, 0), 1500);
      await tester.pumpAndSettle();
      expect(c.read(readerViewModelProvider).currentPage, 604);
      expect(tester.takeException(), isNull);
    });

    testWidgets('turning the phone sideways and back keeps the page', (
      tester,
    ) async {
      final c = await pumpQuranApp(tester, prefs: {'reader.lastPage': 300});
      for (final size in const [Size(844, 390), Size(390, 844)]) {
        tester.view.physicalSize = size * 3;
        await tester.pumpAndSettle();
        expect(c.read(readerViewModelProvider).currentPage, 300);
        expect(tester.takeException(), isNull);
      }
    });
  });

  testWidgets('letters keep their shape on every screen', (tester) async {
    for (final (size, pages) in const [
      (Size(390, 844), 1),
      (Size(844, 390), 1),
      (Size(820, 1180), 1),
      (Size(1180, 820), 2),
    ]) {
      await pumpQuranApp(tester, size: size, prefs: {'reader.lastPage': 293});
      final shown = tester.widgetList<QuranSinglePageWidget>(
        find.byType(QuranSinglePageWidget),
      );
      expect(shown, hasLength(pages), reason: '$size');
      await tester.pumpWidget(const SizedBox());
    }
  });

  test('every wird plan: each page is read once, in order', () {
    for (final days in WirdPlan.choices) {
      final plan = WirdPlan(days: days);
      var next = 1;
      for (var day = 1; day <= days; day++) {
        final p = plan.portion(day, quran.juzStartPages);
        expect(p.fromPage, next, reason: '$days days, day $day');
        expect(p.toPage, greaterThanOrEqualTo(p.fromPage));
        next = p.toPage + 1;
      }
      expect(next, 605);
    }
  });

  testWidgets('a whole khatma from the wird screen, then undo and again', (
    tester,
  ) async {
    for (final days in WirdPlan.choices) {
      final c = await pumpQuranApp(tester);
      final wird = c.read(wirdViewModelProvider.notifier)..start(days);
      for (var d = 1; d <= days; d++) {
        expect(c.read(wirdViewModelProvider)!.today, d);
        expect(c.read(wirdTodayProvider), isNotNull);
        wird.markTodayDone();
      }
      expect(c.read(wirdViewModelProvider)!.isFinished, isTrue);
      expect(c.read(wirdViewModelProvider)!.khatmas, 1);
      wird.markTodayDone(); // a second tap must not count twice
      expect(c.read(wirdViewModelProvider)!.khatmas, 1);
      wird.undo();
      expect(c.read(wirdViewModelProvider)!.khatmas, 0);
      wird.markTodayDone();
      wird.restart();
      expect(c.read(wirdViewModelProvider)!.today, 1);
      expect(c.read(wirdViewModelProvider)!.khatmas, 1);
      wird.clear();
      expect(c.read(wirdViewModelProvider), isNull);
      wird.start(7);
      expect(c.read(wirdViewModelProvider)!.khatmas, 1);
    }
  });

  testWidgets('every surah is found by its name and by its number', (
    tester,
  ) async {
    final c = await pumpQuranApp(tester);
    final search = c.read(surahFilterProvider.notifier);
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    for (final s in quran.surahs) {
      for (final query in [
        s.name,
        ' ${s.name} ',
        'سورة ${s.name}',
        '${s.number}',
        '${s.number}'.split('').map((d) => arabic[int.parse(d)]).join(),
      ]) {
        search.update(query);
        expect(
          c.read(filteredSurahsProvider).map((x) => x.number),
          contains(s.number),
          reason: 'searching "$query"',
        );
      }
    }
    for (final (query, surah) in const [
      ('الاسراء', 17), ('اسراء', 17), ('الأسراء', 17), ('المومنون', 23), //
      ('فصلت', 41), ('الانبياء', 21), ('القيامه', 75), ('يس', 36),
      ('طه', 20), ('ال عمران', 3), ('آل عمران', 3), ('عمران', 3),
      ('الفاتحه', 1), ('النبا', 78), ('سبا', 34), ('الاعلي', 87),
      ('الأعلى', 87), ('الضحي', 93), ('التكاثر', 102), ('الروم', 30),
    ]) {
      search.update(query);
      expect(
        c.read(filteredSurahsProvider).map((x) => x.number),
        contains(surah),
        reason: 'searching "$query"',
      );
    }
    search.update('zzz');
    expect(c.read(filteredSurahsProvider), isEmpty);
    search.update('');
    expect(c.read(filteredSurahsProvider), hasLength(114));
  });

  testWidgets('copying a verse gives its exact words and place', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await pumpQuranApp(tester, prefs: {'reader.lastPage': 5});
    final word = drawnWords(tester).first;
    await tester.longPressAt(word.center);
    await tester.pumpAndSettle();
    await tester.tap(find.text('نسخ الآية أو حفظ علامة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('نسخ الآية'));
    await tester.pumpAndSettle();
    final verse = quran.firstVerseOnPage(5);
    expect(copied, '﴿${quran.verseText(verse)}﴾\n[سورة البقرة - الآية ٢٥]');
    expect(copied, isNot(contains('۞')));
    expect(find.text('تم نسخ الآية'), findsOneWidget);
  });

  group('the sound', () {
    Future<(ProviderContainer, T)> withPlayer<T extends WordAudioPlayer>(
      WidgetTester tester,
      T player,
    ) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      rootBundle.clear();
      SharedPreferences.setMockInitialValues({'reader.lastPage': 5});
      final sp = await SharedPreferences.getInstance();
      final c = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sp),
          screenAwakeProvider.overrideWithValue(NoAwake()),
          wordAudioPlayerProvider.overrideWithValue(player),
        ],
      );
      addTearDown(c.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: c, child: const QuranApp()),
      );
      await tester.pumpAndSettle();
      await tester.longPressAt(drawnWords(tester)[3].center);
      await tester.pumpAndSettle();
      return (c, player);
    }

    Future<void> wait(WidgetTester tester) async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    testWidgets('closing the sheet stops it', (tester) async {
      final (_, player) = await withPlayer(tester, _SlowPlayer());
      await tester.tap(find.text('النطق'));
      await wait(tester);
      expect(player.playing, 1);
      await tester.tap(find.text('النطق'), warnIfMissed: false);
      await wait(tester);
      expect(player.started, 1, reason: 'a second tap while it plays');
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      await wait(tester);
      expect(player.playing, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('if the phone cannot play it, the app says so', (tester) async {
      await withPlayer(tester, _BrokenPlayer());
      await tester.tap(find.text('النطق'));
      await wait(tester);
      expect(find.text('تعذّر تشغيل الصوت.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('an impatient user: 400 random taps, swipes and presses', (
    tester,
  ) async {
    for (final mode in const ['mushaf', 'largeText']) {
      final random = Random(7);
      final c = await pumpQuranApp(
        tester,
        prefs: {'reader.mode': mode, 'reader.lastPage': 200},
      );
      Offset spot() =>
          Offset(random.nextDouble() * 390, 20 + random.nextDouble() * 810);
      for (var i = 0; i < 200; i++) {
        switch (random.nextInt(6)) {
          case 0 || 1 || 2:
            await tester.tapAt(spot());
          case 3:
            await tester.flingFrom(
              spot(),
              Offset(random.nextBool() ? 200 : -200, 0),
              1200,
            );
          case 4:
            await tester.flingFrom(
              spot(),
              Offset(0, random.nextBool() ? 300 : -300),
              1500,
            );
          case 5:
            await tester.longPressAt(spot());
        }
        await tester.pump(const Duration(milliseconds: 120));
        final error = tester.takeException();
        expect(error, isNull, reason: '$mode, step $i');
      }
      await tester.pump(const Duration(seconds: 2));
      expect(
        c.read(readerViewModelProvider).currentPage,
        inInclusiveRange(1, 604),
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    }
  });
}
