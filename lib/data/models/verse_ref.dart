import 'package:material_ui/material_ui.dart' show immutable;

/// Points at one verse: surah number + verse number (both 1-based).
@immutable
class VerseRef {
  const VerseRef(this.surah, this.verse);
  final int surah;
  final int verse;

  @override
  bool operator ==(Object other) =>
      other is VerseRef && other.surah == surah && other.verse == verse;

  @override
  int get hashCode => Object.hash(surah, verse);
}

/// Points at one word of a verse, as printed in the mushaf.
@immutable
class WordRef {
  const WordRef(this.verse, this.index);
  final VerseRef verse;

  /// Zero-based position of the word in its verse (the ayah-number ornament
  /// is not a word), matching the words of `qcf_quran_lite`.
  final int index;

  @override
  bool operator ==(Object other) =>
      other is WordRef && other.verse == verse && other.index == index;

  @override
  int get hashCode => Object.hash(verse, index);
}
