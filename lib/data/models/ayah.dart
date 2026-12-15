import 'package:material_ui/material_ui.dart' show immutable;

@immutable
class Ayah {
  const Ayah({
    required this.surahNumber,
    required this.number,
    required this.text,
    required this.page,
    required this.juz,
  });

  final int surahNumber;

  /// Verse number inside its surah (1-based).
  final int number;
  final String text;
  final int page;
  final int juz;

  @override
  bool operator ==(Object other) =>
      other is Ayah &&
      other.surahNumber == surahNumber &&
      other.number == number;

  @override
  int get hashCode => Object.hash(surahNumber, number);
}
