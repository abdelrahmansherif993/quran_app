import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import '../../core/constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/arabic_utils.dart';
import '../../data/models/surah_info.dart';
import '../../data/repositories/quran_repository.dart';
import '../../providers/core_providers.dart';
import '../../viewmodels/bookmarks_view_model.dart';
import '../../viewmodels/index_view_model.dart';
import '../../viewmodels/reader_view_model.dart';
import 'search_results_view.dart';

/// Table of contents: surahs, juz and saved pages, with one search box above
/// them for a word, a surah or a page number.
class IndexScreen extends ConsumerStatefulWidget {
  const IndexScreen({super.key, this.startTyping = false});

  /// Opens the keyboard at once (the reader's search button).
  final bool startTyping;

  @override
  ConsumerState<IndexScreen> createState() => _IndexScreenState();
}

class _IndexScreenState extends ConsumerState<IndexScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clear() {
    _search.clear();
    ref.read(surahFilterProvider.notifier).update('');
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final quran = ref.watch(quranRepositoryProvider);
    final searching = ref.watch(
      surahFilterProvider.select((q) => q.trim().isNotEmpty),
    );
    final scaler = MediaQuery.textScalerOf(context);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: scaler.scale(20) + 52,
          titleSpacing: 0,
          title: Padding(
            padding: const EdgeInsetsDirectional.only(end: 16),
            child: TextField(
              controller: _search,
              autofocus: widget.startTyping,
              textInputAction: TextInputAction.search,
              style: TextStyle(fontSize: 20, color: palette.text),
              decoration: InputDecoration(
                hint: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    'كلمة أو سورة أو رقم صفحة',
                    style: TextStyle(fontSize: 19, color: palette.muted),
                  ),
                ),
                prefixIcon: const Icon(Icons.search_rounded, size: 28),
                suffixIcon: searching
                    ? IconButton(
                        tooltip: 'مسح البحث',
                        icon: const Icon(Icons.close_rounded, size: 28),
                        onPressed: _clear,
                      )
                    : null,
                filled: true,
                fillColor: palette.chrome,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onChanged: ref.read(surahFilterProvider.notifier).update,
            ),
          ),
          bottom: searching
              ? null
              : TabBar(
                  labelPadding: const EdgeInsets.symmetric(horizontal: 8),
                  labelStyle: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                  unselectedLabelStyle: const TextStyle(fontSize: 18),
                  tabs: [
                    // Shrink to fit a small phone with very large text.
                    for (final name in const ['السور', 'الأجزاء', 'العلامات'])
                      Tab(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(name),
                        ),
                      ),
                  ],
                ),
        ),
        body: searching
            ? const SearchResultsView()
            : TabBarView(
                children: [
                  const _SurahsTab(),
                  _JuzTab(quran: quran),
                  _BookmarksTab(quran: quran),
                ],
              ),
      ),
    );
  }
}

void _openPage(BuildContext context, WidgetRef ref, int page) {
  ref.read(readerViewModelProvider.notifier).goToPage(page);
  Navigator.of(context).pop();
}

/// A big, easy-to-tap row with a number badge.
class IndexTile extends StatelessWidget {
  const IndexTile({
    super.key,
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
    this.isCurrent = false,
  });

  final String badge;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;

  /// Where the reader is now: marked, and said in words.
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ListTile(
      minVerticalPadding: 12,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      onTap: onTap,
      tileColor: isCurrent ? palette.highlight : null,
      leading: CircleAvatar(
        radius: 24,
        backgroundColor: palette.markerFill,
        child: Text(
          badge,
          style: TextStyle(
            color: palette.markerInner,
            fontWeight: FontWeight.w700,
            fontSize: 17,
          ),
        ),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: palette.text,
        ),
      ),
      subtitle: Text(
        isCurrent ? '$subtitle • أنت\u00A0هنا' : subtitle,
        style: TextStyle(fontSize: 16, color: palette.muted),
      ),
      trailing: trailing,
    );
  }
}

/// Shown in place of an empty list.
class IndexMessage extends StatelessWidget {
  const IndexMessage(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 19, height: 1.6),
      ),
    ),
  );
}

/// A list that opens at the place being read.
class _ListAtPlace extends StatelessWidget {
  const _ListAtPlace({
    required this.itemCount,
    required this.current,
    required this.itemBuilder,
  });

