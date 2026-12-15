/// Formatting helpers for the app's own Arabic labels.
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
}
