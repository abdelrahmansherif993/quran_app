import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qcf_quran_lite/qcf_quran_lite.dart';

import '../../../core/constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/reader_palette.dart';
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
              'إعدادات القراءة',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            const Text('طريقة العرض', style: _labelStyle),
            const SizedBox(height: 8),
            SegmentedButton<ReadingMode>(
              showSelectedIcon: false,
              style: const ButtonStyle(
                minimumSize: WidgetStatePropertyAll(Size.fromHeight(56)),
              ),
              segments: [
                for (final mode in ReadingMode.values)
                  ButtonSegment(
                    value: mode,
                    label: Text(
                      mode.label,
                      style: const TextStyle(fontSize: 18),
                    ),
                  ),
              ],
              selected: {settings.readingMode},
              onSelectionChanged: (s) => vm.setReadingMode(s.first),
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
            SegmentedButton<ReaderThemeMode>(
              showSelectedIcon: false,
              style: const ButtonStyle(
                minimumSize: WidgetStatePropertyAll(Size.fromHeight(56)),
              ),
              segments: [
                for (final mode in ReaderThemeMode.values)
                  ButtonSegment(
                    value: mode,
                    label: Text(
                      mode.label,
                      style: const TextStyle(fontSize: 18),
                    ),
                    icon: CircleAvatar(
                      radius: 8,
                      backgroundColor: ReaderPalette.of(mode).background,
                    ),
                  ),
              ],
              selected: {settings.themeMode},
              onSelectionChanged: (s) => vm.setTheme(s.first),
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
        padding: const EdgeInsets.all(12),
        onPressed: onTap,
        icon: Icon(icon),
      ),
      Text(label, style: const TextStyle(fontSize: 16)),
    ],
  );
}
