// Builds assets/widget/pages.jsonl, the Quran text the home screen widget
// shows (Android and iOS read it natively, the app does not use it).
//
//   flutter test tool/widget_data/build_widget_pages_test.dart
//
// One line per mushaf page (line 1 = page 1):
//   {"t": "سورة البقرة", "j": 1, "p": [part, ...]}
// A part is one screen of the widget: {"h": "سورة البقرة", "b": 1, "x": "..."}
// "x" is for the King Fahd Complex font (see QuranRepository.uthmanicText).
// "h" (a surah starts here) and "b" (show the basmala) are optional.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:qcf_quran_lite/qcf_quran_lite.dart';
import 'package:quran_app/data/models/verse_ref.dart';
import 'package:quran_app/data/repositories/quran_repository.dart';

/// Most characters (letters + marks) on one widget screen.
const _budget = 260;

const _digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
String _ar(int n) =>
    n.toString().split('').map((d) => _digits[int.parse(d)]).join();

final _quran = QuranRepository();

// A no-break space, so a verse number never stands apart from its verse.
String _verse(int s, int a) =>
    '${_quran.uthmanicText(VerseRef(s, a))}\u00A0﴿${_ar(a)}﴾';

void main() {
  test('build widget pages', () {
    final lines = <String>[];
    for (var page = 1; page <= 604; page++) {
      final parts = <Map<String, Object>>[];
      var current = StringBuffer();
      Map<String, Object> head = {};

      void flush() {
        if (current.isEmpty) return;
        parts.add({...head, 'x': current.toString()});
        current = StringBuffer();
        head = {};
      }

      void add(String piece) {
        if (current.isNotEmpty && current.length + 1 + piece.length > _budget) {
          flush();
        }
        if (current.isNotEmpty) current.write(' ');
        current.write(piece);
      }

      final segments = getPageData(page).cast<Map>();
      for (final seg in segments) {
        final s = seg['surah'] as int;
        for (var a = seg['start'] as int; a <= (seg['end'] as int); a++) {
          if (a == 1) {
            flush();
            head = {
              'h': _quran.surah(s).fullName,
              if (s != 1 && s != 9) 'b': 1,
            };
          }
          final text = _verse(s, a);
          if (text.length <= _budget) {
            add(text);
          } else {
            // A long verse: split it between words.
            for (final word in text.split(' ')) {
              add(word);
            }
          }
        }
      }
      flush();

      final names = [
        for (final seg in segments) _quran.surah(seg['surah'] as int).name,
      ];
      lines.add(
        jsonEncode({
          't': names.length == 1 ? 'سورة ${names.first}' : names.join(' • '),
          'j': _quran.juzOfPage(page),
          'p': parts,
        }),
      );
    }
    final out = File('assets/widget/pages.jsonl')..createSync(recursive: true);
    out.writeAsStringSync('${lines.join('\n')}\n');
  });
}
