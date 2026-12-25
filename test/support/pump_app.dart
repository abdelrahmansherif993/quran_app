import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show CircularProgressIndicator;
import 'package:quran_app/app.dart';
import 'package:quran_app/core/services/screen_awake.dart';
import 'package:quran_app/providers/core_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NoAwake implements ScreenAwake {
  @override
  Future<void> set({required bool on}) async {}
}

/// Loads the app's real fonts (tests draw squares otherwise), so words are
/// where they are on a phone.
Future<void> loadAppFonts() async {
  final manifest =
      jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final family in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(family['family'] as String);
    for (final font in (family['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
  // Labels use the phone's own font; any real Arabic font will do here.
  final system = File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf');
  if (system.existsSync()) {
    final bytes = ByteData.sublistView(system.readAsBytesSync());
    await (FontLoader('Roboto')..addFont(Future.value(bytes))).load();
    hasLabelFont = true;
  }
}

/// Whether labels are drawn with a real font (otherwise as wide squares).
bool hasLabelFont = false;

/// Starts the app on a screen of [size] (logical pixels), with saved [prefs].
Future<ProviderContainer> pumpQuranApp(
  WidgetTester tester, {
  Map<String, Object> prefs = const {},
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  rootBundle.clear(); // files read by an earlier test belong to its clock
  SharedPreferences.setMockInitialValues(prefs);
  final sp = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(sp),
      screenAwakeProvider.overrideWithValue(NoAwake()),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const QuranApp()),
  );
  await tester.pumpAndSettle();
  return container;
}

/// Waits for bundled files, which load off the test's clock.
Future<void> settleWithAssets(WidgetTester tester) async {
  for (var i = 0; i < 200; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    if (i > 2 && find.byType(CircularProgressIndicator).evaluate().isEmpty) {
      break;
    }
  }
  await tester.pumpAndSettle();
}
