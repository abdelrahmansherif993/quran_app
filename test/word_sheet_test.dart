import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quran_app/app.dart';
import 'package:quran_app/core/audio/opus_clip.dart';
import 'package:quran_app/core/services/screen_awake.dart';
import 'package:quran_app/core/services/word_audio_player.dart';
import 'package:quran_app/data/models/verse_ref.dart';
import 'package:quran_app/data/repositories/quran_repository.dart';
import 'package:quran_app/data/repositories/word_info_repository.dart';
import 'package:quran_app/providers/core_providers.dart';
import 'package:quran_app/viewmodels/reader_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/word_spans.dart';

class _FakeAwake implements ScreenAwake {
  @override
  Future<void> set({required bool on}) async {}
}

class _FakePlayer implements WordAudioPlayer {
  final played = <OpusClip>[];
  @override
  Future<void> play(OpusClip clip) async => played.add(clip);
  @override
  Future<void> stop() async {}
}

final _quran = QuranRepository();
WordInfoRepository _words() => WordInfoRepository(
  versesPerSurah: [for (final s in _quran.surahs) s.verseCount],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('bundled word data', () {
    test('every verse has one meaning per printed word', () async {
      final repo = _words();
      for (final surah in _quran.surahs) {
        for (var v = 1; v <= surah.verseCount; v++) {
          final verse = VerseRef(surah.number, v);
          final count = _quran.glyphWords(verse).length;
          expect(await repo.meaning(WordRef(verse, count - 1)), isNotNull);
          expect(await repo.meaning(WordRef(verse, count)), isNull);
        }
      }
    });

    test('meanings come from the Tafsir Center, word by word', () async {
      final repo = _words();
      // بِسۡمِ
      expect(
        await repo.meaning(const WordRef(VerseRef(1, 1), 0)),
        startsWith('الباء للاستعانة'),
      );
      // خَتَمَ
      expect(
        await repo.meaning(const WordRef(VerseRef(2, 7), 0)),
        contains('طبع'),
      );
      // الٓمٓ (numbered 5 in the source)
      expect(
        await repo.meaning(const WordRef(VerseRef(2, 1), 0)),
        startsWith('حروف هجائية'),
      );
      // مَالَكَ is one printed word but two in the source: both meanings.
      final malak = await repo.meaning(const WordRef(VerseRef(12, 11), 2));
      expect(malak, contains('اسم يستفهم'));
      expect(malak, contains('اللام'));
      // The word after it is لَا.
      expect(
        await repo.meaning(const WordRef(VerseRef(12, 11), 3)),
        contains('نافية'),
      );
    });

    test(
      'only one word has no meaning of its own, and none is a slip',
      () async {
        final repo = _words();
        final quran = QuranRepository();
        final none = <WordRef>[];
        for (var s = 1; s <= 114; s++) {
          for (var v = 1; v <= quran.surah(s).verseCount; v++) {
            final verse = VerseRef(s, v);
            for (var w = 0; w < quran.glyphWords(verse).length; w++) {
              final text = await repo.meaning(WordRef(verse, w));
              if (text == null) {
                none.add(WordRef(verse, w));
              } else {
                expect(text, isNot(matches(RegExp('[;,>]|""'))));
              }
            }
          }
        }
        expect(none, const [WordRef(VerseRef(7, 68), 3)]);
        expect(await repo.verseMeaning(const VerseRef(7, 68)), isNotEmpty);
      },
    );

    test('every verse has its meaning (al-Mukhtasar)', () async {
      final repo = _words();
      expect(
        await repo.verseMeaning(const VerseRef(2, 7)),
        startsWith('لأن الله طبع على قلوبهم'),
      );
      expect(await repo.verseMeaning(const VerseRef(114, 6)), isNotEmpty);
    });

    test('every printed word has a recording', () async {
      final repo = _words();
      var words = 0;
      for (final surah in _quran.surahs) {
        for (var v = 1; v <= surah.verseCount; v++) {
          final verse = VerseRef(surah.number, v);
          final count = _quran.glyphWords(verse).length;
          for (var w = 0; w < count; w++) {
            expect(
              await repo.hasRecording(WordRef(verse, w)),
              isTrue,
              reason: '${surah.number}:$v word $w',
            );
            words++;
          }
          expect(await repo.hasRecording(WordRef(verse, count)), isFalse);
        }
      }
      expect(words, 77429);
    });

    test('every recording file reads back as Opus clips', () async {
      var clips = 0;
      for (var file = 0; ; file++) {
        final ByteData bytes;
        try {
          bytes = await rootBundle.load(
            WordInfoRepository.audioFileAsset(file),
          );
        } on FlutterError {
          break; // past the last file
        }
        for (final clip in WordInfoRepository.clipsInFile(bytes)) {
          expect(clip.preSkip, 312);
          expect(clip.packets, isNotEmpty);
          expect(clip.packets.every((p) => p.isNotEmpty), isTrue);
          clips++;
        }
      }
      expect(clips, 19495);
    });

    test('a recording is a second or two of mono Opus', () async {
      final clip = await _words().recording(const WordRef(VerseRef(1, 2), 0));
      expect(clip!.preSkip, 312);
      final seconds = clip.totalSamples / 48000;
      expect(seconds, inInclusiveRange(0.3, 4));
    });
  });

  group('playable files', () {
    final clip = OpusClip(
      preSkip: 312,
      packets: [
        for (var i = 0; i < 300; i++)
          // SILK wideband 20 ms (config 9), one frame.
          Uint8List.fromList([0x48, for (var k = 0; k < 20 + i % 7; k++) k]),
      ],
    );

    test('Ogg pages carry the packets and a correct checksum', () {
      final ogg = OpusFiles.ogg(clip);
      final packets = <List<int>>[];
      var cur = <int>[];
      var i = 0;
      var pages = 0;
      var lastGranule = 0;
      while (i < ogg.length) {
        expect(String.fromCharCodes(ogg.sublist(i, i + 4)), 'OggS');
        final segs = ogg[i + 26];
        final size =
            27 +
            segs +
            ogg.sublist(i + 27, i + 27 + segs).fold<int>(0, (a, b) => a + b);
        final page = Uint8List.fromList(ogg.sublist(i, i + size));
        final stored = ByteData.sublistView(page).getUint32(22, Endian.little);
        page.setRange(22, 26, [0, 0, 0, 0]);
        expect(_bitwiseCrc(page), stored, reason: 'page $pages');
        lastGranule = ByteData.sublistView(page).getInt64(6, Endian.little);
        var at = 27 + segs;
        for (final s in ogg.sublist(i + 27, i + 27 + segs)) {
          cur.addAll(ogg.sublist(i + at, i + at + s));
          at += s;
          if (s < 255) {
            packets.add(cur);
            cur = [];
          }
        }
        i += size;
        pages++;
      }
      expect(String.fromCharCodes(packets[0].take(8)), 'OpusHead');
      expect(String.fromCharCodes(packets[1].take(8)), 'OpusTags');
      expect(packets.length - 2, clip.packets.length);
      expect(packets.last, clip.packets.last);
      expect(lastGranule, 300 * 960);
      expect(pages, greaterThan(3)); // 300 packets need two audio pages
    });

    test('CAF has desc, pakt and data chunks', () {
      final caf = OpusFiles.caf(clip);
      final data = ByteData.sublistView(caf);
      expect(String.fromCharCodes(caf.sublist(0, 4)), 'caff');
      final chunks = <String, int>{};
      var i = 8;
      while (i < caf.length) {
        final type = String.fromCharCodes(caf.sublist(i, i + 4));
        final size = data.getInt64(i + 4);
        chunks[type] = i + 12;
        i += 12 + size;
      }
      expect(i, caf.length);
      expect(chunks.keys, ['desc', 'chan', 'pakt', 'data']);
      final desc = chunks['desc']!;
      expect(data.getFloat64(desc), 48000);
      expect(String.fromCharCodes(caf.sublist(desc + 8, desc + 12)), 'opus');
      expect(data.getUint32(desc + 20), 960);
      final pakt = chunks['pakt']!;
      expect(data.getInt64(pakt), 300);
      expect(data.getInt64(pakt + 8), 300 * 960 - 312);
      expect(data.getInt32(pakt + 16), 312);
    });
  });

  group('long press on a word', () {
    Future<(ProviderContainer, _FakePlayer)> pumpApp(
      WidgetTester tester, {
      int page = 3,
    }) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      // A file still loading when the last test ended would never arrive.
      rootBundle.clear();
      SharedPreferences.setMockInitialValues({'reader.lastPage': page});
      final sp = await SharedPreferences.getInstance();
      final player = _FakePlayer();
      final c = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sp),
          screenAwakeProvider.overrideWithValue(_FakeAwake()),
          wordAudioPlayerProvider.overrideWithValue(player),
        ],
      );
      addTearDown(c.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(container: c, child: const QuranApp()),
      );
      await tester.pumpAndSettle();
      return (c, player);
    }

    Future<void> settle(WidgetTester tester) async {
      // Assets load off the test clock: wait for the turning wheel to go
      // (a busy computer can take seconds).
      for (
        var i = 0;
        i < 5 ||
            i < 200 &&
                find.byType(CircularProgressIndicator).evaluate().isNotEmpty;
        i++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pumpAndSettle();
    }

    testWidgets('a word with no meaning of its own shows the verse\'s', (
      tester,
    ) async {
      final (c, _) = await pumpApp(tester);
      c.read(readerViewModelProvider.notifier).goToVerse(const VerseRef(7, 68));
      await tester.pumpAndSettle();
      final word = _quran.glyphWords(const VerseRef(7, 68))[3];
      await tester.longPressAt(
        drawnWords(tester).firstWhere((w) => w.text == word).center,
      );
      await tester.pumpAndSettle();
      expect(
        c.read(readerViewModelProvider).selectedWord,
        const WordRef(VerseRef(7, 68), 3),
      );
      await tester.tap(find.text('المعنى'));
      await settle(tester);
      expect(find.text('معنى الكلمة'), findsNothing);
      expect(find.text('إخفاء معنى الآية'), findsNothing);
      final shown = tester.widget<SelectableText>(
        find.byKey(const Key('verse-meaning')),
      );
      expect(
        shown.data,
        await tester.runAsync(
          () => _words().verseMeaning(const VerseRef(7, 68)),
        ),
      );
    });

    testWidgets('shows the word with "the meaning" and "how it is said"', (
      tester,
    ) async {
      final (c, player) = await pumpApp(tester);
      final words = drawnWords(tester);
      expect(words.length, greaterThan(50));
      final target = words[5];

      await tester.longPressAt(target.center);
      await tester.pumpAndSettle();

      final selected = c.read(readerViewModelProvider).selectedWord!;
      expect(_quran.glyphWords(selected.verse)[selected.index], target.text);
      expect(
        tester.widget<Text>(find.byKey(const Key('word-sheet-word'))).data,
        target.text,
      );
      expect(find.text('المعنى'), findsOneWidget);
      expect(find.text('النطق'), findsOneWidget);

      await tester.tap(find.text('المعنى'));
      await settle(tester);
      // Read off the test clock, like the app's own loads in settle().
      final meaning = await tester.runAsync(() => _words().meaning(selected));
      expect(
        tester
            .widget<SelectableText>(find.byKey(const Key('word-meaning')))
            .data,
        meaning,
      );

      await tester.tap(find.text('معنى الآية كلها'));
      await settle(tester);
      expect(find.byKey(const Key('verse-meaning')), findsOneWidget);

      await tester.tap(find.text('النطق'));
      await settle(tester);
      expect(player.played, hasLength(1));
      expect(find.textContaining('تاني عشان تسمعها'), findsOneWidget);

      // Closing the sheet clears the highlighted word.
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(c.read(readerViewModelProvider).selectedWord, isNull);
    });

    testWidgets('a press on the ayah number opens the verse actions', (
      tester,
    ) async {
      final (c, _) = await pumpApp(tester);
      final numbers = drawnAyahNumbers(tester);
      expect(numbers, isNotEmpty);
      await tester.longPressAt(numbers.first.center);
      await tester.pumpAndSettle();
      expect(find.text('نسخ الآية'), findsOneWidget);
      expect(c.read(readerViewModelProvider).selectedWord, isNull);
      expect(c.read(readerViewModelProvider).selectedVerse, isNotNull);
    });

    // In three verses the library draws the ayah number like a word.
    for (final (verse, page) in const [
      (VerseRef(12, 11), 236),
      (VerseRef(41, 47), 482),
      (VerseRef(41, 51), 482),
    ]) {
      testWidgets('last word of ${verse.surah}:${verse.verse}', (tester) async {
        final (c, _) = await pumpApp(tester, page: page);
        final verseWords = _quran.glyphWords(verse);
        final target = drawnWords(tester)
            .lastWhere((w) => w.text == verseWords.last);
        await tester.longPressAt(target.center);
        await tester.pumpAndSettle();
        expect(
          c.read(readerViewModelProvider).selectedWord,
          WordRef(verse, verseWords.length - 1),
        );
      });
    }

    testWidgets('large text mode: a long press on a word opens the sheet', (
      tester,
    ) async {
      final (c, _) = await pumpApp(tester);
      await tester.tap(find.byTooltip('الإعدادات'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('خط كبير'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('تم'));
      await tester.tap(find.text('تم'));
      await tester.pumpAndSettle();

      final words = drawnWords(tester);
      expect(words.length, greaterThan(5));
      await tester.longPressAt(words[3].center);
      await tester.pumpAndSettle();
      final selected = c.read(readerViewModelProvider).selectedWord!;
      expect(_quran.glyphWords(selected.verse)[selected.index], words[3].text);
      expect(find.text('المعنى'), findsOneWidget);
    });
  });
}

/// Ogg CRC-32, bit by bit (independent of the table version in the app).
int _bitwiseCrc(List<int> data) {
  var crc = 0;
  for (final b in data) {
    crc ^= b << 24;
    for (var k = 0; k < 8; k++) {
      crc = (crc & 0x80000000) != 0 ? ((crc << 1) ^ 0x04C11DB7) : crc << 1;
      crc &= 0xFFFFFFFF;
    }
  }
  return crc;
}
