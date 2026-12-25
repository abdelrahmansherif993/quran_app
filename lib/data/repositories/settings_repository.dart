import '../../core/constants.dart';
import '../../core/theme/reader_palette.dart';
import '../datasources/preferences_datasource.dart';
import '../models/reader_settings.dart';
import '../models/verse_ref.dart';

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
    uiScale: UiScale.values.firstWhere(
      (m) => m.name == _prefs.uiScale,
      orElse: () => UiScale.normal,
    ),
    keepScreenOn: _prefs.keepScreenOn ?? true,
  );

  Future<void> save(ReaderSettings settings) => Future.wait([
    _prefs.setFontSize(settings.fontSize),
    _prefs.setTheme(settings.themeMode.name),
    _prefs.setMode(settings.readingMode.name),
    _prefs.setUiScale(settings.uiScale.name),
    _prefs.setKeepScreenOn(settings.keepScreenOn),
  ]);

  int get lastReadPage =>
      (_prefs.lastPage ?? 1).clamp(1, AppConstants.totalPages);

  VerseRef? get lastReadVerse {
    final parts = (_prefs.lastVerse ?? '')
        .split(':')
        .map(int.tryParse)
        .toList();
    return parts.length == 2 && parts[0] != null && parts[1] != null
        ? VerseRef(parts[0]!, parts[1]!)
        : null;
  }

  Future<void> saveLastRead(int page, VerseRef verse) => Future.wait([
    _prefs.setLastPage(page),
    _prefs.setLastVerse('${verse.surah}:${verse.verse}'),
  ]);

  int get widgetSeenMove => _prefs.widgetSeenMove;
  Future<void> saveWidgetSeenMove(int value) => _prefs.setWidgetSeenMove(value);
}
