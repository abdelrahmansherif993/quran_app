import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/arabic_utils.dart';
import '../../data/repositories/quran_repository.dart';
import '../../providers/core_providers.dart';
import '../../viewmodels/bookmarks_view_model.dart';
import '../../viewmodels/index_view_model.dart';
import '../../viewmodels/reader_view_model.dart';

/// Table of contents: surahs, juz and saved pages.
class IndexScreen extends ConsumerWidget {
  const IndexScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quran = ref.watch(quranRepositoryProvider);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const FittedBox(fit: BoxFit.scaleDown, child: Text('الفهرس')),
          bottom: const TabBar(
            labelStyle: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            unselectedLabelStyle: TextStyle(fontSize: 18),
            tabs: [
              Tab(text: 'السور'),
              Tab(text: 'الأجزاء'),
              Tab(text: 'العلامات'),
            ],
          ),
        ),
        body: TabBarView(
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
class _IndexTile extends StatelessWidget {
  const _IndexTile({
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  final int badge;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ListTile(
      minVerticalPadding: 12,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      onTap: onTap,
      leading: CircleAvatar(
        radius: 24,
        backgroundColor: palette.markerFill,
        child: Text(
          ArabicUtils.toArabicDigits(badge),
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
        subtitle,
        style: TextStyle(fontSize: 16, color: palette.muted),
      ),
      trailing: trailing,
    );
  }
}

/// Shown in place of an empty list.
class _Message extends StatelessWidget {
  const _Message(this.text);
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

class _SurahsTab extends ConsumerWidget {
  const _SurahsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final surahs = ref.watch(filteredSurahsProvider);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            style: const TextStyle(fontSize: 20),
            decoration: const InputDecoration(
              hintText: 'اسم السورة أو رقمها',
              hintMaxLines: 2,
              prefixIcon: Icon(Icons.search_rounded, size: 28),
              border: OutlineInputBorder(),
            ),
            onChanged: ref.read(surahFilterProvider.notifier).update,
          ),
        ),
        Expanded(
          child: surahs.isEmpty
              ? const _Message('لا توجد سورة بهذا الاسم أو الرقم.')
              : ListView.separated(
                  itemCount: surahs.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final s = surahs[i];
                    return _IndexTile(
                      badge: s.number,
                      title: s.fullName,
                      subtitle:
                          '${s.revelationLabel} • '
                          '${ArabicUtils.verses(s.verseCount)}',
                      trailing: Text(
                        'ص ${ArabicUtils.toArabicDigits(s.startPage)}',
                        style: const TextStyle(fontSize: 16),
                      ),
                      onTap: () {
                        ref
                            .read(readerViewModelProvider.notifier)
                            .goToSurah(s.number);
                        Navigator.of(context).pop();
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _JuzTab extends ConsumerWidget {
  const _JuzTab({required this.quran});
  final QuranRepository quran;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListView.separated(
    itemCount: AppConstants.totalJuz,
    separatorBuilder: (_, _) => const Divider(height: 1),
    itemBuilder: (_, i) {
      final page = quran.juzStartPages[i];
      return _IndexTile(
        badge: i + 1,
        title: 'الجزء ${ArabicUtils.toArabicDigits(i + 1)}',
        subtitle:
            'يبدأ من ${quran.firstSurahName(page)} • '
            'صفحة ${ArabicUtils.toArabicDigits(page)}',
        onTap: () => _openPage(context, ref, page),
      );
    },
  );
}

class _BookmarksTab extends ConsumerWidget {
  const _BookmarksTab({required this.quran});
  final QuranRepository quran;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pages = ref.watch(bookmarksViewModelProvider);
    if (pages.isEmpty) {
      return const _Message(
        'لا توجد علامات بعد.\nاضغط على زر العلامة أعلى الصفحة لحفظها.',
      );
    }
    return ListView.separated(
      itemCount: pages.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final page = pages[i];
        return _IndexTile(
          badge: page,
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
