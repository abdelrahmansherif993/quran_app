import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants.dart';
import '../core/theme/reader_palette.dart';
import '../data/models/reader_settings.dart';
import '../providers/core_providers.dart';

class SettingsViewModel extends Notifier<ReaderSettings> {
  @override
  ReaderSettings build() {
    final settings = ref.read(settingsRepositoryProvider).load();
    ref.read(screenAwakeProvider).set(on: settings.keepScreenOn);
    return settings;
  }

  void setFontSize(double size) => _update(
    state.copyWith(
      fontSize: size.clamp(AppConstants.minFontSize, AppConstants.maxFontSize),
    ),
  );

  void increaseFont() => setFontSize(state.fontSize + 2);
  void decreaseFont() => setFontSize(state.fontSize - 2);

  void setTheme(ReaderThemeMode mode) =>
      _update(state.copyWith(themeMode: mode));

  void setReadingMode(ReadingMode mode) =>
      _update(state.copyWith(readingMode: mode));

  void setUiScale(UiScale scale) => _update(state.copyWith(uiScale: scale));

  void setKeepScreenOn(bool on) {
    _update(state.copyWith(keepScreenOn: on));
    ref.read(screenAwakeProvider).set(on: on);
  }

  void _update(ReaderSettings next) {
    state = next;
    ref.read(settingsRepositoryProvider).save(next);
  }
}

final settingsViewModelProvider =
    NotifierProvider<SettingsViewModel, ReaderSettings>(SettingsViewModel.new);
