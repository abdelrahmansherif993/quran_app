import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/datasources/preferences_datasource.dart';
import '../data/repositories/bookmarks_repository.dart';
import '../data/repositories/quran_repository.dart';
import '../data/repositories/settings_repository.dart';

/// Overridden in `main()` with the instance created at start-up.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider not overridden'),
);

final preferencesDataSourceProvider = Provider<PreferencesDataSource>(
  (ref) => PreferencesDataSource(ref.watch(sharedPreferencesProvider)),
);

final quranRepositoryProvider = Provider<QuranRepository>(
  (ref) => QuranRepository(),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(preferencesDataSourceProvider)),
);

final bookmarksRepositoryProvider = Provider<BookmarksRepository>(
  (ref) => BookmarksRepository(ref.watch(preferencesDataSourceProvider)),
);
