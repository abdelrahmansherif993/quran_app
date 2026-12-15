import '../../core/constants.dart';
import '../../core/theme/reader_palette.dart';
import '../datasources/preferences_datasource.dart';
import '../models/reader_settings.dart';

class SettingsRepository {
  const SettingsRepository(this._prefs);
  final PreferencesDataSource _prefs;

  ReaderSettings load() => ReaderSettings(
    fontSize: (_prefs.fontSize ?? AppConstants.defaultFontSize).clamp(
      AppConstants.minFontSize,
      AppConstants.maxFontSize,
    ),
    themeMode: ReaderThemeMode.values.firstWhere(
      (m) => m.name == _prefs.theme,
      orElse: () => ReaderThemeMode.cream,
    ),
    readingMode: ReadingMode.values.firstWhere(
      (m) => m.name == _prefs.mode,
      orElse: () => ReadingMode.mushaf,
    ),
  );

  Future<void> save(ReaderSettings settings) async {
    await _prefs.setFontSize(settings.fontSize);
    await _prefs.setTheme(settings.themeMode.name);
    await _prefs.setMode(settings.readingMode.name);
  }

  int get lastReadPage =>
      (_prefs.lastPage ?? 1).clamp(1, AppConstants.totalPages);
  Future<void> saveLastReadPage(int page) => _prefs.setLastPage(page);
}
