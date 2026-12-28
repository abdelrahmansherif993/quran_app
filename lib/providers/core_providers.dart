import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/services/home_screen_widget.dart';
import '../core/services/screen_awake.dart';
import '../core/services/word_audio_player.dart';
import '../data/datasources/preferences_datasource.dart';
import '../data/repositories/bookmarks_repository.dart';
import '../data/repositories/quran_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/verse_search_repository.dart';
import '../data/repositories/word_info_repository.dart';
import '../data/repositories/wird_repository.dart';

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

final verseSearchRepositoryProvider = Provider<VerseSearchRepository>(
  (ref) => VerseSearchRepository(ref.watch(quranRepositoryProvider)),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(preferencesDataSourceProvider)),
);

final bookmarksRepositoryProvider = Provider<BookmarksRepository>(
  (ref) => BookmarksRepository(ref.watch(preferencesDataSourceProvider)),
);

final screenAwakeProvider = Provider<ScreenAwake>((ref) => const ScreenAwake());

final wirdRepositoryProvider = Provider<WirdRepository>(
  (ref) => WirdRepository(ref.watch(preferencesDataSourceProvider)),
);

final wordInfoRepositoryProvider = Provider<WordInfoRepository>(
  (ref) => WordInfoRepository(
    versesPerSurah: [
      for (final s in ref.watch(quranRepositoryProvider).surahs) s.verseCount,
    ],
  ),
);

final wordAudioPlayerProvider = Provider<WordAudioPlayer>((ref) {
  final player = DeviceWordAudioPlayer();
  ref.onDispose(player.stop);
  return player;
});

final homeScreenWidgetProvider = Provider<HomeScreenWidget>(
  (ref) => const HomeScreenWidget(),
);
