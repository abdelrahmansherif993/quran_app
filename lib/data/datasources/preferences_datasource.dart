import 'package:shared_preferences/shared_preferences.dart';

/// Thin wrapper around [SharedPreferences] with the keys the app uses.
class PreferencesDataSource {
  const PreferencesDataSource(this._prefs);
  final SharedPreferences _prefs;

  static const _fontSize = 'reader.fontSize';
  static const _theme = 'reader.theme';
  static const _mode = 'reader.mode';
  static const _lastPage = 'reader.lastPage';
  static const _widgetSeenMove = 'widget.seenMovedAt';
  static const _bookmarks = 'reader.bookmarks';
  static const _uiScale = 'app.uiScale';
  static const _keepScreenOn = 'app.keepScreenOn';
  static const _wirdDays = 'wird.days';
  static const _wirdDone = 'wird.done';
  static const _wirdKhatmas = 'wird.khatmas';

  double? get fontSize => _prefs.getDouble(_fontSize);
  Future<void> setFontSize(double value) => _prefs.setDouble(_fontSize, value);

  String? get theme => _prefs.getString(_theme);
  Future<void> setTheme(String value) => _prefs.setString(_theme, value);

  String? get mode => _prefs.getString(_mode);
  Future<void> setMode(String value) => _prefs.setString(_mode, value);

  int? get lastPage => _prefs.getInt(_lastPage);
  Future<void> setLastPage(int value) => _prefs.setInt(_lastPage, value);

  /// The last page turn on the home screen widget the app has followed.
  int get widgetSeenMove => _prefs.getInt(_widgetSeenMove) ?? 0;
  Future<void> setWidgetSeenMove(int value) =>
      _prefs.setInt(_widgetSeenMove, value);

  List<String> get bookmarks => _prefs.getStringList(_bookmarks) ?? const [];
  Future<void> setBookmarks(List<String> value) =>
      _prefs.setStringList(_bookmarks, value);

  String? get uiScale => _prefs.getString(_uiScale);
  Future<void> setUiScale(String value) => _prefs.setString(_uiScale, value);

  bool? get keepScreenOn => _prefs.getBool(_keepScreenOn);
  Future<void> setKeepScreenOn(bool value) =>
      _prefs.setBool(_keepScreenOn, value);

  /// Daily wird: length of the plan in days (null = no plan).
  int? get wirdDays => _prefs.getInt(_wirdDays);
  Future<void> setWirdDays(int value) => _prefs.setInt(_wirdDays, value);
  Future<void> clearWirdDays() => _prefs.remove(_wirdDays);

  /// Daily wird: how many days of the plan are done.
  int get wirdDone => _prefs.getInt(_wirdDone) ?? 0;
  Future<void> setWirdDone(int value) => _prefs.setInt(_wirdDone, value);

  /// How many complete readings (khatmas) were finished.
  int get wirdKhatmas => _prefs.getInt(_wirdKhatmas) ?? 0;
  Future<void> setWirdKhatmas(int value) => _prefs.setInt(_wirdKhatmas, value);
}
