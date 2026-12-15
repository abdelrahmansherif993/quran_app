import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/reader_palette.dart';
import '../../../viewmodels/settings_view_model.dart';

const _labelStyle = TextStyle(fontSize: 20, fontWeight: FontWeight.w600);

class SettingsSheet extends ConsumerWidget {
  const SettingsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsViewModelProvider);
    final vm = ref.read(settingsViewModelProvider.notifier);
    final palette = context.palette;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'إعدادات القراءة',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            const Text('حجم الخط', style: _labelStyle),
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
                    divisions:
                        (AppConstants.maxFontSize - AppConstants.minFontSize)
                            .round(),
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
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              decoration: BoxDecoration(
                color: palette.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: palette.chromeBorder),
              ),
              child: Text(
                'ٱلۡحَمۡدُ لِلَّهِ رَبِّ ٱلۡعَٰلَمِينَ',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppConstants.quranFont,
                  fontSize: settings.fontSize,
                  height: 2,
                  color: palette.text,
                ),
              ),
            ),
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
