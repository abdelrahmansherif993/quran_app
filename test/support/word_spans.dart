import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// A word the mushaf library drew on screen.
class DrawnWord {
  DrawnWord(this.text, this.center);
  final String text;
  final Offset center;
}

/// The words drawn in verse fragments that a finger can press, in drawing
/// order. Each word is a text span followed by a one-space span (the ayah
/// number has no space after it).
List<DrawnWord> drawnWords(WidgetTester tester) => _drawn(tester, words: true);

/// The ayah-number ornaments drawn on screen.
List<DrawnWord> drawnAyahNumbers(WidgetTester tester) =>
    _drawn(tester, words: false);

List<DrawnWord> _drawn(WidgetTester tester, {required bool words}) {
  final out = <DrawnWord>[];
  for (final paragraph
      in tester.allRenderObjects.whereType<RenderParagraph>()) {
    if (!paragraph.attached || !paragraph.hasSize) continue;
    final leaves = <TextSpan>[];
    paragraph.text.visitChildren((span) {
      if (span is TextSpan && span.text != null) leaves.add(span);
      return true;
    });
    var offset = 0;
    for (var i = 0; i < leaves.length; i++) {
      final text = leaves[i].text!;
      final blank = text.trim().isEmpty;
      final spaceAfter =
          i + 1 < leaves.length && leaves[i + 1].text!.trim().isEmpty;
      final spaceBefore = i > 0 && leaves[i - 1].text!.trim().isEmpty;
      final wanted = words
          ? !blank && spaceAfter
          : !blank && !spaceAfter && spaceBefore && i == leaves.length - 1;
      if (wanted) {
        final boxes = paragraph.getBoxesForSelection(
          TextSelection(baseOffset: offset, extentOffset: offset + text.length),
        );
        if (boxes.isNotEmpty) {
          final center = paragraph.localToGlobal(boxes.first.toRect().center);
          // Only words a finger can reach (not scrolled away or covered).
          final reachable = tester
              .hitTestOnBinding(center)
              .path
              .any((entry) => entry.target == paragraph);
          if (reachable) out.add(DrawnWord(text, center));
        }
      }
      offset += text.length;
    }
  }
  return out;
}
