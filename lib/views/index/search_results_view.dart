import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qcf_quran_lite/qcf_quran_lite.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/arabic_utils.dart';
import '../../data/repositories/verse_search_repository.dart';
import '../../providers/core_providers.dart';
import '../../viewmodels/index_view_model.dart';
import '../../viewmodels/reader_view_model.dart';
import 'index_screen.dart';

/// What the index's search box found: places first (page, surah, juz), then
/// the verses that have the word.
class SearchResultsView extends ConsumerWidget {
  const SearchResultsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final found = ref.watch(searchResultsProvider);
    if (found.isEmpty) {
      return const IndexMessage(
        'لا توجد نتيجة.\nجرّب كلمة واحدة، أو اسم سورة، أو رقم صفحة من ١ إلى ٦٠٤.',
      );
    }
    final whole = found.verses.where((v) => v.isWholeWord).length;
    final part = found.verses.length - whole;
    // Made as they are scrolled to: some words are in 2,000 verses.
    final rows = <Widget Function()>[
      if (found.verse case final v?)
        () => _VerseTile(VerseMatch(v, const [], isWholeWord: true)),
      if (found.page case final p?) () => PageTile(p),
      for (final s in found.surahs) () => SurahTile(s),
      if (found.juz case final j?) () => JuzTile(j),
      if (whole > 0) () => _Heading('الكلمة في ${ArabicUtils.verses(whole)}'),
      for (final v in found.verses.take(whole)) () => _VerseTile(v),
      if (part > 0)
        () => _Heading('جزء من كلمة في ${ArabicUtils.verses(part)}'),
      for (final v in found.verses.skip(whole)) () => _VerseTile(v),
    ];
    return ListView.separated(
      // A new search starts at the top.
      key: ValueKey(ref.watch(surahFilterProvider)),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: rows.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (_, i) => rows[i](),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    color: context.palette.chrome,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: context.palette.text,
      ),
    ),
  );
}

/// The words around the match in the mushaf's own font, the match marked.
class _VerseTile extends ConsumerWidget {
  const _VerseTile(this.match);
  final VerseMatch match;

  static const _before = 5, _shown = 16;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final quran = ref.watch(quranRepositoryProvider);
    final verse = match.verse;
    final words = quran.glyphWords(verse);
    final first = match.words.isEmpty ? 0 : match.words.first;
    final from = words.length <= _shown || first <= _before
        ? 0
        : (first - _before).clamp(0, words.length - _shown);
    final to = (from + _shown).clamp(0, words.length);
    // The mushaf font has no "…", which tells that the verse goes on.
    final dots = DefaultTextStyle.of(context).style.copyWith(
      inherit: false,
      fontSize: 24,
      fontWeight: FontWeight.w700,
      color: palette.muted,
      textBaseline: TextBaseline.alphabetic,
    );

    return InkWell(
      onTap: () {
        ref
            .read(readerViewModelProvider.notifier)
            .goToVerse(
              verse,
              // One word is marked by itself, more than that the whole verse.
              word: match.words.length == 1 ? first : null,
            );
        Navigator.of(context).pop();
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  if (from > 0) TextSpan(text: '… ', style: dots),
                  for (var i = from; i < to; i++) ...[
                    TextSpan(
                      text: words[i],
                      style: match.words.contains(i)
                          ? TextStyle(
                              color: palette.accent,
                              backgroundColor: palette.highlight,
                            )
                          : null,
                    ),
                    if (i < to - 1) const TextSpan(text: ' '),
                  ],
                  if (to < words.length) TextSpan(text: ' …', style: dots),
                ],
              ),
              semanticsLabel: quran.verseText(verse),
              textDirection: TextDirection.rtl,
              style: QuranTextStyles.hafsStyle(
                fontSize: 25,
                color: palette.text,
                height: 1.8,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${quran.surah(verse.surah).fullName} • '
              'الآية ${ArabicUtils.toArabicDigits(verse.verse)} • '
              'صفحة ${ArabicUtils.toArabicDigits(quran.pageOf(verse))}',
              style: TextStyle(fontSize: 16, color: palette.muted),
            ),
          ],
        ),
      ),
    );
  }
}