  final int itemCount;
  final int current;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) => ScrollablePositionedList.separated(
    itemCount: itemCount,
    // One row above it stays in sight.
    initialScrollIndex: math.max(0, current - 1),
    separatorBuilder: (_, _) => const Divider(height: 1),
    itemBuilder: itemBuilder,
  );
}

class _SurahsTab extends ConsumerWidget {
  const _SurahsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final surahs = ref.watch(quranRepositoryProvider).surahs;
    final current = ref.read(readerViewModelProvider).verse.surah - 1;
    return _ListAtPlace(
      itemCount: surahs.length,
      current: current,
      itemBuilder: (_, i) => SurahTile(surahs[i], isCurrent: i == current),
    );
  }
}

/// A surah with its number, verses and page; opens it.
class SurahTile extends ConsumerWidget {
  const SurahTile(this.surah, {super.key, this.isCurrent = false});
  final SurahInfo surah;
  final bool isCurrent;

  @override
  Widget build(BuildContext context, WidgetRef ref) => IndexTile(
    badge: ArabicUtils.toArabicDigits(surah.number),
    title: surah.fullName,
    subtitle:
        '${surah.revelationLabel} • ${ArabicUtils.verses(surah.verseCount)}',
    isCurrent: isCurrent,
    trailing: Text(
      'صفحة ${ArabicUtils.toArabicDigits(surah.startPage)}',
      style: const TextStyle(fontSize: 16),
    ),
    onTap: () {
      ref.read(readerViewModelProvider.notifier).goToSurah(surah.number);
      Navigator.of(context).pop();
    },
  );
}

/// A juz and where it starts; opens it.
class JuzTile extends ConsumerWidget {
  const JuzTile(this.juz, {super.key, this.isCurrent = false});
  final int juz;
  final bool isCurrent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quran = ref.watch(quranRepositoryProvider);
    final page = quran.juzStartPages[juz - 1];
    return IndexTile(
      badge: ArabicUtils.toArabicDigits(juz),
      title: 'الجزء ${ArabicUtils.toArabicDigits(juz)}',
      subtitle: 'يبدأ من ${quran.firstSurahName(page)}',
      isCurrent: isCurrent,
      trailing: Text(
        'صفحة ${ArabicUtils.toArabicDigits(page)}',
        style: const TextStyle(fontSize: 16),
      ),
      onTap: () => _openPage(context, ref, page),
    );
  }
}

/// A page and what is on it; opens it.
class PageTile extends ConsumerWidget {
  const PageTile(this.page, {super.key});
  final int page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quran = ref.watch(quranRepositoryProvider);
    return IndexTile(
      badge: ArabicUtils.toArabicDigits(page),
      title: 'صفحة ${ArabicUtils.toArabicDigits(page)}',
      subtitle:
          '${quran.pageTitle(page)} • '
          'الجزء ${ArabicUtils.toArabicDigits(quran.juzOfPage(page))}',
      onTap: () => _openPage(context, ref, page),
    );
  }
}

class _JuzTab extends ConsumerWidget {
  const _JuzTab({required this.quran});
  final QuranRepository quran;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current =
        quran.juzOfPage(ref.read(readerViewModelProvider).currentPage) - 1;
    return _ListAtPlace(
      itemCount: AppConstants.totalJuz,
      current: current,
      itemBuilder: (_, i) => JuzTile(i + 1, isCurrent: i == current),
    );
  }
}

class _BookmarksTab extends ConsumerWidget {
  const _BookmarksTab({required this.quran});
  final QuranRepository quran;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pages = ref.watch(bookmarksViewModelProvider);
    if (pages.isEmpty) {
      return const IndexMessage(
        'لا توجد علامات بعد.\nاضغط على زر العلامة أعلى الصفحة لحفظها.',
      );
    }
    return ListView.separated(
      itemCount: pages.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final page = pages[i];
        return IndexTile(
          badge: ArabicUtils.toArabicDigits(page),
          title: quran.pageTitle(page),
          subtitle:
              'صفحة ${ArabicUtils.toArabicDigits(page)} • '
              'الجزء ${ArabicUtils.toArabicDigits(quran.juzOfPage(page))}',
          trailing: IconButton(
            iconSize: 30,
            tooltip: 'حذف',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () =>
                ref.read(bookmarksViewModelProvider.notifier).remove(page),
          ),
          onTap: () => _openPage(context, ref, page),
        );
      },
    );
  }
}
