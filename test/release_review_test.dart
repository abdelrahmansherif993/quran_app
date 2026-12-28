import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_app/data/models/verse_ref.dart';
import 'package:quran_app/data/repositories/quran_repository.dart';

import 'support/pump_app.dart';
import 'support/word_spans.dart';

/// 64-bit FNV-1a.
int _fingerprint(Iterable<String> texts) {
  var hash = 0xcbf29ce484222325;
  for (final text in texts) {
    for (final unit in '$text\n'.codeUnits) {
      hash = (hash ^ unit) * 0x100000001b3;
    }
  }
  return hash;
}

/// Found in the review before the first release.
void main() {
  final quran = QuranRepository();
  final verses = [
    for (final s in quran.surahs)
      for (var v = 1; v <= s.verseCount; v++) VerseRef(s.number, v),
  ];
  setUpAll(loadAppFonts);

  // Both texts were compared, letter by letter, with the King Fahd Complex's
  // 2026 release (UthmanicHafs 3.0). If the library's text ever changes, this
  // fails: compare the new text before accepting it.
  test('the Quran text is the one that was reviewed', () {
    expect(verses, hasLength(6236));
    expect(_fingerprint(verses.map(quran.glyphText)), -2371801990302482960);
    expect(_fingerprint(verses.map(quran.verseText)), -6827783308367545736);
  });

  test('text for other apps has only tanween that every font knows', () {
    for (final verse in verses) {
      final text = quran.verseText(verse);
      expect(text, isNot(matches('[\u0656\u0657\u065E]')), reason: text);
      expect(text, isNot(contains('كـَ')));
    }
    expect(quran.verseText(const VerseRef(2, 2)), contains('هُدًى'));
    expect(quran.verseText(const VerseRef(112, 1)), endsWith('أَحَدٌ'));
    expect(
      quran.verseText(const VerseRef(52, 37)),
      contains('\u06E3'),
    );
  });

  test('surah names have the right hamza', () {
    expect(quran.surah(14).name, 'إبراهيم');
    expect(quran.surah(76).name, 'الإنسان');
    expect(quran.surah(82).name, 'الانفطار');
    expect(quran.surah(84).name, 'الانشقاق');
  });

  testWidgets('a verse is shown in the mushaf font', (tester) async {
    await pumpQuranApp(tester, prefs: {'reader.lastPage': 5});
    await tester.longPressAt(drawnWords(tester).first.center);
    await tester.pumpAndSettle();
    await tester.tap(find.text('نسخ الآية أو حفظ علامة'));
    await tester.pumpAndSettle();
    final text = tester.widget<Text>(find.byKey(const Key('verse-text')));
    expect(text.data, quran.glyphText(const VerseRef(2, 25)));
    expect(text.style!.fontFamily, 'packages/qcf_quran_lite/hafs');
  });

  testWidgets('the index opens with all surahs after a search', (tester) async {
    await pumpQuranApp(tester);
    await tester.tap(find.byTooltip('الفهرس'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'قققق');
    await tester.pumpAndSettle();
    expect(find.textContaining('لا توجد نتيجة.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'الكهف');
    await tester.pumpAndSettle();
    await tester.tap(find.text('سورة الكهف'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('الفهرس'));
    await tester.pumpAndSettle();
    // Not the search: the whole list, at the surah just opened.
    expect(find.text('السور'), findsOneWidget);
    expect(find.text('سورة الإسراء').hitTestable(), findsOneWidget);
    expect(find.text('سورة الكهف').hitTestable(), findsOneWidget);
    expect(find.text('سورة مريم').hitTestable(), findsOneWidget);
  });

  for (final (theme, icons) in const [
    ('cream', Brightness.dark),
    ('white', Brightness.dark),
    ('night', Brightness.light),
    ('highContrast', Brightness.light),
  ]) {
    testWidgets('$theme: the clock and battery show against the page', (
      tester,
    ) async {
      await pumpQuranApp(tester, prefs: {'reader.theme': theme});
      expect(SystemChrome.latestStyle!.statusBarIconBrightness, icons);
      await tester.tap(find.byTooltip('الفهرس'));
      await tester.pumpAndSettle();
      expect(SystemChrome.latestStyle!.statusBarIconBrightness, icons);
    });
  }
}
