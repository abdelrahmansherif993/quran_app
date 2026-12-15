import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../core/audio/opus_clip.dart';
import '../models/verse_ref.dart';

/// Word meanings, verse meanings and word recordings, all bundled with the
/// app (built by tool/word_data/build_word_data.py). Nothing is downloaded.
///
/// Sources (CC BY 4.0):
/// * word meanings and al-Mukhtasar: Tafsir Center for Quranic Studies;
/// * recordings: the QuranHive Word-by-Word Audio Dataset.
class WordInfoRepository {
  WordInfoRepository({required List<int> versesPerSurah, AssetBundle? bundle})
    : _bundle = bundle ?? rootBundle,
      _firstVerseOfSurah = _runningTotals(versesPerSurah);

  final AssetBundle _bundle;
  final List<int> _firstVerseOfSurah;

  static const meaningsAsset = 'assets/words/meanings.json';
  static const verseMeaningsAsset = 'assets/words/ayah_meanings.json';
  static const audioIndexAsset = 'assets/words/audio_index.bin';
  static String audioFileAsset(int file) =>
      'assets/words/audio/${file.toString().padLeft(2, '0')}.bin';

  Future<_Meanings>? _wordMeanings;
  Future<_Meanings>? _verseMeanings;
  Future<_AudioIndex>? _audioIndex;
  final Map<int, Future<ByteData>> _audioFiles = {};

  /// Reads the word files ahead, so the first answer comes quickly.
  void warmUp() {
    _wordMeanings ??= _loadMeanings(meaningsAsset);
    _audioIndex ??= _loadAudioIndex();
  }

  /// The meaning of [word], or null if it has none.
  Future<String?> meaning(WordRef word) async {
    final data = await (_wordMeanings ??= _loadMeanings(meaningsAsset));
    final ids = data.words[_verseIndex(word.verse)];
    if (word.index < 0 || word.index >= ids.length) return null;
    final text = data.texts[ids[word.index]];
    return text.isEmpty ? null : text;
  }

  /// The meaning of the whole verse (al-Mukhtasar).
  Future<String?> verseMeaning(VerseRef verse) async {
    final data = await (_verseMeanings ??= _loadMeanings(verseMeaningsAsset));
    final text = data.texts[_verseIndex(verse)];
    return text.isEmpty ? null : text;
  }

  /// Whether [word] has a recording (reads only the small index).
  Future<bool> hasRecording(WordRef word) async => await _clipId(word) != null;

  /// The recording of [word], or null if there is none.
  Future<OpusClip?> recording(WordRef word) async {
    final clip = await _clipId(word);
    if (clip == null) return null;
    final index = await _audioIndex!;

    final file = clip ~/ index.clipsPerFile;
    final bytes = await _audioFiles.putIfAbsent(
      file,
      () => _bundle.load(audioFileAsset(file)),
    );
    // Keep at most two recording files (~1 MB each) in memory.
    if (_audioFiles.length > 2) {
      _audioFiles.remove(_audioFiles.keys.firstWhere((k) => k != file));
    }
    return _clipAt(bytes, clip % index.clipsPerFile);
  }

  Future<int?> _clipId(WordRef word) async {
    final index = await (_audioIndex ??= _loadAudioIndex());
    final v = _verseIndex(word.verse);
    final first = index.firstWord[v];
    final count = index.firstWord[v + 1] - first;
    if (word.index < 0 || word.index >= count) return null;
    final clip = index.clips[first + word.index];
    return clip == 0xFFFF ? null : clip;
  }

  /// Every clip of one recording file, in order.
  @visibleForTesting
  static List<OpusClip> clipsInFile(ByteData bytes) => [
    for (var i = 0; i < bytes.getUint32(0, Endian.little); i++)
      _clipAt(bytes, i),
  ];

  /// File layout: u32 n, u32 offsets[n + 1], then per clip:
  /// u16 pre-skip, u16 packet count, u8 sizes[count], the packets.
  static OpusClip _clipAt(ByteData bytes, int slot) {
    final n = bytes.getUint32(0, Endian.little);
    final dataStart = 4 + 4 * (n + 1);
    var at = dataStart + bytes.getUint32(4 + 4 * slot, Endian.little);
    final preSkip = bytes.getUint16(at, Endian.little);
    final count = bytes.getUint16(at + 2, Endian.little);
    at += 4;
    final sizes = Uint8List.sublistView(bytes, at, at + count);
    at += count;
    final packets = <Uint8List>[];
    for (final size in sizes) {
      packets.add(Uint8List.sublistView(bytes, at, at + size));
      at += size;
    }
    return OpusClip(preSkip: preSkip, packets: packets);
  }

  int _verseIndex(VerseRef verse) =>
      _firstVerseOfSurah[verse.surah - 1] + verse.verse - 1;

  static List<int> _runningTotals(List<int> counts) {
    final out = <int>[];
    var sum = 0;
    for (final c in counts) {
      out.add(sum);
      sum += c;
    }
    return out;
  }

  Future<_Meanings> _loadMeanings(String asset) async {
    final json = jsonDecode(await _bundle.loadString(asset)) as Map;
    return _Meanings((json['texts'] as List).cast<String>(), [
      for (final verse in (json['words'] as List?) ?? const [])
        (verse as List).cast<int>(),
    ]);
  }

  Future<_AudioIndex> _loadAudioIndex() async {
    final bytes = await _bundle.load(audioIndexAsset);
    final magic = String.fromCharCodes(Uint8List.sublistView(bytes, 0, 4));
    if (magic != 'QWA1') throw const FormatException('Bad word audio index');
    final verses = bytes.getUint32(4, Endian.little);
    final words = bytes.getUint32(8, Endian.little);
    final perFile = bytes.getUint32(16, Endian.little);
    var at = 20;
    final firstWord = Int32List(verses + 1);
    for (var v = 0; v < verses; v++, at += 2) {
      firstWord[v + 1] = firstWord[v] + bytes.getUint16(at, Endian.little);
    }
    final clips = Uint16List(words);
    for (var w = 0; w < words; w++, at += 2) {
      clips[w] = bytes.getUint16(at, Endian.little);
    }
    return _AudioIndex(firstWord, clips, perFile);
  }
}

class _Meanings {
  _Meanings(this.texts, this.words);
  final List<String> texts;

  /// Per verse: for each word, the index of its meaning in [texts].
  final List<List<int>> words;
}

class _AudioIndex {
  _AudioIndex(this.firstWord, this.clips, this.clipsPerFile);

  /// Index of each verse's first word in [clips] (one extra at the end).
  final Int32List firstWord;
  final Uint16List clips;
  final int clipsPerFile;
}
