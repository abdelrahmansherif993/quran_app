import 'dart:math' as math;

import '../datasources/preferences_datasource.dart';
import '../models/wird_plan.dart';

class WirdRepository {
  const WirdRepository(this._prefs);
  final PreferencesDataSource _prefs;

  /// The current plan, or null if the user hasn't started one.
  WirdPlan? load() {
    final days = _prefs.wirdDays;
    if (!WirdPlan.choices.contains(days)) return null;
    return WirdPlan(
      days: days!,
      done: _prefs.wirdDone.clamp(0, days),
      khatmas: khatmas,
    );
  }

  int get khatmas => math.max(0, _prefs.wirdKhatmas);

  // All at once, so closing the app cannot leave half of it saved.
  Future<void> save(WirdPlan plan) => Future.wait([
    _prefs.setWirdDays(plan.days),
    _prefs.setWirdDone(plan.done),
    _prefs.setWirdKhatmas(plan.khatmas),
  ]);

  Future<void> clear() =>
      Future.wait([_prefs.clearWirdDays(), _prefs.setWirdDone(0)]);
}
