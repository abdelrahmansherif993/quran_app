import 'package:shared_preferences/shared_preferences.dart';

/// Thin wrapper around [SharedPreferences] with the keys the app uses.
class PreferencesDataSource {
  const PreferencesDataSource(this._prefs);
  final SharedPreferences _prefs;

  static const _fontSize = 'reader.fontSize';
  static const _theme = 'reader.theme';
  static const _mode = 'reader.mode';
  static const _lastPage = 'reader.lastPage';
  static const _bookmarks = 'reader.bookmarks';

  double? get fontSize => _prefs.getDouble(_fontSize);
  Future<void> setFontSize(double value) => _prefs.setDouble(_fontSize, value);

  String? get theme => _prefs.getString(_theme);
  Future<void> setTheme(String value) => _prefs.setString(_theme, value);

  String? get mode => _prefs.getString(_mode);
  Future<void> setMode(String value) => _prefs.setString(_mode, value);

  int? get lastPage => _prefs.getInt(_lastPage);
  Future<void> setLastPage(int value) => _prefs.setInt(_lastPage, value);

  List<String> get bookmarks => _prefs.getStringList(_bookmarks) ?? const [];
  Future<void> setBookmarks(List<String> value) =>
      _prefs.setStringList(_bookmarks, value);
}
