import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qcf_quran_lite/qcf_quran_lite.dart';

import '../../../core/constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/reader_palette.dart';
import '../../../core/utils/arabic_utils.dart';
import '../../../data/models/reader_settings.dart';
import '../../../data/models/verse_ref.dart';
import '../../../providers/core_providers.dart';
import '../../../viewmodels/settings_view_model.dart';

const _labelStyle = TextStyle(fontSize: 20, fontWeight: FontWeight.w600);

class SettingsSheet extends ConsumerWidget {
  const SettingsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsViewModelProvider);
    final vm = ref.read(settingsViewModelProvider.notifier);
    final palette = context.palette;
    final isLarge = settings.readingMode == ReadingMode.largeText;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'الإعدادات',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            const Text('طريقة العرض', style: _labelStyle),
            const SizedBox(height: 8),
            _Choices<ReadingMode>(
              values: ReadingMode.values,
              selected: settings.readingMode,
              label: (m) => m.label,
              onSelect: vm.setReadingMode,
            ),
            const SizedBox(height: 20),
            const Text('حجم الخط', style: _labelStyle),
            if (!isLarge)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'صفحات المصحف بحجمها الأصلي. لتكبير الخط اختر "خط كبير".',
                  style: TextStyle(fontSize: 17, color: palette.muted),
                ),
              ),
            if (isLarge) ...[
              Row(
                children: [
                  _BigButton(
                    icon: Icons.remove_rounded,
                    label: 'تصغير',
                    onTap: vm.decreaseFont,
                  ),
                  Expanded(
                    child: Slider(
                      value: settings.fontSize,
                      min: AppConstants.minFontSize,
                      max: AppConstants.maxFontSize,
                      semanticFormatterCallback: (v) =>
                          'حجم الخط ${ArabicUtils.toArabicDigits(v.round())}',
                      onChanged: vm.setFontSize,
                    ),
                  ),
                  _BigButton(
                    icon: Icons.add_rounded,
                    label: 'تكبير',
                    onTap: vm.increaseFont,
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 8,
                  horizontal: 12,
                ),
                decoration: BoxDecoration(
                  color: palette.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: palette.chromeBorder),
                ),
                child: Text(
                  ref
                      .watch(quranRepositoryProvider)
                      .glyphText(const VerseRef(1, 2)),
                  key: const Key('font-size-sample'),
                  semanticsLabel: ref
                      .watch(quranRepositoryProvider)
                      .verseText(const VerseRef(1, 2)),
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  style: QuranTextStyles.hafsStyle(
                    fontSize: settings.fontSize,
                    color: palette.text,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            const Text('لون الصفحة', style: _labelStyle),
            const SizedBox(height: 8),
            _Choices<ReaderThemeMode>(
              values: ReaderThemeMode.values,
              selected: settings.themeMode,
              label: (m) => m.label,
              leading: (m) => _Swatch(ReaderPalette.of(m)),
              onSelect: vm.setTheme,
            ),
            const SizedBox(height: 20),
            const Text('حجم الكلام والأزرار', style: _labelStyle),
            const SizedBox(height: 8),
            _Choices<UiScale>(
              values: UiScale.values,
              selected: settings.uiScale,
              perRow: 3,
              label: (m) => m.label,
              onSelect: vm.setUiScale,
            ),
            const SizedBox(height: 20),
            _Toggle(
              title: 'الشاشة متطفيش',
              subtitle: 'الشاشة تفضل منورة وانت بتقرأ',
              value: settings.keepScreenOn,
              onChanged: vm.setKeepScreenOn,
            ),
            const SizedBox(height: 20),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(60),
                textStyle: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('تم'),
            ),
          ],
        ),
      ),
    );
  }
}

class _BigButton extends StatelessWidget {
  const _BigButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton.filledTonal(
        iconSize: 32,
        tooltip: label, // its name for the screen reader
        padding: const EdgeInsets.all(12),
        onPressed: onTap,
        icon: Icon(icon),
      ),
      ExcludeSemantics(
        child: Text(label, style: const TextStyle(fontSize: 16)),
      ),
    ],
  );
}

/// Big, clearly-marked options laid out in rows (easier to hit and read
/// than a segmented button).
class _Choices<T> extends StatelessWidget {
  const _Choices({
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelect,
    this.leading,
    this.perRow = 2,
  });

  final List<T> values;
  final T selected;
  final String Function(T) label;
  final Widget Function(T)? leading;
  final ValueChanged<T> onSelect;
  final int perRow;

  @override
  Widget build(BuildContext context) {
    final rows = <List<T>>[
      for (var i = 0; i < values.length; i += perRow)
        values.sublist(i, (i + perRow).clamp(0, values.length)),
    ];
    return Column(
      children: [
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                for (var i = 0; i < perRow; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: i < row.length
                        ? _ChoiceTile(
                            label: label(row[i]),
                            leading: leading?.call(row[i]),
                            selected: row[i] == selected,
                            onTap: () => onSelect(row[i]),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.label,
    required this.selected,
    required this.onTap,
    this.leading,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final border = selected
        ? palette.accent
        : (palette.isHighContrast ? palette.text : palette.chromeBorder);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected
            ? palette.accent.withValues(alpha: 0.16)
            : palette.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: border, width: selected ? 3 : 1.5),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 58),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ?(selected
                      ? Icon(Icons.check_rounded, size: 24, color: palette.text)
                      : leading),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: selected
                            ? FontWeight.w800
                            : FontWeight.w500,
                        color: palette.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.palette);
  final ReaderPalette palette;

  @override
  Widget build(BuildContext context) => Container(
    width: 22,
    height: 22,
    decoration: BoxDecoration(
      color: palette.background,
      shape: BoxShape.circle,
      border: Border.all(color: context.palette.text, width: 1.5),
    ),
    child: Center(
      child: Text(
        'ع',
        style: TextStyle(fontSize: 11, height: 1, color: palette.text),
      ),
    ),
  );
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: palette.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: palette.isHighContrast ? palette.text : palette.chromeBorder,
          width: 1.5,
        ),
      ),
      child: SwitchListTile(
        value: value,
        onChanged: onChanged,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: palette.text,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(fontSize: 16, color: palette.muted),
        ),
      ),
    );
  }
}
