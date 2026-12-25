import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/utils/arabic_utils.dart';
import 'package:quran_app/data/models/verse_ref.dart';
import 'package:quran_app/data/repositories/quran_repository.dart';

void main() {
  final quran = QuranRepository();

  test('Al-Jinn is a Meccan surah; 86 are Meccan, 28 Medinan', () {
    expect(quran.surah(72).isMeccan, isTrue);
    expect(quran.surahs.where((s) => s.isMeccan), hasLength(86));
  });

  test('copied verses hold words only, without page marks', () {
    for (final surah in quran.surahs) {
      for (var v = 1; v <= surah.verseCount; v++) {
        final text = quran.verseText(VerseRef(surah.number, v));
        expect(text, isNot(matches('[۞\u00A0\n]|  |^ | \$')));
        expect(text, isNotEmpty);
      }
    }
  });

  test('a page where a juz starts shows the new juz', () {
    for (final (i, page) in quran.juzStartPages.indexed) {
      expect(quran.juzOfPage(page), i + 1);
      if (i > 0) expect(quran.juzOfPage(page - 1), i);
    }
    expect(quran.juzOfPage(604), 30);
  });

  test('numbers with their nouns', () {
    expect(ArabicUtils.verses(3), '٣ آيات');
    expect(ArabicUtils.verses(7), '٧ آيات');
    expect(ArabicUtils.verses(11), '١١ آية');
    expect(ArabicUtils.verses(286), '٢٨٦ آية');
    expect(ArabicUtils.toWesternDigits('٣٦ ۴ 5'), '36 4 5');
  });
}
