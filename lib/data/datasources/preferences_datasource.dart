import 'package:shared_preferences/shared_preferences.dart';

/// Thin wrapper around [SharedPreferences] with the keys the app uses.
class PreferencesDataSource {
  const PreferencesDataSource(this._prefs);
  final SharedPreferences _prefs;

  static const _fontSize = 'reader.fontSize';
  static const _theme = 'reader.theme';
  static const _mode = 'reader.mode';
  static const _lastPage = 'reader.lastPage';
  static const _lastVerse = 'reader.lastVerse';
  static const _widgetSeenMove = 'widget.seenMovedAt';
  static const _bookmarks = 'reader.bookmarks';
  static const _uiScale = 'app.uiScale';
  static const _keepScreenOn = 'app.keepScreenOn';
  static const _wirdDays = 'wird.days';
  static const _wirdDone = 'wird.done';
  static const _wirdKhatmas = 'wird.khatmas';

  /// A saved value, or null if there is none or it is of another type.
  T? _read<T>(String key) {
    final value = _prefs.get(key);
    return value is T ? value : null;
  }

  double? get fontSize => _read<double>(_fontSize);
  Future<void> setFontSize(double value) => _prefs.setDouble(_fontSize, value);

  String? get theme => _read<String>(_theme);
  Future<void> setTheme(String value) => _prefs.setString(_theme, value);

  String? get mode => _read<String>(_mode);
  Future<void> setMode(String value) => _prefs.setString(_mode, value);

  int? get lastPage => _read<int>(_lastPage);
  Future<void> setLastPage(int value) => _prefs.setInt(_lastPage, value);

  /// The verse at the top in large-text mode, as "surah:verse".
  String? get lastVerse => _read<String>(_lastVerse);
  Future<void> setLastVerse(String value) =>
      _prefs.setString(_lastVerse, value);

  /// The last page turn on the home screen widget the app has followed.
  int get widgetSeenMove => _read<int>(_widgetSeenMove) ?? 0;
  Future<void> setWidgetSeenMove(int value) =>
      _prefs.setInt(_widgetSeenMove, value);

  List<String> get bookmarks => _prefs.get(_bookmarks) is List
      ? _prefs.getStringList(_bookmarks)!
      : const [];
  Future<void> setBookmarks(List<String> value) =>
      _prefs.setStringList(_bookmarks, value);

  String? get uiScale => _read<String>(_uiScale);
  Future<void> setUiScale(String value) => _prefs.setString(_uiScale, value);

  bool? get keepScreenOn => _read<bool>(_keepScreenOn);
  Future<void> setKeepScreenOn(bool value) =>
      _prefs.setBool(_keepScreenOn, value);

  /// Daily wird: length of the plan in days (null = no plan).
  int? get wirdDays => _read<int>(_wirdDays);
  Future<void> setWirdDays(int value) => _prefs.setInt(_wirdDays, value);
  Future<void> clearWirdDays() => _prefs.remove(_wirdDays);

  /// Daily wird: how many days of the plan are done.
  int get wirdDone => _read<int>(_wirdDone) ?? 0;
  Future<void> setWirdDone(int value) => _prefs.setInt(_wirdDone, value);

  /// How many complete readings (khatmas) were finished.
  int get wirdKhatmas => _read<int>(_wirdKhatmas) ?? 0;
  Future<void> setWirdKhatmas(int value) => _prefs.setInt(_wirdKhatmas, value);
}
