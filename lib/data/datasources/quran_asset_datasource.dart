import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../core/constants.dart';
import '../models/ayah.dart';
import '../models/quran_data.dart';
import '../models/surah.dart';

/// Reads the bundled Quran text (Uthmani script, Hafs narration).
///
/// JSON shape: `[{n, name, tr, type: 'm'|'d', v: [[text, page, juz], ...]}]`
class QuranAssetDataSource {
  const QuranAssetDataSource(this._bundle);
  final AssetBundle _bundle;

  Future<QuranData> load() async {
    final raw = await _bundle.loadString(AppConstants.quranAsset);
    return compute(_parse, raw);
  }

  static QuranData _parse(String raw) {
    final list = jsonDecode(raw) as List<dynamic>;
    final surahs = <Surah>[];
    for (final item in list) {
      final json = item as Map<String, dynamic>;
      final number = json['n'] as int;
      final verses = json['v'] as List<dynamic>;
      final ayahs = <Ayah>[
        for (var i = 0; i < verses.length; i++)
          Ayah(
            surahNumber: number,
            number: i + 1,
            text: (verses[i] as List)[0] as String,
            page: (verses[i] as List)[1] as int,
            juz: (verses[i] as List)[2] as int,
          ),
      ];
      surahs.add(
        Surah(
          number: number,
          name: json['name'] as String,
          transliteration: json['tr'] as String,
          revelationType: json['type'] == 'm'
              ? RevelationType.meccan
              : RevelationType.medinan,
          ayahs: List.unmodifiable(ayahs),
        ),
      );
    }
    return QuranData(List.unmodifiable(surahs));
  }
}
