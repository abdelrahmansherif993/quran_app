import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_app/core/utils/arabic_utils.dart';
import 'package:quran_app/data/models/verse_ref.dart';
import 'package:quran_app/data/repositories/quran_repository.dart';
import 'package:quran_app/data/repositories/verse_search_repository.dart';
import 'package:quran_app/viewmodels/index_view_model.dart';
import 'package:quran_app/viewmodels/reader_view_model.dart';

import 'support/pump_app.dart';

void main() {
  final quran = QuranRepository();
  final search = VerseSearchRepository(quran);
  List<VerseMatch> whole(String q) =>
      search.search(q).where((m) => m.isWholeWord).toList();
  String word(VerseMatch m) => m.words
      .map((w) => search.indexedWords.firstWhere((v) => v.$1 == m.verse).$2[w])
      .join(' ');

  group('words', () {
    test('each searched word is the word at that place in the mushaf', () {
      final wrong = <String>[];
      var words = 0;
      for (final (verse, plain) in search.indexedWords) {
        words += plain.length;
        final mushaf = quran.uthmanicText(verse).split(RegExp(r'\s+'));
        // Two words the mushaf font draws as one.
        final joined = {(12, 11): 2, (41, 47): 24, (41, 51): 5};
        if (joined[(verse.surah, verse.verse)] case final i?) {
          mushaf[i] += mushaf.removeAt(i + 1);
        }
        if (plain.length != quran.glyphWords(verse).length) {
          wrong.add('${verse.surah}:${verse.verse} count');
          continue;
        }
        for (var i = 0; i < plain.length; i++) {
          final a = ArabicUtils.searchKey(plain[i]).split('').toSet();
          final b = ArabicUtils.searchKey(mushaf[i]).split('').toSet();
          const soft = {'ا', 'و', 'ي', 'ه', 'ت'};
          final off = a.difference(b).union(b.difference(a)).difference(soft);
          if (off.isNotEmpty) {
            wrong.add('${verse.surah}:${verse.verse} ${plain[i]}');
          }
        }
      }
      expect(words, 77429);
      // Written with other letters in the mushaf, same word.
      expect(wrong, ['2:245 ويبسط', '7:69 بسطه']);
    });

    test('every word of the Quran is found where it is', () {
      final places = <String, Set<VerseRef>>{};
      for (final (verse, words) in search.indexedWords) {
        for (final w in words) {
          (places[w] ??= {}).add(verse);
        }
      }
      final all = places.keys.where((w) => w.length > 1).toList();
      for (var i = 0; i < all.length; i += 12) {
        final found = {for (final m in whole(all[i])) m.verse};
        expect(found, containsAll(places[all[i]]!), reason: all[i]);
      }
    });

    test('the way people type', () {
      for (final (typed, verse) in const [
        ('الصلاة', VerseRef(2, 3)),
        ('الصلاه', VerseRef(2, 3)),
        ('الرحمن', VerseRef(1, 1)),
        ('الرحمان', VerseRef(1, 1)),
        ('الكتاب', VerseRef(2, 2)),
        ('يا أيها الناس', VerseRef(2, 21)),
        ('ياايها الناس', VerseRef(2, 21)),
        ('يأيها الناس', VerseRef(2, 21)),
        ('السماوات', VerseRef(2, 33)),
        ('السموات', VerseRef(2, 33)),
        ('مسئولا', VerseRef(17, 34)),
        ('مسؤولا', VerseRef(17, 34)),
        ('أولم يروا', VerseRef(13, 41)),
        ('أو لم يروا', VerseRef(13, 41)),
        ('ها أنتم هؤلاء', VerseRef(3, 66)),
        ('الله لا إله إلا هو الحي القيوم', VerseRef(2, 255)),
        ('ٱللَّهُ لَآ إِلَٰهَ إِلَّا هُوَ', VerseRef(2, 255)),
        ('قل هو الله احد', VerseRef(112, 1)),
        ('ابراهيم', VerseRef(2, 124)),
        ('داود', VerseRef(2, 251)),
        ('داوود', VerseRef(2, 251)),
        ('الزكاة', VerseRef(2, 43)),
        ('الحياة الدنيا', VerseRef(2, 85)),
        ('الليل', VerseRef(2, 164)),
        ('شيء', VerseRef(2, 20)),
        ('ما لك لا تأمنا', VerseRef(12, 11)),
        ('ان مع العسر يسرا', VerseRef(94, 6)),
        ('  الحمد   لله ', VerseRef(1, 2)),
        ('هذا', VerseRef(2, 25)),
        ('ذلك', VerseRef(2, 2)),
        ('ذالك', VerseRef(2, 2)),
        ('لكن', VerseRef(2, 12)),
      ]) {
        expect(
          search.search(typed).map((m) => m.verse),
          contains(verse),
          reason: typed,
        );
      }
    });

    test('the word itself comes first, marked at its place', () {
      final light = search.search('نور');
      expect(light.first.isWholeWord, isTrue);
      expect(light.last.isWholeWord, isFalse); // التنور ...
      for (final m in light.where((m) => m.isWholeWord)) {
        expect(word(m), matches(RegExp('^(و|ف|ب|ل|ك|ال|بال| |نور)+\$')));
      }
      final people = whole('الناس');
      expect(people.map((m) => m.verse), contains(const VerseRef(2, 83)));
      final kursi = whole('الحي القيوم');
      expect(kursi.map((m) => m.verse), const [
        VerseRef(2, 255),
        VerseRef(3, 2),
        VerseRef(20, 111), // لِلۡحَيِّ ٱلۡقَيُّومِ
      ]);
      expect(kursi.first.words, [5, 6]);
    });

    test('nothing for nothing', () {
      for (final q in ['', ' ', 'ا', 'ظظظ', 'abc', 'َُِ', '؟', 'ءؤ', '😀']) {
        expect(search.search(q), isEmpty, reason: q);
      }
    });
  });

  testWidgets('one box: page, surah, juz, verse', (tester) async {
    final c = await pumpQuranApp(tester);
    final sub = c.listen(searchResultsProvider, (_, _) {});
    addTearDown(sub.close);
    SearchResults find(String q) {
      c.read(surahFilterProvider.notifier).update(q);
      return c.read(searchResultsProvider);
    }

    for (var p = 1; p <= 604; p++) {
      expect(find('$p').page, p);
      expect(find('صفحة ${ArabicUtils.toArabicDigits(p)}').page, p);
    }
    expect(find('0').isEmpty, isTrue);
    expect(find('605').isEmpty, isTrue);
    expect(find('99999999999999999999').isEmpty, isTrue);
    for (var j = 1; j <= 30; j++) {
      expect(find('الجزء $j').juz, j);
      expect(find('جزء$j').juz, j);
    }
    for (final s in quran.surahs) {
      expect(find(s.name).surahs.first.number, s.number, reason: s.name);
      expect(find(s.fullName).surahs.first.number, s.number);
      expect(find('${s.number}').surahs.single.number, s.number);
      final last = VerseRef(s.number, s.verseCount);
      expect(find('${s.name} ${s.verseCount}').verse, last, reason: s.name);
      expect(find('${s.number}:${s.verseCount}').verse, last);
      expect(find('${s.name} ${s.verseCount + 1}').verse, isNull);
    }
    expect(find('سورة البقرة آية ٢٥٥').verse, const VerseRef(2, 255));
    expect(find('البقرة الآية 255').verse, const VerseRef(2, 255));
    expect(find('ياسين').surahs.first.number, 36);
    expect(find('تبارك').surahs.first.number, 67);
    expect(find('ق').surahs.first.number, 50);
  });

  group('in the app', () {
    for (final mode in ['mushaf', 'largeText']) {
      testWidgets('$mode: a word opens at its verse, marked', (tester) async {
        final c = await pumpQuranApp(tester, prefs: {'reader.mode': mode});
        await tester.tap(find.byTooltip('بحث'));
        await tester.pumpAndSettle();
        expect(tester.testTextInput.isVisible, isTrue);
        await tester.enterText(find.byType(TextField), 'الكوثر');
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('الآية ١ •').first);
        await tester.pumpAndSettle();
        var state = c.read(readerViewModelProvider);
        expect(state.verse, const VerseRef(108, 1));
        expect(state.currentPage, 602);
        expect(state.selectedWord, const WordRef(VerseRef(108, 1), 2));
        // The mark goes when the reader moves on.
        c.read(readerViewModelProvider.notifier).onPageChanged(603);
        state = c.read(readerViewModelProvider);
        expect(state.selectedWord, isNull);
      });

      testWidgets('$mode: the page number goes to any page', (tester) async {
        final c = await pumpQuranApp(tester, prefs: {'reader.mode': mode});
        for (final (typed, page) in [
          ('604', 604),
          ('٢٩٣', 293),
          ('1', 1),
          ('302', 302),
        ]) {
          await tester.tap(find.byTooltip('الذهاب إلى صفحة'));
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField), typed);
          await tester.pumpAndSettle();
          await tester.tap(find.text('اذهب'));
          await tester.pumpAndSettle();
          expect(find.text('اذهب'), findsNothing);
          expect(c.read(readerViewModelProvider).currentPage, page);
          expect(find.text(ArabicUtils.toArabicDigits(page)), findsWidgets);
        }
        // A number that is not a page goes nowhere, and says why.
        await tester.tap(find.byTooltip('الذهاب إلى صفحة'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), '700');
        await tester.pumpAndSettle();
        expect(find.text('اكتب رقمًا من ١ إلى ٦٠٤'), findsOneWidget);
        await tester.tap(find.text('اذهب'));
        await tester.pumpAndSettle();
        expect(c.read(readerViewModelProvider).currentPage, 302);
        // Dragging the bar, all the way to the end (left).
        await tester.drag(find.byType(Slider), const Offset(-600, 0));
        await tester.pumpAndSettle();
        await tester.tap(find.text('اذهب'));
        await tester.pumpAndSettle();
        expect(c.read(readerViewModelProvider).currentPage, 604);
      });
    }

    testWidgets('a big tablet on its side keeps the mark on both pages', (
      tester,
    ) async {
      final c = await pumpQuranApp(tester, size: const Size(1366, 1024));
      for (final verse in const [VerseRef(2, 255), VerseRef(2, 260)]) {
        c.read(readerViewModelProvider.notifier).goToVerse(verse, word: 1);
        await tester.pumpAndSettle();
        expect(c.read(readerViewModelProvider).selectedWord?.verse, verse);
      }
    });

    testWidgets('the index opens at the surah being read', (tester) async {
      for (final (page, name) in [
        (1, 'سورة الفاتحة'),
        (293, 'سورة الكهف'),
        (604, 'سورة الناس'),
      ]) {
        final c = await pumpQuranApp(tester, prefs: {'reader.lastPage': page});
        expect(c.read(readerViewModelProvider).currentPage, page);
        await tester.tap(find.byTooltip('الفهرس'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('أنت\u00A0هنا').hitTestable(),
          findsOneWidget,
        );
        if (page != 604) expect(find.text(name).hitTestable(), findsOneWidget);
        await tester.tap(find.text('الأجزاء'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('أنت\u00A0هنا').hitTestable(),
          findsOneWidget,
        );
        await tester.pumpWidget(const SizedBox());
      }
    });
  });
}
