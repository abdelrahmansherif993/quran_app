import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/wird_plan.dart';
import '../providers/core_providers.dart';

/// The daily wird (reading plan): start, mark a day as read, undo, reset.
class WirdViewModel extends Notifier<WirdPlan?> {
  @override
  WirdPlan? build() => ref.read(wirdRepositoryProvider).load();

  void start(int days) => _save(
    WirdPlan(days: days, khatmas: ref.read(wirdRepositoryProvider).khatmas),
  );

  /// Marks today's portion as read. Finishing the last day counts a khatma.
  void markTodayDone() {
    final plan = state;
    if (plan == null || plan.isFinished) return;
    final done = plan.done + 1;
    _save(
      plan.copyWith(
        done: done,
        khatmas: done >= plan.days ? plan.khatmas + 1 : plan.khatmas,
      ),
    );
  }

  /// Takes back the last "done" (for a mistaken tap).
  void undo() {
    final plan = state;
    if (plan == null || plan.done == 0) return;
    _save(
      plan.copyWith(
        done: plan.done - 1,
        khatmas: plan.isFinished ? plan.khatmas - 1 : plan.khatmas,
      ),
    );
  }

  /// Starts the same plan again after a khatma.
  void restart() {
    final plan = state;
    if (plan != null) _save(plan.copyWith(done: 0));
  }

  void clear() {
    state = null;
    ref.read(wirdRepositoryProvider).clear();
  }

  void _save(WirdPlan plan) {
    state = plan;
    ref.read(wirdRepositoryProvider).save(plan);
  }
}

final wirdViewModelProvider = NotifierProvider<WirdViewModel, WirdPlan?>(
  WirdViewModel.new,
);

/// Today's pages, or null when there is no plan or it is finished.
final wirdTodayProvider = Provider<WirdPortion?>((ref) {
  final plan = ref.watch(wirdViewModelProvider);
  if (plan == null || plan.isFinished) return null;
  final juzStarts = ref.watch(quranRepositoryProvider).juzStartPages;
  return plan.portion(plan.today, juzStarts);
});
