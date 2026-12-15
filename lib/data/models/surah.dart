import 'package:material_ui/material_ui.dart' show immutable;

import 'ayah.dart';

enum RevelationType {
  meccan('مكية'),
  medinan('مدنية');

  const RevelationType(this.label);
  final String label;
}

@immutable
class Surah {
  const Surah({
    required this.number,
    required this.name,
    required this.transliteration,
    required this.revelationType,
    required this.ayahs,
  });

  final int number;
  final String name;
  final String transliteration;
  final RevelationType revelationType;
  final List<Ayah> ayahs;

  int get ayahCount => ayahs.length;
  int get startPage => ayahs.first.page;
  int get juz => ayahs.first.juz;

  /// Every surah except Al-Fatiha (where it is verse 1) and At-Tawbah
  /// is preceded by the basmala.
  bool get hasBasmalaHeader => number != 1 && number != 9;

  String get fullName => 'سورة $name';
}
