/// Helpers for working with Arabic text and numbers.
abstract final class ArabicUtils {
  static const _easternDigits = [
    '٠',
    '١',
    '٢',
    '٣',
    '٤',
    '٥',
    '٦',
    '٧',
    '٨',
    '٩',
  ];

  /// Converts western digits (0-9) to Arabic-Indic digits (٠-٩).
  static String toArabicDigits(Object number) {
    final buffer = StringBuffer();
    for (final unit in number.toString().codeUnits) {
      if (unit >= 48 && unit <= 57) {
        buffer.write(_easternDigits[unit - 48]);
      } else {
        buffer.writeCharCode(unit);
      }
    }
    return buffer.toString();
  }

  /// Strips diacritics / Quranic annotation marks and unifies letter forms so
  /// a user can search the Uthmani text with plain Arabic typing.
  static String normalize(String input) {
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      if (_isMark(rune)) continue;
      buffer.writeCharCode(_unify(rune));
    }
    return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static bool _isMark(int r) =>
      (r >= 0x0610 && r <= 0x061A) ||
      (r >= 0x064B && r <= 0x065F) ||
      r == 0x0670 ||
      r == 0x0640 ||
      (r >= 0x06D6 && r <= 0x06ED) ||
      (r >= 0x08D3 && r <= 0x08FF);

  static int _unify(int r) {
    switch (r) {
      case 0x0671: // ٱ
      case 0x0622: // آ
      case 0x0623: // أ
      case 0x0625: // إ
        return 0x0627; // ا
      case 0x0649: // ى
      case 0x0626: // ئ
      case 0x06CC: // ی
        return 0x064A; // ي
      case 0x0629: // ة
        return 0x0647; // ه
      case 0x0624: // ؤ
        return 0x0648; // و
      default:
        return r;
    }
  }
}
