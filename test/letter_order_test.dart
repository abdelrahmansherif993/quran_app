import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/data/models/verse_ref.dart';
import 'package:quran_app/data/repositories/quran_repository.dart';

import 'support/pump_app.dart';

/// Every letter of every word is drawn to the left of the one before it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAppFonts);

  test('all 77,429 words: letters and words run right to left', () {
    final quran = QuranRepository();
    final wrong = <String>[];
    var count = 0;
    for (final surah in quran.surahs) {
      for (var v = 1; v <= surah.verseCount; v++) {
        final words = quran.glyphWords(VerseRef(surah.number, v));
        count += words.length;
        final painter = TextPainter(
          textDirection: TextDirection.rtl,
          text: TextSpan(
            text: words.join(' '),
            style: const TextStyle(
              fontFamily: 'hafs',
              package: 'qcf_quran_lite',
              fontSize: 20,
            ),
          ),
        )..layout();
        var offset = 0;
        double? left;
        for (final (i, word) in words.indexed) {
          for (var k = 0; k < word.length; k++) {
            if (word.codeUnitAt(k) == 0x200F) continue;
            // The pause mark over "الٓر" is placed by the letter before it.
            if (k > 0 && word.codeUnitAt(k - 1) != 0x200F) continue;
            final box = painter
                .getBoxesForSelection(
                  TextSelection(
                    baseOffset: offset + k,
                    extentOffset: offset + k + 1,
                  ),
                )
                .firstOrNull
                ?.toRect();
            if (box == null) continue;
            if (left != null && box.right > left + 0.1) {
              wrong.add('${surah.number}:$v word $i letter $k');
            }
            left = box.left;
          }
          offset += word.length + 1;
        }
        painter.dispose();
      }
    }
    expect(count, 77429);
    expect(wrong, isEmpty);
  });
}
