import 'package:wakelock_plus/wakelock_plus.dart';

/// Keeps the screen on while the app is open (no dimming or auto-lock),
/// so a long reading isn't interrupted.
class ScreenAwake {
  const ScreenAwake();

  Future<void> set({required bool on}) async {
    try {
      await WakelockPlus.toggle(enable: on);
    } catch (_) {
      // Not available on this platform (e.g. in tests): nothing to do.
    }
  }
}
