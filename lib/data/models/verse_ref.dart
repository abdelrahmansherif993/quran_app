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
