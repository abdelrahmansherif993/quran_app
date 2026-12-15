// Dumps the mushaf's words, verse by verse, for build_word_data.py.
//
//   DUMP=/tmp/mushaf_words.json flutter test tool/word_data/dump_mushaf_words_test.dart
//
// Each entry: [surah, verse, glyph words (no ayah-number glyph), unicode words].
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:qcf_quran_lite/qcf_quran_lite.dart';

void main() {
  test('dump mushaf words', () {
    List<String> split(Object? text) => text
        .toString()
        .replaceAll('\n', ' ')
        .replaceAll(' ', ' ')
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();

    final out = [
      for (final verse in activeQuran)
        [
          verse['sora'],
          verse['aya_no'],
          // The last chunk is the ayah-number ornament.
          (split(verse['aya_text_othmanic'])..removeLast()).length,
          split(verse['aya_text']),
        ],
    ];
    File(Platform.environment['DUMP']!).writeAsStringSync(jsonEncode(out));
  });
}
