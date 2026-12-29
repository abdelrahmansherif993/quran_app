import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qcf_quran_lite/qcf_quran_lite.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/arabic_utils.dart';
import '../../../data/models/verse_ref.dart';
import '../../../providers/core_providers.dart';
import '../../../viewmodels/word_view_model.dart';

/// Shown after a long press on a word: the word, large, and two choices:
/// its meaning, or hearing how it is said.
class WordSheet extends ConsumerWidget {
  const WordSheet({
    super.key,
    required this.word,
    required this.onVerseActions,
  });

  final WordRef word;

  /// Opens the verse's own actions (copy, bookmark).
  final VoidCallback onVerseActions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final repo = ref.watch(quranRepositoryProvider);
    final state = ref.watch(wordViewModelProvider(word));
    final vm = ref.read(wordViewModelProvider(word).notifier);
    final glyph = repo.glyphWords(word.verse)[word.index];
    final reference =
        '${repo.surah(word.verse.surah).fullName} - '
        'الآية ${ArabicUtils.toArabicDigits(word.verse.verse)}';
    final speaking =
        state.speech == Speech.playing || state.speech == Speech.loading;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                glyph,
                key: const Key('word-sheet-word'),
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: QuranTextStyles.hafsStyle(
                  fontSize: 56,
                  color: palette.text,
                  height: 1.6,
                ),
              ),
              Text(
                reference,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17, color: palette.muted),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _Choice(
                      icon: Icons.menu_book_rounded,
                      label: 'المعنى',
                      selected: state.panel == WordPanel.meaning,
                      onPressed: vm.showMeaning,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Choice(
                      icon: speaking
                          ? Icons.graphic_eq_rounded
                          : Icons.volume_up_rounded,
                      label: 'النطق',
                      selected: state.panel == WordPanel.pronunciation,
                      onPressed: speaking ? null : vm.pronounce,
                    ),
                  ),
                ],
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                alignment: Alignment.topCenter,
                child: switch (state.panel) {
                  WordPanel.none => const SizedBox(height: 8),
                  WordPanel.meaning => _MeaningPanel(
                    word: word,
                    showVerse: state.showVerseMeaning,
                    onToggleVerse: vm.toggleVerseMeaning,
                  ),
                  WordPanel.pronunciation => _SpeechPanel(speech: state.speech),
                },
              ),
              const Divider(height: 24),
              TextButton.icon(
                onPressed: onVerseActions,
                icon: const Icon(Icons.more_horiz_rounded, size: 28),
                label: const Text(
                  'نسخ الآية أو حفظ علامة',
                  style: TextStyle(fontSize: 18),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One of the two big choices.
class _Choice extends StatelessWidget {
  const _Choice({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final style = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size.fromHeight(68)),
      textStyle: const WidgetStatePropertyAll(
        TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
      ),
      iconSize: const WidgetStatePropertyAll(30),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
    final child = Text(label);
    final iconWidget = Icon(icon);
    return selected
        ? FilledButton.icon(
            onPressed: onPressed ?? () {},
            style: style,
            icon: iconWidget,
            label: child,
          )
        : OutlinedButton.icon(
            onPressed: onPressed,
            style: style.copyWith(
              side: WidgetStatePropertyAll(
                BorderSide(
                  width: 2,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            icon: iconWidget,
            label: child,
          );
  }
}

class _MeaningPanel extends ConsumerWidget {
  const _MeaningPanel({
    required this.word,
    required this.showVerse,
    required this.onToggleVerse,
  });

  final WordRef word;
  final bool showVerse;
  final VoidCallback onToggleVerse;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final meaning = ref.watch(wordMeaningProvider(word));
    // A word without a meaning of its own (7:68): the verse's is shown.
    final verseOnly = meaning.hasValue && meaning.value == null;
    final showVerse = this.showVerse || verseOnly;
    final verse = showVerse
        ? ref.watch(verseMeaningProvider(word.verse))
        : null;
    const body = TextStyle(fontSize: 22, height: 1.7);

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!verseOnly) ...[
            _Heading('معنى الكلمة', color: palette.accent),
            meaning.when(
              data: (text) => SelectableText(
                text ?? '',
                key: const Key('word-meaning'),
                style: body,
              ),
              loading: () => const _Loading(),
              error: (_, _) => const Text('تعذّر عرض المعنى.', style: body),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: onToggleVerse,
                icon: Icon(
                  showVerse
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  size: 28,
                ),
                label: Text(
                  showVerse ? 'إخفاء معنى الآية' : 'معنى الآية كلها',
                  style: const TextStyle(fontSize: 19),
                ),
              ),
            ),
          ],
          if (verse != null) ...[
            _Heading('معنى الآية', color: palette.accent),
            verse.when(
              data: (text) => SelectableText(
                text ?? '',
                key: const Key('verse-meaning'),
                style: body.copyWith(fontSize: 20),
              ),
              loading: () => const _Loading(),
              error: (_, _) => const Text('تعذّر عرض المعنى.', style: body),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            showVerse
                ? 'المصدر: مركز تفسير للدراسات القرآنية '
                      '(معاني الكلمات، والمختصر في تفسير القرآن الكريم)'
                : 'المصدر: مركز تفسير للدراسات القرآنية',
            style: TextStyle(fontSize: 15, color: palette.muted),
          ),
        ],
      ),
    );
  }
}

class _SpeechPanel extends StatelessWidget {
  const _SpeechPanel({required this.speech});
  final Speech speech;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final (icon, text) = switch (speech) {
      Speech.loading ||
      Speech.playing => (Icons.graphic_eq_rounded, 'استمع للكلمة…'),
      Speech.idle => (
        Icons.replay_rounded,
        'اضغط «النطق» تاني عشان تسمعها مرة كمان.',
      ),
      Speech.missing => (
        Icons.info_outline_rounded,
        'لا يوجد تسجيل لهذه الكلمة.',
      ),
      Speech.failed => (Icons.error_outline_rounded, 'تعذّر تشغيل الصوت.'),
    };
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 30, color: palette.accent),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  text,
                  key: const Key('word-speech'),
                  style: const TextStyle(fontSize: 21, height: 1.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'الصوت: QuranHive (CC BY 4.0) • للإبلاغ عن خطأ في النطق: '
            'qh@quranhive.com',
            style: TextStyle(fontSize: 15, color: palette.muted),
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text, {required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text,
      style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: color),
    ),
  );
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(12),
    child: Center(child: CircularProgressIndicator()),
  );
}
