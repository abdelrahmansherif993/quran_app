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

  /// Converts Arabic-Indic digits (٠-٩, ۰-۹) to western ones.
  static String toWesternDigits(String text) => text.replaceAllMapped(
    RegExp('[٠-٩۰-۹]'),
    (m) => '${(m[0]!.codeUnitAt(0) - 0x660) % 0x90 % 10}',
  );

  /// [text] as people type it: no marks, and one form for letters that are
  /// often swapped (أ إ آ ا, ى ي, ة ه, ؤ و, ئ ي).
  static String searchKey(String text) => text
      .replaceAll(RegExp('[\u064B-\u065F\u0670\u06D6-\u06ED\u0640ء]'), '')
      .replaceAll(RegExp('[أإآٱ]'), 'ا')
      .replaceAll(RegExp('[ىئی]'), 'ي')
      .replaceAll('ؤ', 'و')
      .replaceAll('ة', 'ه')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  /// A number with its noun: "٧ آيات" (3 to 10, 103 to 110 ...), "٢٨٦ آية".
  static String counted(int n, {required String one, required String few}) {
    final rest = n % 100;
    return '${toArabicDigits(n)} ${rest >= 3 && rest <= 10 ? few : one}';
  }

  static String verses(int n) => counted(n, one: 'آية', few: 'آيات');
  static String pages(int n) => counted(n, one: 'صفحة', few: 'صفحات');
  static String days(int n) => counted(n, one: 'يوم', few: 'أيام');
}
