import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants.dart';
import '../../../data/models/verse_ref.dart';
import '../../../providers/core_providers.dart';
import '../../../viewmodels/reader_view_model.dart';

/// Lets the phone's screen reader (TalkBack, VoiceOver) say the verses of the
/// mushaf page. The mushaf font draws each word with private signs that have
/// no sound, so without this the page is silent.
///
/// Nothing is drawn, and touches go through to the page: [child] looks and
/// works as before.
class SpokenPage extends ConsumerWidget {
  const SpokenPage({
    super.key,
    required this.twoPages,
    required this.onVerse,
    required this.child,
  });

  /// Two pages side by side (a big tablet on its side).
  final bool twoPages;
  final ValueChanged<VerseRef> onVerse;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(
      readerViewModelProvider.select((s) => s.currentPage),
    );
    final quran = ref.watch(quranRepositoryProvider);
    final step = twoPages ? 2 : 1;
    final first = twoPages && page.isEven ? page - 1 : page;
    void open(int page) =>
        ref.read(readerViewModelProvider.notifier).goToPage(page);

    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(child: child),
        Semantics(
          container: true,
          explicitChildNodes: true,
          onScrollRight: first + step <= AppConstants.totalPages
              ? () => open(first + step)
              : null,
          onScrollLeft: first > 1 ? () => open(first - step) : null,
          child: Row(
            children: [
              for (var p = first; p < first + step; p++)
                Expanded(
                  child: Column(
                    children: [
                      for (final verse in quran.versesOnPage(p))
                        Expanded(
                          child: Semantics(
                            container: true,
                            label: quran.spokenVerse(verse),
                            onTapHint: 'نسخ الآية أو حفظ علامة',
                            onTap: () => onVerse(verse),
                            child: const SizedBox.expand(),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
