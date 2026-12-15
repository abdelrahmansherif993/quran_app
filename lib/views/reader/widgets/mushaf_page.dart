import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/ayah.dart';
import '../../../data/models/quran_data.dart';
import '../../../viewmodels/reader_view_model.dart';
import '../../../viewmodels/settings_view_model.dart';
import 'ayah_marker.dart';
import 'surah_header.dart';

/// Renders one page of the mushaf as flowing, justified text.
class MushafPage extends ConsumerStatefulWidget {
  const MushafPage({
    super.key,
    required this.page,
    required this.quran,
    required this.onAyahTap,
  });

  final int page;
  final QuranData quran;
  final ValueChanged<Ayah> onAyahTap;

  @override
  ConsumerState<MushafPage> createState() => _MushafPageState();
}

class _MushafPageState extends ConsumerState<MushafPage> {
  final _recognizers = <TapGestureRecognizer>[];

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  TapGestureRecognizer _recognizerFor(Ayah ayah) {
    final r = TapGestureRecognizer()..onTap = () => widget.onAyahTap(ayah);
    _recognizers.add(r);
    return r;
  }

  /// Splits the page's verses into runs that belong to the same surah.
  List<List<Ayah>> _segments(List<Ayah> ayahs) {
    final segments = <List<Ayah>>[];
    for (final ayah in ayahs) {
      if (segments.isEmpty ||
          segments.last.first.surahNumber != ayah.surahNumber) {
        segments.add([ayah]);
      } else {
        segments.last.add(ayah);
      }
    }
    return segments;
  }

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();

    final palette = context.palette;
    final fontSize = ref.watch(
      settingsViewModelProvider.select((s) => s.fontSize),
    );
    final selected = ref.watch(
      readerViewModelProvider.select(
        (s) => s.selectedAyah?.page == widget.page ? s.selectedAyah : null,
      ),
    );

    // The first two pages are traditionally centred, like a printed mushaf.
    final isOpening = widget.page <= 2;
    final textStyle = TextStyle(
      fontFamily: AppConstants.quranFont,
      fontSize: fontSize,
      height: 2.15,
      color: palette.text,
    );

    final children = <Widget>[];
    for (final segment in _segments(widget.quran.ayahsOfPage(widget.page))) {
      if (segment.first.number == 1) {
        children.add(
          SurahHeader(
            surah: widget.quran.surah(segment.first.surahNumber),
            fontSize: fontSize,
          ),
        );
      }
      children.add(
        Text.rich(
          TextSpan(
            style: textStyle,
            children: [
              for (final ayah in segment) ...[
                TextSpan(
                  text: ayah.text,
                  recognizer: _recognizerFor(ayah),
                  style: ayah == selected
                      ? TextStyle(backgroundColor: palette.highlight)
                      : null,
                ),
                const TextSpan(text: ' '),
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: GestureDetector(
                    onTap: () => widget.onAyahTap(ayah),
                    child: AyahMarker(
                      number: ayah.number,
                      size: fontSize * 1.3,
                    ),
                  ),
                ),
                const TextSpan(text: ' '),
              ],
            ],
          ),
          textAlign: isOpening ? TextAlign.center : TextAlign.justify,
          textDirection: TextDirection.rtl,
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight - 16),
          child: Column(
            mainAxisAlignment: isOpening
                ? MainAxisAlignment.center
                : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}
