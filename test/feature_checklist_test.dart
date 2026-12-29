import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qcf_quran_lite/qcf_quran_lite.dart' show QuranPageView;
import 'package:quran_app/app.dart';
import 'package:quran_app/core/audio/opus_clip.dart';
import 'package:quran_app/core/services/screen_awake.dart';
import 'package:quran_app/core/services/word_audio_player.dart';
import 'package:quran_app/core/utils/arabic_utils.dart';
import 'package:quran_app/data/models/verse_ref.dart';
import 'package:quran_app/data/repositories/quran_repository.dart';
import 'package:quran_app/providers/core_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/pump_app.dart';
import 'support/word_spans.dart';

/// Every feature of the app, one by one, used only the way a reader does:
/// tapping, typing, swiping, closing the app and opening it again.
/// The numbers are those of the checklist in docs/feature_checklist.md.
///
/// With `SHOTS=folder` a picture is saved at each step.
class _Awake implements ScreenAwake {
  bool? on;
  @override
  Future<void> set({required bool on}) async => this.on = on;
}

class _Player implements WordAudioPlayer {
  int played = 0, stopped = 0;
  @override
  Future<void> play(OpusClip clip) async {
    expect(clip.packets, isNotEmpty);
    played++;
  }

  @override
  Future<void> stop() async => stopped++;
}

String n(int number) => ArabicUtils.toArabicDigits(number);

class _Reader {
  _Reader(this.tester);
  final WidgetTester tester;
  final awake = _Awake(), player = _Player();
  final copied = <String>[];

  /// Opens the app; [fresh] as just installed, otherwise with what it saved.
  Future<void> open({
    bool fresh = false,
    Size size = const Size(390, 844),
    double phoneText = 1,
  }) async {
    await tester.pumpWidget(const SizedBox()); // closed
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = phoneText;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    rootBundle.clear();
    if (fresh) SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    if (!fresh) await prefs.reload();
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          screenAwakeProvider.overrideWithValue(awake),
          wordAudioPlayerProvider.overrideWithValue(player),
        ],
        child: const QuranApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder get _bar => find.byTooltip('الذهاب إلى صفحة');

  /// The page number at the top of the screen.
  void isOnPage(int page) => expect(
    find.descendant(of: _bar, matching: find.text(n(page))),
    findsOneWidget,
    reason: 'the page number should be $page',
  );

