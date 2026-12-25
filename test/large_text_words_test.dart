import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qcf_quran_lite/qcf_quran_lite.dart';
import 'package:quran_app/data/models/verse_ref.dart';
import 'package:quran_app/data/repositories/quran_repository.dart';
import 'package:quran_app/viewmodels/reader_view_model.dart';
import 'package:quran_app/views/reader/widgets/word_finder.dart';

import 'support/pump_app.dart';

/// Checks every verse of large-text mode: all its words are there, in order,
/// whole (not split between two lines), inside the screen, and a press on
/// each one finds that very word.
void main() {
  setUpAll(loadAppFonts);
  final quran = QuranRepository();

  const chunks = [
    (1, 2), (3, 5), (6, 8), (9, 13), (14, 19), (20, 26), (27, 36), //
    (37, 49), (50, 77), (78, 114),
  ];
  for (final (width, fontSize) in const [(390.0, 30.0), (320.0, 56.0)]) {
    for (final (first, last) in chunks) {
      testWidgets('surahs $first-$last at size $fontSize on $width', (
        tester,
      ) async {
        final c = await pumpQuranApp(
          tester,
          size: Size(width, 6000),
          prefs: {'reader.mode': 'largeText', 'reader.fontSize': fontSize},
        );
        final wrong = <String>[];
        for (var s = first; s <= last; s++) {
          c.read(readerViewModelProvider.notifier).goToSurah(s);
          await tester.pumpAndSettle();
          final list = tester.widget<QuranSurahListView>(
            find.byType(QuranSurahListView),
          );
          final screen = tester.getRect(find.byType(QuranSurahListView));
          final context = tester.element(find.byType(QuranSurahListView));
          final count = quran.surah(s).verseCount;
          var next = 1;
          while (next <= count) {
            list.itemScrollController!.jumpTo(index: next == 1 ? 0 : next);
            await tester.pump();
            await tester.pump();
            final before = next;
            for (; next <= count; next++) {
              final item = find.byKey(ValueKey('ayah_${s}_${next}_false'));
              if (item.evaluate().isEmpty) break;
              final box = tester.getRect(item);
              if (box.bottom > screen.bottom && next > before) break;
              wrong.addAll(
                _checkVerse(
                  tester,
                  context,
                  item,
                  VerseRef(s, next),
                  quran,
                  screen,
                ),
              );
            }
            if (next == before) {
              wrong.add('$s:$next is not drawn');
              break;
            }
          }
        }
        expect(wrong, isEmpty, reason: 'WRONG=${wrong.length}');
      });
    }
  }
}

List<String> _checkVerse(
  WidgetTester tester,
  BuildContext context,
  Finder item,
  VerseRef verse,
  QuranRepository quran,
  Rect screen,
) {
  final name = '${verse.surah}:${verse.verse}';
  final words = quran.glyphWords(verse);
  final paragraph = tester.renderObject<RenderParagraph>(
    find.descendant(of: item, matching: find.byType(RichText)),
  );
  final leaves = <String>[];
  paragraph.text.visitChildren((span) {
    if (span is TextSpan && span.text != null) leaves.add(span.text!);
    return true;
  });
  final drawn = [
    for (final t in leaves)
      if (t.trim().isNotEmpty) t.trim(),
  ];
  if (drawn.length != words.length + 1) {
    return ['$name draws ${drawn.length - 1} of ${words.length} words'];
  }
  final wrong = <String>[];
  var start = 0;
  var i = -1;
  Rect? before;
  for (final text in leaves) {
    final selection = TextSelection(
      baseOffset: start,
      extentOffset: start + text.length,
    );
    start += text.length;
    if (text.trim().isEmpty) continue;
    i++;
    final isNumber = i == words.length;
    if (!isNumber && text.trim() != words[i]) {
      wrong.add('$name word $i is not the word of the mushaf');
      continue;
    }
    final boxes = paragraph
        .getBoxesForSelection(selection)
        .map((b) => b.toRect())
        .where((r) => r.width > 0.5)
        .toList();
    final rect = boxes.reduce((a, b) => a.expandToInclude(b));
    if (rect.height > boxes.first.height * 1.5) {
      wrong.add('$name word $i is split between two lines');
      continue;
    }
    // Each word sits to the left of the one before it, or on a new line.
    if (before != null &&
        rect.top < before.top + 1 &&
        rect.right > before.left + 0.5) {
      wrong.add('$name word $i is not after word ${i - 1}');
    }
    before = rect;
    final at = paragraph.localToGlobal(rect.topLeft) & rect.size;
    if (at.left < screen.left - 0.5 || at.right > screen.right + 0.5) {
      wrong.add('$name word $i goes off the screen');
    }
    if (at.center.dy > screen.bottom || at.center.dy < screen.top) continue;
    for (final part in const [0.2, 0.5, 0.8]) {
      final found = wordIndexAt(
        context,
        Offset(at.left + at.width * part, at.center.dy),
        words,
      );
      if (found != (isNumber ? null : i)) {
        wrong.add('$name word $i at $part found as $found');
      }
    }
  }
  return wrong;
}
