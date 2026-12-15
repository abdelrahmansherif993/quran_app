import '../datasources/preferences_datasource.dart';
import '../models/wird_plan.dart';

class WirdRepository {
  const WirdRepository(this._prefs);
  final PreferencesDataSource _prefs;

  /// The current plan, or null if the user hasn't started one.
  WirdPlan? load() {
    final days = _prefs.wirdDays;
    if (days == null || days <= 0) return null;
    return WirdPlan(
      days: days,
      done: _prefs.wirdDone.clamp(0, days),
      khatmas: _prefs.wirdKhatmas,
    );
  }

  int get khatmas => _prefs.wirdKhatmas;

  Future<void> save(WirdPlan plan) async {
    await _prefs.setWirdDays(plan.days);
    await _prefs.setWirdDone(plan.done);
    await _prefs.setWirdKhatmas(plan.khatmas);
  }

  Future<void> clear() async {
    await _prefs.clearWirdDays();
    await _prefs.setWirdDone(0);
  }
}
