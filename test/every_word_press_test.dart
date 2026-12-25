import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qcf_quran_lite/qcf_quran_lite.dart';
import 'package:quran_app/data/models/verse_ref.dart';
import 'package:quran_app/data/repositories/quran_repository.dart';
import 'package:quran_app/viewmodels/reader_view_model.dart';
import 'package:quran_app/views/reader/widgets/word_finder.dart';

import 'support/pump_app.dart';

/// A word or an ayah number, and where it is drawn.
typedef _Drawn = ({String text, Offset at, double size, double width});

bool _isNumber(String text) {
  final rune = text.replaceAll('\u200f', '').trim().runes.last;
  return rune > 0xE959 && rune <= 0xE959 + 286;
}

/// Everything drawn under [root], line by line, right to left.
List<_Drawn> _drawn(RenderObject root) {
  final lines = <Object, List<_Drawn>>{};
  void visit(RenderObject node, RenderParagraph? line) {
    var parent = line;
    if (node is RenderParagraph) {
      final leaves = <String>[];
      node.text.visitChildren((span) {
        if (span is TextSpan && span.text != null) leaves.add(span.text!);
        return true;
      });
      if (leaves.isEmpty) parent = node;
      var start = 0;
      for (final text in leaves) {
        if (text.trim().isNotEmpty) {
          final rect = node
              .getBoxesForSelection(
                TextSelection(
                  baseOffset: start,
                  extentOffset: start + text.length,
                ),
              )
              .map((b) => b.toRect())
              .reduce((a, b) => a.expandToInclude(b));
          // Outside a printed line: the surah's title and basmala.
          if (line == null) break;
          (lines[line] ??= []).add((
            text: text.trim(),
            at: node.localToGlobal(rect.center),
            size: rect.height,
            width: rect.width,
          ));
        }
        start += text.length;
      }
    }
    node.visitChildren((child) => visit(child, parent));
  }

  visit(root, null);
  return [for (final line in lines.values) ...line];
}

void main() {
  setUpAll(loadAppFonts);
  final quran = QuranRepository();
  final versesOnPage = <int, List<VerseRef>>{};
  for (final surah in quran.surahs) {
    for (var v = 1; v <= surah.verseCount; v++) {
      final verse = VerseRef(surah.number, v);
      (versesOnPage[quran.pageOf(verse)] ??= []).add(verse);
    }
  }

  // Press every word where it is drawn: it must be found as that very word
  // of the verse, even when the same word comes twice in one verse.
  const chunk = 51;
  for (var first = 1; first <= 604; first += chunk) {
    final last = (first + chunk - 1).clamp(1, 604);
    testWidgets('mushaf: every word of pages $first-$last', (tester) async {
      final c = await pumpQuranApp(tester, prefs: {'reader.lastPage': first});
      final wrong = <String>[];
      for (var page = first; page <= last; page++) {
        c.read(readerViewModelProvider.notifier).goToPage(page);
        await tester.pump();
        await tester.pump();
        final view = tester.renderObject(find.byType(QuranPageView));
        final context = tester.element(find.byType(QuranPageView));
        final drawn = _drawn(view)
          ..sort((a, b) {
            final dy = a.at.dy - b.at.dy;
            if (dy.abs() > a.size / 3) return dy.sign.toInt();
            return b.at.dx.compareTo(a.at.dx);
          });
        final expected = <({VerseRef verse, int? index, String text})>[
          for (final verse in versesOnPage[page]!) ...[
            for (final (i, w) in quran.glyphWords(verse).indexed)
              (verse: verse, index: i, text: w),
            (verse: verse, index: null, text: ''),
          ],
        ];
        if (drawn.length != expected.length) {
          wrong.add('page $page: ${drawn.length} drawn, ${expected.length}');
          continue;
        }
        for (var i = 0; i < drawn.length; i++) {
          final e = expected[i];
          if (e.index == null
              ? !_isNumber(drawn[i].text)
              : drawn[i].text != e.text) {
            wrong.add('page $page item $i is not ${e.verse} word ${e.index}');
            break;
          }
          for (final part in const [-0.3, 0.0, 0.3]) {
            final found = wordIndexAt(
              context,
              drawn[i].at.translate(drawn[i].width * part, 0),
              quran.glyphWords(e.verse),
            );
            if (found != e.index) {
              wrong.add(
                'p$page ${e.verse.surah}:${e.verse.verse} '
                'word ${e.index} at $part found as $found',
              );
            }
          }
        }
      }
      expect(wrong, isEmpty, reason: 'WRONG=${wrong.length}');
    });
  }
}
