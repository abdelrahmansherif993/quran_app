import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/models/verse_ref.dart';

/// A press on the Quran text: the verse, and the word if one was pressed.
typedef QuranPress = void Function(VerseRef verse, int? word);

/// Finds which word of a verse is under [position] (global coordinates).
///
/// The mushaf library draws each word as its own text span, followed by a
/// one-space span, and ends a verse with the ayah-number ornament. This takes
/// the letter nearest to the finger and the words around it, then places them
/// in [verseWords] (the verse's words, as drawn). Returns null when the press
/// is not on a word (for example on the ayah number).
/// Checked for every word of the Quran in test/every_word_press_test.dart.
int? wordIndexAt(
  BuildContext context,
  Offset position,
  List<String> verseWords,
) {
  final result = HitTestResult();
  WidgetsBinding.instance.hitTestInView(
    result,
    position,
    View.of(context).viewId,
  );
  for (final entry in result.path) {
    final target = entry.target;
    if (target is RenderParagraph) {
      final letter = target
          .getPositionForOffset(target.globalToLocal(position))
          .offset;
      return _place(target.text, letter, verseWords);
    }
  }
  return null;
}

int? _place(InlineSpan root, int letter, List<String> verseWords) {
  final leaves = <String>[];
  root.visitChildren((span) {
    if (span is TextSpan && span.text != null) leaves.add(span.text!);
    return true;
  });
  if (leaves.isEmpty) return null;
  bool isSpace(int i) => i < leaves.length && leaves[i].trim().isEmpty;
  bool isWord(int i) => !isSpace(i) && isSpace(i + 1);

  var at = 0;
  for (var end = leaves[0].length; letter >= end; end += leaves[at].length) {
    if (at == leaves.length - 1) break;
    at++;
  }
  if (isSpace(at)) at--; // between two words: take the one before the gap
  if (at < 0 || !isWord(at)) return null;

  final words = <String>[];
  var position = -1;
  for (var i = 0; i < leaves.length; i++) {
    if (!isWord(i)) continue;
    if (i == at) position = words.length;
    words.add(leaves[i]);
  }
  var endsVerse = !isSpace(leaves.length - 1); // the ayah number is last
  // In a few verses the library draws the ayah number like a word (12:11).
  if (!verseWords.contains(words.last)) {
    words.removeLast();
    endsVerse = true;
  }
  if (position >= words.length) return null; // the press was on the number
  if (endsVerse) {
    // "... قرينا فساء قرينا" (4:38): the last words, not an earlier match.
    final start = verseWords.length - words.length;
    return start < 0 ? null : start + position;
  }
  // Where this run of words starts in the verse (a verse can span lines).
  for (var start = 0; start + words.length <= verseWords.length; start++) {
    var same = true;
    for (var k = 0; k < words.length && same; k++) {
      same = verseWords[start + k] == words[k];
    }
    if (same) return start + position;
  }
  return null;
}