  Future<void> tap(Object what) async {
    final f = what is Finder ? what : find.text(what as String);
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f); // warns, and the checks fail, if it is covered
    await tester.pumpAndSettle();
  }

  /// For what shows a turning wheel while its file loads.
  Future<void> tapAndLoad(String what) async {
    await tester.ensureVisible(find.text(what));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text(what));
    await settleWithAssets(tester);
  }

  Future<void> button(String tooltip) => tap(find.byTooltip(tooltip));

  Future<void> type(String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pumpAndSettle();
  }

  /// The phone's own back button or gesture.
  Future<void> back() async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  Future<void> goTo(int page) async {
    await button('الذهاب إلى صفحة');
    await type('$page');
    await tap('اذهب');
    isOnPage(page);
  }

  Future<void> swipe({required bool next}) async {
    await tester.fling(
      find.byType(QuranPageView),
      Offset(next ? 300 : -300, 0),
      1500,
    );
    await tester.pumpAndSettle();
  }

  Future<void> pressWord(int i) async {
    await tester.longPressAt(drawnWords(tester)[i].center);
    await settleWithAssets(tester);
  }

  Future<void> setting(Object what) async {
    await button('الإعدادات');
    await tap(what);
    await tap('تم');
  }

  Color get pageColor =>
      Theme.of(tester.element(find.byType(Scaffold).first))
          .scaffoldBackgroundColor;

  Future<void> shot(String name) async {
    expect(tester.takeException(), isNull, reason: name);
    final folder = Platform.environment['SHOTS'];
    if (folder == null) return;
    final view = tester.binding.renderViews.first;
    final layer = view.debugLayer! as OffsetLayer;
    await tester.runAsync(() async {
      final image = await layer.toImage(
        Offset.zero & tester.view.physicalSize,
        pixelRatio: 0.5,
      );
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$folder/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  }
}

void main() {
  setUpAll(loadAppFonts);
  final quran = QuranRepository();

  void feature(String name, Future<void> Function(_Reader r) use) =>
      testWidgets(name, (tester) async {
        final r = _Reader(tester);
        await r.open(fresh: true);
        await use(r);
        expect(tester.takeException(), isNull);
      });

  group('1 reading', () {
    feature('1.1 first opening: Al-Fatiha, ready to read', (r) async {
      r.isOnPage(1);
      expect(find.text('سورة الفاتحة'), findsOneWidget);
      expect(find.text('الجزء ١'), findsOneWidget);
      expect(find.byType(Dialog), findsNothing); // no welcome, no questions
      await r.shot('1.1_first_opening');
    });

    feature('1.2 swiping turns pages both ways', (r) async {
      for (var p = 2; p <= 6; p++) {
        await r.swipe(next: true);
        r.isOnPage(p);
      }
      for (var p = 5; p >= 1; p--) {
        await r.swipe(next: false);
        r.isOnPage(p);
      }
      await r.swipe(next: false); // nothing before the first page
      r.isOnPage(1);
    });

    feature('1.3 the last page is the end', (r) async {
      await r.goTo(604);
      await r.swipe(next: true);
      r.isOnPage(604);
      await r.shot('1.3_last_page');
    });

    feature('1.4 opens again at the page left', (r) async {
      await r.goTo(77);
      await r.swipe(next: true);
      await r.open();
      r.isOnPage(78);
    });

    feature('1.5 surah and juz names follow every page', (r) async {
      final wrong = <int>[];
      for (var p = 1; p <= 604; p++) {
        if (p > 1) await r.swipe(next: true);
        final ok =
            find.text(quran.pageTitle(p)).evaluate().isNotEmpty &&
            find.text('الجزء ${n(quran.juzOfPage(p))}').evaluate().isNotEmpty &&
            find
                .descendant(of: r._bar, matching: find.text(n(p)))
                .evaluate()
                .isNotEmpty;
        if (!ok) wrong.add(p);
      }
      expect(wrong, isEmpty);
    });

    feature('1.6 phone on its side and back', (r) async {
      await r.goTo(100);
      await r.open(size: const Size(844, 390));
      r.isOnPage(100);
      await r.shot('1.6_sideways');
      await r.open();
      r.isOnPage(100);
    });

    feature('1.7 big tablet: two pages', (r) async {
      await r.goTo(100);
      await r.open(size: const Size(1366, 1024));
      await r.shot('1.7_tablet');
    });
  });

  group('2 large text', () {
    feature('2.1 switching keeps the place, both ways', (r) async {
      await r.goTo(300);
      await r.setting('خط كبير');
      r.isOnPage(300);
      expect(find.byType(QuranPageView), findsNothing);
      await r.shot('2.1_large_text');
      await r.setting('صفحات المصحف');
      r.isOnPage(300);
      expect(find.byType(QuranPageView), findsOneWidget);
    });

    feature('2.2 bigger, smaller, and their limits', (r) async {
      await r.button('الإعدادات');
      expect(find.text('تكبير'), findsNothing); // only for large text
      await r.tap('خط كبير');
      double size() => r.tester
          .widget<Text>(find.byKey(const Key('font-size-sample')))
          .style!
          .fontSize!;
      final start = size();
      await r.tap(find.byIcon(Icons.add_rounded));
      expect(size(), start + 2);
      await r.tap(find.byIcon(Icons.remove_rounded));
      await r.tap(find.byIcon(Icons.remove_rounded));
      expect(size(), start - 2);
      for (var i = 0; i < 20; i++) {
        await r.tap(find.byIcon(Icons.add_rounded));
      }
      expect(size(), 56);
      await r.shot('2.2_biggest');
      await r.tap('تم');
      await r.shot('2.2_biggest_page');
      await r.open();
      await r.button('الإعدادات');
      expect(size(), 56); // remembered
      for (var i = 0; i < 20; i++) {
        await r.tap(find.byIcon(Icons.remove_rounded));
      }
      expect(size(), 22);
      await r.shot('2.2_smallest');
    });

    feature('2.3 the size bar can be dragged', (r) async {
      await r.button('الإعدادات');
      await r.tap('خط كبير');
      await r.tester.drag(find.byType(Slider), const Offset(-300, 0));
      await r.tester.pumpAndSettle();
      final sample = r.tester.widget<Text>(
        find.byKey(const Key('font-size-sample')),
      );
      expect(sample.style!.fontSize, 56);
    });

    feature('2.4 next and previous surah, none past the ends', (r) async {
      await r.setting('خط كبير');
      bool enabled(String label) => r.tester
          .widget<ButtonStyleButton>(
            find.ancestor(
              of: find.text(label),
              matching: find.bySubtype<OutlinedButton>(),
            ),
          )
          .enabled;
      expect(enabled('السورة السابقة'), isFalse);
      await r.tap('السورة التالية');
      r.isOnPage(2);
      await r.tap('السورة السابقة');
      r.isOnPage(1);
      await r.button('الفهرس');
      await r.type('الناس');
      await r.tap(find.widgetWithText(ListTile, 'سورة الناس'));
      r.isOnPage(604);
      expect(enabled('السورة التالية'), isFalse);
      await r.shot('2.4_last_surah');
    });

    feature('2.5 scrolling moves the page number, and is remembered', (
      r,
    ) async {
      await r.setting('خط كبير');
      await r.tap('السورة التالية');
      for (var i = 0; i < 12; i++) {
        await r.tester.drag(
          find.byType(Scrollable).first,
          const Offset(0, -500),
        );
        await r.tester.pumpAndSettle();
      }
      final shown = r.tester
          .widget<Text>(
            find.descendant(of: r._bar, matching: find.byType(Text)),
          )
          .data!;
      final page = int.parse(ArabicUtils.toWesternDigits(shown));
      expect(page, greaterThan(3));
      await r.open();
      r.isOnPage(page);
    });
  });

  group('3 index', () {
    feature('3.1 opens from its button, the surah name and the juz', (r) async {
      for (final f in [
        find.byTooltip('الفهرس'),
        find.text('سورة الفاتحة'),
        find.text('الجزء ١'),
      ]) {
        await r.tap(f);
        expect(find.text('السور'), findsOneWidget);
        await r.back();
        r.isOnPage(1);
      }
    });

    feature('3.2 a tap on a surah opens it', (r) async {
      for (final s in [1, 2, 9, 18, 36, 55, 67, 78, 112, 114]) {
        await r.button('الفهرس');
        final tile = find.widgetWithText(ListTile, quran.surah(s).fullName);
        // Scroll with a finger, down to the end and then up.
        for (var i = 0; i < 80 && tile.hitTestable().evaluate().isEmpty; i++) {
          await r.tester.drag(
            find.byType(ListTile).at(2),
            Offset(0, i < 40 ? -400 : 400),
          );
          await r.tester.pumpAndSettle();
        }
        await r.tap(tile);
        r.isOnPage(quran.surah(s).startPage);
      }
    });

    feature('3.3 every juz opens at its first page', (r) async {
      for (var j = 1; j <= 30; j++) {
        await r.button('الفهرس');
        await r.tap('الأجزاء');
        if (j == 2) await r.shot('3.3_juz');
        // The list opens at the juz being read, so the next one is in sight.
        await r.tap(find.widgetWithText(ListTile, 'الجزء ${n(j)}'));
        r.isOnPage(quran.juzStartPages[j - 1]);
        expect(find.text('الجزء ${n(j)}'), findsOneWidget);
      }
    });

    feature('3.4 "you are here"', (r) async {
      await r.goTo(255);
      await r.button('الفهرس');
      final here = find.ancestor(
        of: find.textContaining('أنت\u00A0هنا'),
        matching: find.byType(ListTile),
      );
      expect(
        find.descendant(of: here, matching: find.text('سورة الرعد')),
        findsOneWidget,
      );
      await r.shot('3.4_you_are_here');
    });
  });

  group('4 search', () {
    feature('4.1 the search button is ready for typing', (r) async {
      await r.button('بحث');
      expect(r.tester.testTextInput.isVisible, isTrue);
      await r.shot('4.1_search_empty');
    });

    feature('4.2 a word, typed without marks', (r) async {
      await r.button('بحث');
      await r.type('الصابرين');
      expect(find.textContaining('الكلمة في'), findsOneWidget);
      await r.shot('4.2_search_word');
      await r.tap(find.textContaining('الآية ١٥٣ •'));
      r.isOnPage(23);
      await r.shot('4.2_search_opened');
    });

    feature('4.3 a surah by name or number, a page, a juz, a verse', (r) async {
      for (final (typed, tile, page) in const [
        ('مريم', 'سورة مريم', 305),
        ('36', 'سورة يس', 440),
        ('٥٠', 'صفحة ٥٠', 50),
        ('صفحة 604', 'صفحة ٦٠٤', 604),
        ('جزء 30', 'الجزء ٣٠', 582),
      ]) {
        await r.button('بحث');
        await r.type(typed);
        await r.tap(find.widgetWithText(ListTile, tile));
        r.isOnPage(page);
      }
      await r.button('بحث');
      await r.type('البقرة 255');
      await r.shot('4.3_search_verse');
      await r.tap(find.textContaining('الآية ٢٥٥ •'));
      r.isOnPage(42);
    });

    feature('4.4 nothing found, clearing, and going back', (r) async {
      await r.button('بحث');
      await r.type('ققق');
      expect(find.textContaining('لا توجد نتيجة'), findsOneWidget);
      await r.shot('4.4_nothing');
      await r.button('مسح البحث');
      expect(find.text('السور'), findsOneWidget);
      await r.back();
      r.isOnPage(1);
    });

    feature('4.5 the mark goes when a word is pressed or a page turned', (
      r,
    ) async {
      await r.button('بحث');
      await r.type('البقرة 255');
      await r.tap(find.textContaining('الآية ٢٥٥ •'));
      await r.swipe(next: true);
      await r.swipe(next: false);
      r.isOnPage(42);
      await r.shot('4.5_mark_gone');
    });
  });

  group('5 go to page', () {
    feature('5.1 type a number and "go", or the keyboard\'s go', (r) async {
      await r.goTo(450);
      await r.button('الذهاب إلى صفحة');
      await r.type('٣٣');
      expect(find.textContaining('سورة البقرة'), findsWidgets);
      await r.shot('5.1_go_to');
      await r.tester.testTextInput.receiveAction(TextInputAction.go);
      await r.tester.pumpAndSettle();
      r.isOnPage(33);
    });

    feature('5.2 wrong numbers go nowhere; letters cannot be typed', (r) async {
      await r.button('الذهاب إلى صفحة');
      for (final wrong in ['0', '605', '999']) {
        await r.type(wrong);
        expect(find.text('اكتب رقمًا من ١ إلى ٦٠٤'), findsOneWidget);
        await r.tap('اذهب');
        expect(find.text('اذهب'), findsOneWidget); // still open
      }
      await r.shot('5.2_wrong_number');
      await r.type('ab');
      expect(find.text('ab'), findsNothing);
      await r.back();
      r.isOnPage(1);
    });

    feature('5.3 drag the bar', (r) async {
      await r.button('الذهاب إلى صفحة');
      await r.tester.drag(find.byType(Slider), const Offset(-400, 0));
      await r.tester.pumpAndSettle();
      expect(find.textContaining('الناس'), findsOneWidget);
      await r.tap('اذهب');
      r.isOnPage(604);
    });
  });

  group('6 bookmarks', () {
    feature('6.1 none yet: says how to add one', (r) async {
      await r.button('الفهرس');
      await r.tap('العلامات');
      expect(find.textContaining('لا توجد علامات بعد'), findsOneWidget);
      await r.shot('6.1_none');
    });

    feature('6.2 add, see, open, keep after closing, remove', (r) async {
      for (final p in [300, 20, 604]) {
        await r.goTo(p);
        await r.button('حفظ الصفحة');
        expect(find.text('تم حفظ الصفحة ${n(p)}'), findsOneWidget);
      }
      await r.shot('6.2_saved');
      await r.open();
      expect(find.byTooltip('إزالة العلامة'), findsOneWidget);
      await r.button('الفهرس');
      await r.tap('العلامات');
      final tiles = r.tester.widgetList<ListTile>(find.byType(ListTile)).length;
      expect(tiles, 3);
      double y(int p) =>
          r.tester.getTopLeft(find.textContaining('صفحة ${n(p)} •')).dy;
      expect(y(20) < y(300) && y(300) < y(604), isTrue); // in page order
      await r.shot('6.2_list');
      await r.tap(find.textContaining('صفحة ${n(20)} •'));
      r.isOnPage(20);
      await r.button('الفهرس');
      await r.tap('العلامات');
      await r.tap(find.byTooltip('حذف').first);
      expect(find.textContaining('صفحة ${n(20)} •'), findsNothing);
      await r.back();
      expect(find.byTooltip('حفظ الصفحة'), findsOneWidget); // page 20
      await r.goTo(300);
      await r.button('إزالة العلامة');
      expect(find.text('تمت إزالة العلامة'), findsOneWidget);
    });
  });

  group('7 a word', () {
    for (final mode in ['صفحات المصحف', 'خط كبير']) {
      feature('7.1 $mode: long press, meaning, verse meaning, sound', (
        r,
      ) async {
        await r.goTo(3);
        await r.setting(mode);
        final tag = mode == 'خط كبير' ? 'large' : 'mushaf';
        await r.pressWord(2);
        expect(find.byKey(const Key('word-sheet-word')), findsOneWidget);
        // The pressed word is marked, not its whole verse.
        // (A set: the library also keeps hidden copies of the page.)
        final marked = <String>{};
        for (final p
            in r.tester.allRenderObjects.whereType<RenderParagraph>()) {
          p.text.visitChildren((span) {
            if (span is TextSpan && span.style?.backgroundColor != null) {
              marked.add(span.text!);
            }
            return true;
          });
        }
        expect(marked, hasLength(1));
        await r.shot('7.1_${tag}_word');
        await r.tapAndLoad('المعنى');
        expect(find.byKey(const Key('word-meaning')), findsOneWidget);
        await r.tapAndLoad('معنى الآية كلها');
        expect(find.byKey(const Key('verse-meaning')), findsOneWidget);
        await r.shot('7.1_${tag}_meaning');
        await r.tap('إخفاء معنى الآية');
        expect(find.byKey(const Key('verse-meaning')), findsNothing);
        await r.tapAndLoad('النطق');
        expect(r.player.played, 1);
        await r.shot('7.1_${tag}_sound');
        await r.tapAndLoad('النطق'); // once more
        expect(r.player.played, 2);
        await r.back();
        expect(find.byKey(const Key('word-sheet-word')), findsNothing);
        expect(r.player.stopped, greaterThan(0));
        r.isOnPage(3);
      });
    }
  });

  group('8 a verse', () {
    feature('8.1 copy, then bookmark, from a word', (r) async {
      await r.goTo(5);
      await r.pressWord(0);
      await r.tap('نسخ الآية أو حفظ علامة');
      await r.shot('8.1_verse');
      await r.tap('نسخ الآية');
      expect(
        r.copied.single,
        '﴿${quran.verseText(const VerseRef(2, 25))}﴾\n'
        '[سورة البقرة - الآية ٢٥]',
      );
      expect(find.text('تم نسخ الآية'), findsOneWidget);
      await r.pressWord(0);
      await r.tap('نسخ الآية أو حفظ علامة');
      await r.tap('حفظ علامة على الصفحة');
      expect(find.byTooltip('إزالة العلامة'), findsOneWidget);
      await r.pressWord(0);
      await r.tap('نسخ الآية أو حفظ علامة');
      await r.tap('إزالة علامة الصفحة');
      expect(find.byTooltip('حفظ الصفحة'), findsOneWidget);
    });
  });

  group('9 daily wird', () {
    feature('9.1 every length: start, read, finish a day', (r) async {
      for (final (choice, pages) in const [
        ('٧ أيام', (1, 86)),
        ('١٠ أيام', (1, 61)),
        ('١٥ يوم', (1, 41)),
        ('٣٠ يوم  (جزء كل يوم)', (1, 21)),
        ('٦٠ يوم', (1, 10)),
      ]) {
        await r.open(fresh: true);
        await r.button('وِردي اليومي');
        if (choice == '٧ أيام') await r.shot('9.1_choose');
        await r.tap(choice);
        expect(
          find.text('من صفحة ${n(pages.$1)}\nإلى صفحة ${n(pages.$2)}'),
          findsOneWidget,
          reason: choice,
        );
        await r.tap('ابدأ القراءة');
        r.isOnPage(1);
        expect(
          find.text('ورد اليوم: صفحة ١ من ${n(pages.$2)}'),
          findsOneWidget,
        );
        await r.goTo(pages.$2);
        if (choice == '٧ أيام') await r.shot('9.1_last_page_of_day');
        await r.tap('تم');
        expect(find.textContaining('تم ورد اليوم'), findsOneWidget);
        expect(find.textContaining('ورد اليوم: صفحة'), findsNothing);
        await r.swipe(next: true); // tomorrow's first page
        expect(find.textContaining('ورد اليوم: صفحة ١ من'), findsOneWidget);
      }
    });

    feature('9.2 done, undo, kept after closing', (r) async {
      await r.button('وِردي اليومي');
      await r.tap('٣٠ يوم  (جزء كل يوم)');
      expect(find.text('تراجع عن آخر يوم'), findsNothing);
      await r.tap('قرأت ورد اليوم');
      expect(find.text('ورد اليوم ٢ من ٣٠'), findsOneWidget);
      await r.shot('9.2_day_two');
      await r.open();
      await r.button('وِردي اليومي');
      expect(find.text('ورد اليوم ٢ من ٣٠'), findsOneWidget);
      await r.tap('تراجع عن آخر يوم');
      expect(find.text('ورد اليوم ١ من ٣٠'), findsOneWidget);
    });

    feature('9.3 changing the length asks first', (r) async {
      await r.button('وِردي اليومي');
      await r.tap('٧ أيام');
      await r.tap('قرأت ورد اليوم');
      await r.tap('تغيير المدة');
      await r.shot('9.3_ask');
      await r.tap('رجوع');
      expect(find.text('ورد اليوم ٢ من ٧'), findsOneWidget);
      await r.tap('تغيير المدة');
      await r.tap('تغيير');
      expect(find.text('٦٠ يوم'), findsOneWidget);
    });

    feature('9.4 a whole khatma, again, and another length', (r) async {
      await r.button('وِردي اليومي');
      await r.tap('٧ أيام');
      for (var d = 0; d < 7; d++) {
        await r.tap('قرأت ورد اليوم');
      }
      expect(find.text('ما شاء الله، ختمت القرآن'), findsOneWidget);
      expect(find.text('عدد الختمات: ١'), findsOneWidget);
      await r.shot('9.4_khatma');
      await r.tap('تراجع عن آخر يوم');
      expect(find.text('ورد اليوم ٧ من ٧'), findsOneWidget);
      await r.tap('قرأت ورد اليوم');
      await r.tap('ابدأ ختمة جديدة');
      expect(find.text('ورد اليوم ١ من ٧'), findsOneWidget);
      expect(find.text('عدد الختمات: ١'), findsOneWidget);
      for (var d = 0; d < 7; d++) {
        await r.tap('قرأت ورد اليوم');
      }
      expect(find.text('عدد الختمات: ٢'), findsOneWidget);
      await r.tap('اختار مدة تانية');
      expect(find.text('عدد الختمات: ٢'), findsOneWidget);
    });
  });

  group('10 settings', () {
    feature('10.1 four page colours, remembered', (r) async {
      final colours = <Color>{};
      for (final theme in ['أبيض', 'ليلي', 'تباين عالي', 'كريمي']) {
        await r.setting(theme);
        final colour = r.pageColor;
        expect(colours.add(colour), isTrue, reason: theme);
        await r.shot('10.1_${colours.length}');
        await r.open();
        expect(r.pageColor, colour, reason: '$theme after closing');
      }
    });

    feature('10.2 three sizes of words and buttons, remembered', (r) async {
      final heights = <double>[];
      for (final size in ['عادي', 'كبير', 'كبير جدًا']) {
        await r.setting(size);
        await r.open();
        heights.add(r.tester.getSize(find.text('سورة الفاتحة')).height);
        await r.button('الإعدادات');
        await r.shot('10.2_${heights.length}');
        await r.back();
      }
      expect(heights[0] < heights[1] && heights[1] < heights[2], isTrue);
    });

    feature('10.3 the screen stays on, until turned off', (r) async {
      expect(r.awake.on, isTrue);
      await r.button('الإعدادات');
      await r.tap('الشاشة متطفيش');
      expect(r.awake.on, isFalse);
      r.awake.on = null;
      await r.open();
      expect(r.awake.on, isFalse); // remembered
      await r.setting('الشاشة متطفيش');
      expect(r.awake.on, isTrue);
    });

    feature('10.4 closes with "done", back, or a tap outside', (r) async {
      await r.button('الإعدادات');
      await r.tap('تم');
      expect(find.text('طريقة العرض'), findsNothing);
      await r.button('الإعدادات');
      await r.back();
      expect(find.text('طريقة العرض'), findsNothing);
      await r.button('الإعدادات');
      await r.tester.tapAt(const Offset(195, 20));
      await r.tester.pumpAndSettle();
      expect(find.text('طريقة العرض'), findsNothing);
    });
  });

  group('11 for older readers', () {
    feature('11.1 the phone\'s own big text, on a small phone', (r) async {
      await r.setting('كبير جدًا');
      await r.open(size: const Size(320, 568), phoneText: 2);
      await r.shot('11.1_reader');
      await r.button('الفهرس');
      await r.shot('11.1_index');
      await r.back();
      await r.button('وِردي اليومي');
      await r.shot('11.1_wird');
      await r.back();
      await r.button('الذهاب إلى صفحة');
      await r.shot('11.1_go_to');
      await r.tap('اذهب');
      r.isOnPage(1);
    });

    feature('11.2 every button has a name for the screen reader', (r) async {
      final handle = r.tester.ensureSemantics();
      Future<void> named(String where) async => expectLater(
        r.tester,
        meetsGuideline(labeledTapTargetGuideline),
        reason: where,
      );
      await named('reader');
      for (final b in ['الفهرس', 'وِردي اليومي']) {
        await r.button(b);
        await named(b);
        await r.back();
      }
      await r.button('بحث');
      await r.type('نور');
      await named('search');
      await r.back();
      await r.button('الإعدادات');
      await r.tap('خط كبير');
      await named('settings');
      await r.back();
      await r.button('الذهاب إلى صفحة');
      await named('go to page');
      handle.dispose();
    });

    feature('11.3 the screen reader says the verses, and turns pages', (
      r,
    ) async {
      final handle = r.tester.ensureSemantics();
      SemanticsNode verse(VerseRef ref) => r.tester.semantics.find(
        find.bySemanticsLabel(quran.spokenVerse(ref)),
      );
      final wrong = <int>[];
      for (final p in [1, 2, 50, 187, 293, 582, 604]) {
        await r.goTo(p);
        for (final v in quran.versesOnPage(p)) {
          if (find.bySemanticsLabel(quran.spokenVerse(v)).evaluate().isEmpty) {
            wrong.add(p);
          }
        }
      }
      expect(wrong, isEmpty);
      // None of the font's private signs is left for it to stumble on.
      expect(find.bySemanticsLabel(RegExp('[\uE000-\uF8FF]')), findsNothing);
      final owner = r.tester.binding.renderViews.first.owner!.semanticsOwner!;
      owner.performAction(
        verse(const VerseRef(114, 1)).id,
        SemanticsAction.tap,
      );
      await r.tester.pumpAndSettle();
      expect(find.text('نسخ الآية'), findsOneWidget);
      await r.back();
      owner.performAction(
        verse(const VerseRef(114, 1)).parent!.id,
        SemanticsAction.scrollLeft,
      );
      await r.tester.pumpAndSettle();
      r.isOnPage(603);
      await r.setting('خط كبير');
      expect(find.bySemanticsLabel(RegExp('[\uE000-\uF8FF]')), findsNothing);
      expect(
        find.bySemanticsLabel(quran.spokenVerse(const VerseRef(109, 1))),
        findsOneWidget,
      );
      handle.dispose();
    });
  });
}
