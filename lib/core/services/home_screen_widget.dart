import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The "continue reading" widget on the phone's home screen.
///
/// The widget itself is native (Android: `MushafWidgetProvider`, iOS: the
/// `MushafWidget` extension) and reads the Quran text from
/// `assets/widget/pages.jsonl`. It keeps its place (page, and which screen
/// of that page) in storage it shares with the app, reached through
/// [_channel] (Android: `MainActivity`, iOS: `AppDelegate`).
class HomeScreenWidget {
  const HomeScreenWidget();

  static const _channel = MethodChannel('mushaf/home_widget');

  /// Shows [page] on the widget (from its start, unless it already shows it).
  Future<void> showPage(int page) async {
    try {
      await _channel.invokeMethod<void>('showPage', page);
    } on MissingPluginException {
      // Tests and platforms without the widget.
    } catch (e) {
      debugPrint('Home widget: $e');
    }
  }

  /// The page the reader reached on the widget, with the time they moved
  /// there (ms since epoch), or null if they never turned pages on it.
  Future<({int page, int movedAt})?> pageMovedOnWidget() async {
    try {
      final moved = await _channel.invokeMapMethod<String, num>(
        'movedOnWidget',
      );
      final page = moved?['page'], movedAt = moved?['movedAt'];
      if (page == null || movedAt == null) return null;
      return (page: page.toInt(), movedAt: movedAt.toInt());
    } on MissingPluginException {
      return null;
    } catch (e) {
      debugPrint('Home widget: $e');
      return null;
    }
  }
}
