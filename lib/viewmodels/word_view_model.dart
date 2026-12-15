import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show immutable;

import '../data/models/verse_ref.dart';
import '../providers/core_providers.dart';

/// What the word sheet shows under the two buttons.
enum WordPanel { none, meaning, pronunciation }

/// How the pronunciation is going.
enum Speech { idle, loading, playing, missing, failed }

@immutable
class WordSheetState {
  const WordSheetState({
    this.panel = WordPanel.none,
    this.speech = Speech.idle,
    this.showVerseMeaning = false,
  });

  final WordPanel panel;
  final Speech speech;
  final bool showVerseMeaning;

  WordSheetState copyWith({
    WordPanel? panel,
    Speech? speech,
    bool? showVerseMeaning,
  }) => WordSheetState(
    panel: panel ?? this.panel,
    speech: speech ?? this.speech,
    showVerseMeaning: showVerseMeaning ?? this.showVerseMeaning,
  );
}

/// The long-pressed word: its two choices, "the meaning" and "how to say it".
class WordViewModel extends Notifier<WordSheetState> {
  WordViewModel(this.word);
  final WordRef word;

  @override
  WordSheetState build() {
    ref.read(wordInfoRepositoryProvider).warmUp();
    final player = ref.read(wordAudioPlayerProvider);
    ref.onDispose(player.stop);
    return const WordSheetState();
  }

  void showMeaning() => state = state.copyWith(panel: WordPanel.meaning);

  void toggleVerseMeaning() =>
      state = state.copyWith(showVerseMeaning: !state.showVerseMeaning);

  /// Plays the word (again, if pressed again).
  Future<void> pronounce() async {
    state = state.copyWith(
      panel: WordPanel.pronunciation,
      speech: Speech.loading,
    );
    try {
      final clip = await ref.read(wordInfoRepositoryProvider).recording(word);
      if (!ref.mounted) return;
      if (clip == null) {
        state = state.copyWith(speech: Speech.missing);
        return;
      }
      state = state.copyWith(speech: Speech.playing);
      await ref.read(wordAudioPlayerProvider).play(clip);
      if (ref.mounted) state = state.copyWith(speech: Speech.idle);
    } on Object {
      if (ref.mounted) state = state.copyWith(speech: Speech.failed);
    }
  }
}

final wordViewModelProvider = NotifierProvider.autoDispose
    .family<WordViewModel, WordSheetState, WordRef>(WordViewModel.new);

/// The meaning of one word (Tafsir Center).
final wordMeaningProvider = FutureProvider.autoDispose.family<String?, WordRef>(
  (ref, word) => ref.read(wordInfoRepositoryProvider).meaning(word),
);

/// The meaning of a whole verse (al-Mukhtasar).
final verseMeaningProvider = FutureProvider.autoDispose
    .family<String?, VerseRef>(
      (ref, verse) => ref.read(wordInfoRepositoryProvider).verseMeaning(verse),
    );
