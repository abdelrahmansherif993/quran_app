import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/rendering.dart';
import 'package:qcf_quran_lite/qcf_quran_lite.dart';
import 'package:quran_app/app.dart';
import 'package:quran_app/core/services/screen_awake.dart';
import 'package:quran_app/data/models/verse_ref.dart';
import 'package:quran_app/data/repositories/quran_repository.dart';
import 'package:quran_app/providers/core_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoAwake implements ScreenAwake {
  @override
  Future<void> set({required bool on}) async {}
}

/// What the eye reads on the page: lines from top to bottom, and in each line
/// the words (and ayah-number ornaments) from right to left, by where they are
/// really drawn.
List<String> _readPage(WidgetTester tester) {
  final lines = <RenderParagraph, List<(double, String)>>{};
  final view = tester.renderObject(find.byType(QuranPageView));
  void visit(RenderObject node, RenderParagraph? line) {
    if (node is RenderParagraph) {
      if (line == null) {
        line = node; // a printed line: its children are the verse fragments
      } else {
        final leaves = <String>[];
        node.text.visitChildren((span) {
          if (span is TextSpan && span.text != null) leaves.add(span.text!);
          return true;
        });
        var at = 0;
        for (final text in leaves) {
          if (text.trim().isNotEmpty) {
            final box = node
                .getBoxesForSelection(
                  TextSelection(baseOffset: at, extentOffset: at + text.length),
                )
                .map((b) => b.toRect())
                .reduce((a, b) => a.expandToInclude(b));
            (lines[line] ??= []).add((
              node.localToGlobal(box.center).dx,
              text.trim(),
            ));
          }
          at += text.length;
        }
      }
    }
    node.visitChildren((child) => visit(child, line));
  }

  visit(view, null);
  final ordered = lines.entries.toList()
    ..sort(
      (a, b) => a.key
          .localToGlobal(Offset.zero)
          .dy
          .compareTo(b.key.localToGlobal(Offset.zero).dy),
    );
  return [
    for (final line in ordered)
      ...(line.value..sort((a, b) => b.$1.compareTo(a.$1))).map((w) => w.$2),
  ];
}

/// Without the invisible right-to-left marks in the glyph text.
String _plain(List<String> words) => words.join(' ').replaceAll('\u200f', '');

void main() {
  final quran = QuranRepository();

  // Every page of the mushaf, read as it is drawn, is the Quran in order.
  testWidgets('all 604 pages read in the right order', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'reader.lastPage': 1});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          screenAwakeProvider.overrideWithValue(_NoAwake()),
        ],
        child: const QuranApp(),
      ),
    );
    await tester.pumpAndSettle();
    final pages = tester
        .widget<QuranPageView>(find.byType(QuranPageView))
        .pageController;

    final expected = <int, List<String>>{};
    for (final surah in quran.surahs) {
      for (var v = 1; v <= surah.verseCount; v++) {
        final verse = VerseRef(surah.number, v);
        (expected[quran.pageOf(verse)] ??= []).addAll([
          ...quran.glyphWords(verse),
          // The font's ornament for ayah number v.
          String.fromCharCode(0xE959 + v),
        ]);
      }
    }
    expect(expected, hasLength(604));

    final wrong = <int>[];
    var words = 0;
    for (var page = 1; page <= 604; page++) {
      pages.jumpToPage(page - 1);
      await tester.pump();
      final read = _readPage(tester);
      words += read.length;
      if (_plain(read) != _plain(expected[page]!)) wrong.add(page);
    }
    expect(wrong, isEmpty, reason: '${wrong.length} pages out of order');
    expect(words, 77429 + 6236); // every word and every ayah number
  });
}
