import 'package:flutter/foundation.dart';
import 'package:qcf_quran_lite/qcf_quran_lite.dart' as qcf;

import '../../core/utils/arabic_utils.dart';
import '../models/verse_ref.dart';
import 'quran_repository.dart';

/// A verse that has the searched words.
@immutable
class VerseMatch {
  const VerseMatch(this.verse, this.words, {required this.isWholeWord});
  final VerseRef verse;

  /// Which words of the verse, as in [WordRef.index], in order.
  final List<int> words;

  /// The word itself ("نور", "النور", "ونور"), not only its letters inside
  /// another one ("تنور").
  final bool isWholeWord;
}

/// Finds words in the Quran, written the way people type them today.
///
/// The library has every verse in today's spelling next to the mushaf's
/// ("الصلاة" next to "ٱلصَّلَوٰةَ"), so nothing is added to the app for this.
class VerseSearchRepository {
  VerseSearchRepository(this._quran);
  final QuranRepository _quran;

  late final List<_Verse> _verses = _index(ArabicUtils.searchKey);

  /// For what is spelled another way ("الرحمان", "مسئول", "السموات"): no alefs
  /// and no hamzas. Only made if a search needs it.
  late final List<_Verse> _looseVerses = _index(_looseKey);

  /// Verses with [query], the whole word first, each group in mushaf order.
  /// A single letter finds nothing: it is in almost every verse.
  List<VerseMatch> search(String query) {
    if (ArabicUtils.searchKey(query).replaceAll(' ', '').length < 2) {
      return const [];
    }
    final found = _search(_verses, ArabicUtils.searchKey(query));
    if (found.isNotEmpty) return found;
    final loose = _looseKey(query);
    // Too little left to go by ("اؤ" would become nothing).
    if (loose.replaceAll(' ', '').length < 2) return const [];
    return _search(_looseVerses, loose);
  }

  static List<VerseMatch> _search(List<_Verse> verses, String query) {
    final letters = query.replaceAll(' ', '');
    final forms = [
      (letters, 0),
      // "الناس" is also in "للناس", and "الله" in "لله".
      if (letters.startsWith('ال') && letters.length > 3)
        (
          letters[2] == 'ل'
              ? 'ل${letters.substring(2)}'
              : 'لل${letters.substring(2)}',
          1,
        ),
    ];
    final whole = <VerseMatch>[], part = <VerseMatch>[];
    for (final verse in verses) {
      final words = <int>{};
      var isWhole = false;
      for (final (form, kind) in forms) {
        for (
          var at = verse.letters.indexOf(form);
          at >= 0;
          at = verse.letters.indexOf(form, at + 1)
        ) {
          final end = at + form.length;
          final first = verse.wordAt(at), last = verse.wordAt(end - 1);
          final atStart = _prefixes.contains(
            verse.letters.substring(verse.starts[first], at),
          );
          // Several words must be the same words, not letters that happen to
          // follow each other ("من نور" is not in "المن نوركم").
          if (first != last && !(atStart && query.contains(' '))) continue;
          if (kind == 1 && !atStart) continue;
          final wholeHere = atStart && end == verse.endOf(last);
          if (wholeHere && !isWhole) {
            isWhole = true;
            words.clear(); // only the word itself is marked
          }
          if (wholeHere == isWhole) {
            words.addAll([for (var w = first; w <= last; w++) w]);
          }
        }
      }
      if (words.isEmpty) continue;
      (isWhole ? whole : part).add(
        VerseMatch(
          verse.ref,
          List.unmodifiable(words.toList()..sort()),
          isWholeWord: isWhole,
        ),
      );
    }
    return [...whole, ...part];
  }

  /// What Arabic joins to the start of a word: and, so, with, for, like, the.
  static final _prefixes = {
    for (final a in ['', 'و', 'ف', 'ا'])
      for (final b in ['', 'ب', 'ل', 'ك', 'س', 'ال', 'بال', 'كال', 'لل'])
        '$a$b',
    // The same without alefs.
    for (final a in ['و', 'ف', ''])
      for (final b in ['بل', 'كل']) '$a$b',
  };

  /// Each verse's words as they are searched.
  @visibleForTesting
  Iterable<(VerseRef, List<String>)> get indexedWords => _verses.map(
    (v) => (
      v.ref,
      [
        for (var w = 0; w < v.starts.length; w++)
          v.letters.substring(v.starts[w], v.endOf(w)),
      ],
    ),
  );

  static String _looseKey(String text) =>
      ArabicUtils.searchKey(text.replaceAll(RegExp('[ؤئ]'), ''))
          .replaceAll('ا', '')
          .replaceAll(RegExp('و+'), 'و')
          .trim();

  List<_Verse> _index(String Function(String) key) => [
    for (final verse in qcf.activeQuran.cast<Map<String, Object>>())
      _Verse(VerseRef(verse['sora']! as int, verse['aya_no']! as int), [
        for (final word in _plainWords(verse)) key(word),
      ]),
  ];

  /// Words the mushaf font draws as one with the next (verse: word).
  static final _drawnTogether = {
    const VerseRef(12, 11): 2, // ما لك
    const VerseRef(41, 47): 24, // ما منا
    const VerseRef(41, 51): 5, // ونأى بجانبه
  };

  /// The verse in today's spelling, one item for each word of the mushaf.
  List<String> _plainWords(Map<String, Object> verse) {
    final ref = VerseRef(verse['sora']! as int, verse['aya_no']! as int);
    final plain = (verse['aya_text_emlaey']! as String).trim().split(_spaces);
    // In 59 verses today's spelling parts what the mushaf writes together:
    // "أو لم" (أَوَلَمۡ), "ها أنتم" (هَٰٓأَنتُمۡ), "لو ما" (لَّوۡمَا).
    if (plain.any(_parted.contains)) {
      final mushaf = _quran.uthmanicText(ref).split(_spaces);
      for (var i = 0; i < mushaf.length && plain.length > mushaf.length; i++) {
        if (_parted.contains(plain[i]) &&
            ArabicUtils.searchKey(mushaf[i]).length > 2) {
          plain[i] += plain.removeAt(i + 1);
        }
      }
    }
    if (_drawnTogether[ref] case final i?) {
      plain[i] += plain.removeAt(i + 1);
    }
    return plain;
  }

  static final _spaces = RegExp(r'\s+');
  static const _parted = {'أو', 'ها', 'لو'};
}

/// A verse's letters without spaces, and where each word starts in them.
class _Verse {
  _Verse(this.ref, List<String> words) : letters = words.join() {
    var at = 0;
    for (final word in words) {
      starts.add(at);
      at += word.length;
    }
  }

  final VerseRef ref;
  final String letters;
  final List<int> starts = [];

  int wordAt(int letter) => starts.lastIndexWhere((start) => start <= letter);
  int endOf(int word) =>
      word + 1 < starts.length ? starts[word + 1] : letters.length;
}
