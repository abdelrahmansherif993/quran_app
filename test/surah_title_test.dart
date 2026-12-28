import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/viewmodels/reader_view_model.dart';

import 'support/pump_app.dart';

/// At-Tawba has no basmala, so its title gets one line of the page where every
/// other title gets two. It must still look like the others.
void main() {
  setUpAll(loadAppFonts);

  for (final screen in const [
    Size(320, 568),
    Size(390, 844),
    Size(820, 1180),
  ]) {
    testWidgets('the title of At-Tawba is not squashed on $screen', (
      tester,
    ) async {
      final container = await pumpQuranApp(tester, size: screen);

      Future<Rect> banner(int page) async {
        container.read(readerViewModelProvider.notifier).goToPage(page);
        await tester.pumpAndSettle();
        return tester.getRect(
          find.byWidgetPredicate(
            (w) =>
                w is Image &&
                w.image is AssetImage &&
                (w.image as AssetImage).assetName.contains('surah_banner'),
          ),
        );
      }

      final other = await banner(458);
      final tawba = await banner(187);
      expect(tawba.width, other.width);
      expect(tawba.height, greaterThan(other.height * 0.75));
      expect(tawba.height, lessThan(other.height * 1.2));
    });
  }
}
