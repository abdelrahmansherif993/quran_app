import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/arabic_utils.dart';
import '../../data/models/wird_plan.dart';
import '../../providers/core_providers.dart';
import '../../viewmodels/reader_view_model.dart';
import '../../viewmodels/wird_view_model.dart';

String _n(int n) => ArabicUtils.toArabicDigits(n);

/// "وِردي اليومي": read the whole Quran in a chosen number of days.
class WirdScreen extends ConsumerWidget {
  const WirdScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = ref.watch(wirdViewModelProvider);
    return Scaffold(
      appBar: AppBar(
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'وِردي اليومي',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            if (plan == null)
              const _ChoosePlan()
            else if (plan.isFinished)
              _Finished(plan: plan)
            else
              _Today(plan: plan),
          ],
        ),
      ),
    );
  }
}

class _ChoosePlan extends ConsumerWidget {
  const _ChoosePlan();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final khatmas = ref.watch(wirdRepositoryProvider).khatmas;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'اختار تختم القرآن في كام يوم، وكل يوم هنقولك تقرأ من صفحة كام لصفحة كام.',
          style: TextStyle(fontSize: 20, height: 1.5, color: palette.text),
        ),
        if (khatmas > 0) ...[const SizedBox(height: 8), _KhatmaCount(khatmas)],
        const SizedBox(height: 16),
        for (final days in WirdPlan.choices)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _BigChoice(
              title: days == 30
                  ? '${_n(days)} يوم  (جزء كل يوم)'
                  : ArabicUtils.days(days),
              subtitle:
                  'حوالي ${ArabicUtils.pages(WirdPlan.pagesPerDay(days))} في اليوم',
              onTap: () => ref.read(wirdViewModelProvider.notifier).start(days),
            ),
          ),
      ],
    );
  }
}

class _Today extends ConsumerWidget {
  const _Today({required this.plan});
  final WirdPlan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final repo = ref.watch(quranRepositoryProvider);
    final today = ref.watch(wirdTodayProvider)!;
    final vm = ref.read(wirdViewModelProvider.notifier);
    final from = repo.surahsOnPage(today.fromPage).first.name;
    final to = repo.surahsOnPage(today.toPage).last.name;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Card(
          children: [
            Text(
              'ورد اليوم ${_n(plan.today)} من ${_n(plan.days)}',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, color: palette.muted),
            ),
            const SizedBox(height: 10),
            Text(
              'من صفحة ${_n(today.fromPage)}\nإلى صفحة ${_n(today.toPage)}',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 32,
                height: 1.4,
                fontWeight: FontWeight.w800,
                color: palette.text,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              from == to ? 'سورة $from' : 'من سورة $from إلى سورة $to',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, color: palette.text),
            ),
            Text(
              '(${ArabicUtils.pages(today.pageCount)})',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, color: palette.muted),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _BigButton(
          icon: Icons.menu_book_rounded,
          label: 'ابدأ القراءة',
          filled: true,
          onTap: () {
            ref.read(readerViewModelProvider.notifier).goToPage(today.fromPage);
            Navigator.of(context).pop();
          },
        ),
        const SizedBox(height: 12),
        _BigButton(
          icon: Icons.check_circle_rounded,
          label: 'قرأت ورد اليوم',
          onTap: () {
            vm.markTodayDone();
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                const SnackBar(
                  content: Text(
                    'تقبّل الله منك',
                    style: TextStyle(fontSize: 18),
                  ),
                ),
              );
          },
        ),
        const SizedBox(height: 24),
        _Progress(plan: plan),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            if (plan.done > 0)
              TextButton(
                onPressed: vm.undo,
                child: const Text(
                  'تراجع عن آخر يوم',
                  style: TextStyle(fontSize: 18),
                ),
              ),
            TextButton(
              onPressed: () => _confirmChange(context, vm),
              child: const Text('تغيير المدة', style: TextStyle(fontSize: 18)),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _confirmChange(BuildContext context, WirdViewModel vm) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تغيير المدة؟'),
        content: const Text(
          'هتبدأ خطة جديدة من أول المصحف.',
          style: TextStyle(fontSize: 18),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('رجوع', style: TextStyle(fontSize: 18)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('تغيير', style: TextStyle(fontSize: 18)),
          ),
        ],
      ),
    );
    if (ok ?? false) vm.clear();
  }
}

class _Finished extends ConsumerWidget {
  const _Finished({required this.plan});
  final WirdPlan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final vm = ref.read(wirdViewModelProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Card(
          children: [
            Icon(Icons.auto_awesome_rounded, size: 56, color: palette.accent),
            const SizedBox(height: 8),
            Text(
              'ما شاء الله، ختمت القرآن',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: palette.text,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'تقبّل الله منك',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, color: palette.muted),
            ),
            const SizedBox(height: 8),
            _KhatmaCount(plan.khatmas),
          ],
        ),
        const SizedBox(height: 16),
        _BigButton(
          icon: Icons.replay_rounded,
          label: 'ابدأ ختمة جديدة',
          filled: true,
          onTap: vm.restart,
        ),
        const SizedBox(height: 12),
        _BigButton(
          icon: Icons.tune_rounded,
          label: 'اختار مدة تانية',
          onTap: vm.clear,
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: vm.undo,
          child: const Text('تراجع عن آخر يوم', style: TextStyle(fontSize: 18)),
        ),
      ],
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.plan});
  final WirdPlan plan;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'خلّصت ${_n(plan.done)} من ${ArabicUtils.days(plan.days)}',
          style: TextStyle(fontSize: 20, color: palette.text),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: plan.progress,
            minHeight: 16,
            color: palette.accent,
            backgroundColor: palette.chromeBorder.withValues(alpha: 0.5),
          ),
        ),
        if (plan.khatmas > 0) ...[
          const SizedBox(height: 10),
          _KhatmaCount(plan.khatmas),
        ],
      ],
    );
  }
}

class _KhatmaCount extends StatelessWidget {
  const _KhatmaCount(this.khatmas);
  final int khatmas;

  @override
  Widget build(BuildContext context) => Text(
    'عدد الختمات: ${_n(khatmas)}',
    textAlign: TextAlign.center,
    style: TextStyle(fontSize: 18, color: context.palette.muted),
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: palette.chrome,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: palette.isHighContrast ? palette.text : palette.chromeBorder,
          width: palette.isHighContrast ? 2 : 1,
        ),
      ),
      child: Column(children: children),
    );
  }
}

class _BigChoice extends StatelessWidget {
  const _BigChoice({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: palette.chrome,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: palette.isHighContrast ? palette.text : palette.chromeBorder,
          width: palette.isHighContrast ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: palette.text,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 18, color: palette.muted),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_left_rounded, size: 32, color: palette.text),
            ],
          ),
        ),
      ),
    );
  }
}

class _BigButton extends StatelessWidget {
  const _BigButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final style = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size.fromHeight(64)),
      textStyle: const WidgetStatePropertyAll(
        TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
      ),
      iconSize: const WidgetStatePropertyAll(28),
    );
    return filled
        ? FilledButton.icon(
            style: style,
            onPressed: onTap,
            icon: Icon(icon),
            label: Text(label),
          )
        : FilledButton.tonalIcon(
            style: style,
            onPressed: onTap,
            icon: Icon(icon),
            label: Text(label),
          );
  }
}
