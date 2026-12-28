import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/services/home_screen_widget.dart';
import 'package:quran_app/data/models/verse_ref.dart';
import 'package:quran_app/data/repositories/quran_repository.dart';
import 'package:quran_app/providers/core_providers.dart';
import 'package:quran_app/viewmodels/reader_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stands in for the native widget storage.
class _FakeWidget implements HomeScreenWidget {
  int? page;
  int? movedAt;

  @override
  Future<void> showPage(int page) async => this.page = page;

  @override
  Future<({int page, int movedAt})?> pageMovedOnWidget() async =>
      movedAt == null ? null : (page: page!, movedAt: movedAt!);
}

Future<(ProviderContainer, _FakeWidget)> _container(int lastPage) async {
  SharedPreferences.setMockInitialValues({'reader.lastPage': lastPage});
  final prefs = await SharedPreferences.getInstance();
  final widget = _FakeWidget();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      homeScreenWidgetProvider.overrideWithValue(widget),
    ],
  );
  addTearDown(container.dispose);
  return (container, widget);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the widget follows the pages read in the app', () async {
    final (c, widget) = await _container(50);
    final vm = c.read(readerViewModelProvider.notifier);
    await vm.syncWithHomeWidget();
    expect(widget.page, 50);
    vm.onPageChanged(51);
    expect(widget.page, 51);
    vm.goToPage(300);
    expect(widget.page, 300);
  });

  test('the app opens where the reader got to on the widget', () async {
    final (c, widget) = await _container(50);
    final vm = c.read(readerViewModelProvider.notifier);
    widget
      ..page = 53
      ..movedAt = 1000;
    await vm.syncWithHomeWidget();
    expect(c.read(readerViewModelProvider).currentPage, 53);
    expect(c.read(sharedPreferencesProvider).getInt('reader.lastPage'), 53);

    // Reading on in the app is not undone by the same widget move.
    vm.onPageChanged(60);
    await vm.syncWithHomeWidget();
    expect(c.read(readerViewModelProvider).currentPage, 60);
    expect(widget.page, 60);

    // A newer move on the widget wins again.
    widget
      ..page = 61
      ..movedAt = 2000;
    await vm.syncWithHomeWidget();
    expect(c.read(readerViewModelProvider).currentPage, 61);
  });

  test('the widget text covers every page, in short screens', () {
    final lines = File('assets/widget/pages.jsonl').readAsLinesSync();
    expect(lines.length, 604);
    final words = StringBuffer();
    for (final line in lines) {
      final page = jsonDecode(line) as Map<String, dynamic>;
      final parts = page['p'] as List;
      expect(parts, isNotEmpty);
      for (final part in parts) {
        final text = part['x'] as String;
        expect(text.length, lessThanOrEqualTo(260));
        // A verse number never stands without the end of its verse.
        expect(text, isNot(matches(RegExp('(^| )﴿'))));
        words.write('$text ');
      }
    }
    expect(lines.first, allOf(contains('سورة الفاتحة'), contains('﴿٧﴾')));
    expect(lines.last, contains('سورة الناس'));

    // Every verse, in order, letter for letter, with both shapes of tanween.
    final quran = QuranRepository();
    final expected = StringBuffer();
    for (final surah in quran.surahs) {
      for (var v = 1; v <= surah.verseCount; v++) {
        final number = '$v'.replaceAllMapped(
          RegExp('[0-9]'),
          (m) => String.fromCharCode(0x0660 + int.parse(m[0]!)),
        );
        expected.write(
          '${quran.uthmanicText(VerseRef(surah.number, v))}\u00A0﴿$number﴾ ',
        );
      }
    }
    expect(words.toString(), expected.toString());
    expect('\u0657'.allMatches('$words').length, greaterThan(1000));
  });
}
