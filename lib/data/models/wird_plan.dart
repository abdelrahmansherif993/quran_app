import 'package:material_ui/material_ui.dart' show immutable;

import '../../core/constants.dart';

/// A plan to read the whole Quran in [days] days, one portion a day.
@immutable
class WirdPlan {
  const WirdPlan({required this.days, this.done = 0, this.khatmas = 0});

  /// Plan lengths offered to the user.
  static const choices = [7, 10, 15, 30, 60];

  final int days;

  /// Days of the plan already read.
  final int done;

  /// Complete readings finished so far (all plans).
  final int khatmas;

  bool get isFinished => done >= days;

  /// The day to read next (1-based).
  int get today => isFinished ? days : done + 1;

  double get progress => done / days;

  WirdPlan copyWith({int? done, int? khatmas}) => WirdPlan(
    days: days,
    done: done ?? this.done,
    khatmas: khatmas ?? this.khatmas,
  );

  /// Pages to read on [day] (1-based). When the plan splits evenly into
  /// juz (30, 15, 10 … days) each day starts at the top of a juz;
  /// otherwise the 604 pages are shared out evenly.
  WirdPortion portion(int day, List<int> juzStartPages) {
    const pages = AppConstants.totalPages;
    if (AppConstants.totalJuz % days == 0) {
      final perDay = AppConstants.totalJuz ~/ days;
      final firstJuz = (day - 1) * perDay; // 0-based
      final from = juzStartPages[firstJuz];
      final to = day == days ? pages : juzStartPages[firstJuz + perDay] - 1;
      return WirdPortion(day: day, fromPage: from, toPage: to);
    }
    final from = 1 + ((day - 1) * pages) ~/ days;
    final to = (day * pages) ~/ days;
    return WirdPortion(day: day, fromPage: from, toPage: to);
  }

  /// About how many pages a day this plan asks for.
  static int pagesPerDay(int days) => (AppConstants.totalPages / days).round();
}

@immutable
class WirdPortion {
  const WirdPortion({
    required this.day,
    required this.fromPage,
    required this.toPage,
  });

  final int day;
  final int fromPage;
  final int toPage;

  int get pageCount => toPage - fromPage + 1;
  bool contains(int page) => page >= fromPage && page <= toPage;
}
