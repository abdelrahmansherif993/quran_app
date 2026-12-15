import 'package:material_ui/material_ui.dart' show immutable;

@immutable
class SurahInfo {
  const SurahInfo({
    required this.number,
    required this.name,
    required this.isMeccan,
    required this.verseCount,
    required this.startPage,
  });

  final int number;

  /// Arabic name, e.g. "البقرة".
  final String name;
  final bool isMeccan;
  final int verseCount;
  final int startPage;

  String get fullName => 'سورة $name';
  String get revelationLabel => isMeccan ? 'مكية' : 'مدنية';
}
