import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: implementation_imports
import 'package:qcf_quran_lite/src/services/parsed_quran_data.dart';
// ignore: implementation_imports
import 'package:qcf_quran_lite/src/widgets/quran_line.dart';
import 'package:quran_app/data/models/verse_ref.dart';
import 'package:quran_app/data/repositories/quran_repository.dart';
import 'package:quran_app/viewmodels/reader_view_model.dart';

import 'support/pump_app.dart';

/// The number at the end of every verse is a number to the library: it has its
/// own color and opens the verse when it is tapped.
void main() {
  setUpAll(loadAppFonts);

  testWidgets('all 6,236 verse numbers, once each, last in their verse', (
    tester,
  ) async {
    final container = await pumpQuranApp(tester);
    final numbers = <VerseRef>[];
    for (var page = 1; page <= 604; page++) {
      container.read(readerViewModelProvider.notifier).goToPage(page);
      await tester.pumpAndSettle();
      for (final line in tester.widgetList<QuranLine>(find.byType(QuranLine))) {
        // The library keeps the verses of a line last to first.
        for (final ParsedAyahData part in line.parsedAyahs.reversed) {
          for (final word in part.words.where((w) => w.isGlyph)) {
            expect(word, part.words.last);
            numbers.add(VerseRef(part.surahNumber, part.ayahNumber));
          }
        }
      }
    }
    expect(numbers, hasLength(6236));
    expect(numbers.toSet(), hasLength(6236));
  }, timeout: const Timeout(Duration(minutes: 5)));

  testWidgets('the three with the misplaced space open when tapped', (
    tester,
  ) async {
    final container = await pumpQuranApp(tester);
    final quran = QuranRepository();
    for (final (verse, glyph) in const [
      (VerseRef(12, 11), '\uE964'),
      (VerseRef(41, 47), '\uE988'),
      (VerseRef(41, 51), '\uE98C'),
    ]) {
      container
          .read(readerViewModelProvider.notifier)
          .goToPage(quran.pageOf(verse));
      await tester.pumpAndSettle();
      final line = tester.allRenderObjects
          .whereType<RenderParagraph>()
          .firstWhere((p) => p.text.toPlainText().contains(glyph));
      final at = line.text.toPlainText().indexOf(glyph);
      final box = line.getBoxesForSelection(
        TextSelection(baseOffset: at, extentOffset: at + 1),
      );
      await tester.tapAt(line.localToGlobal(box.first.toRect().center));
      await tester.pumpAndSettle();
      final text = tester.widget<Text>(find.byKey(const Key('verse-text')));
      expect(text.data, quran.glyphText(verse));
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
    }
  });
}
