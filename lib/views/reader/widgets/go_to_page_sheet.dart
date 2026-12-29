import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/arabic_utils.dart';
import '../../../providers/core_providers.dart';
import '../../../viewmodels/reader_view_model.dart';

/// Goes to any page: type its number, or drag the bar. The surah and juz of
/// the chosen page show before going.
class GoToPageSheet extends ConsumerStatefulWidget {
  const GoToPageSheet({super.key, required this.page});
  final int page;

  @override
  ConsumerState<GoToPageSheet> createState() => _GoToPageSheetState();
}

class _GoToPageSheetState extends ConsumerState<GoToPageSheet> {
  final _number = TextEditingController();

  /// Null while what is typed is not a page.
  late int? _page = widget.page;

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  void _typed(String text) {
    final n = int.tryParse(ArabicUtils.toWesternDigits(text));
    setState(
      () => _page = text.isEmpty
          ? widget.page
          : n != null && n >= 1 && n <= AppConstants.totalPages
          ? n
          : null,
    );
  }

  void _go() {
    final page = _page;
    if (page == null) return;
    ref.read(readerViewModelProvider.notifier).goToPage(page);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final quran = ref.watch(quranRepositoryProvider);
    final page = _page;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          12 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'الذهاب إلى صفحة',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _number,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.go,
              textAlign: TextAlign.center,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[0-9٠-٩۰-۹]')),
                LengthLimitingTextInputFormatter(3),
              ],
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w700,
                color: palette.text,
              ),
              decoration: InputDecoration(
                hintText: ArabicUtils.toArabicDigits(page ?? widget.page),
                hintStyle: TextStyle(color: palette.muted),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onChanged: _typed,
              onSubmitted: (_) => _go(),
            ),
            const SizedBox(height: 10),
            Text(
              page == null
                  ? 'اكتب رقمًا من ١ إلى ٦٠٤'
                  : '${quran.pageTitle(page)} • '
                        'الجزء\u00A0${ArabicUtils.toArabicDigits(quran.juzOfPage(page))}',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 19, color: palette.text),
            ),
            Slider(
              inactiveColor: palette.muted.withValues(alpha: 0.4),
              min: 1,
              max: AppConstants.totalPages.toDouble(),
              value: (page ?? widget.page).toDouble(),
              semanticFormatterCallback: (v) =>
                  'صفحة ${ArabicUtils.toArabicDigits(v.round())}',
              onChanged: (v) {
                _number.clear();
                FocusScope.of(context).unfocus();
                setState(() => _page = v.round());
              },
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: page == null ? null : _go,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
              child: const Text(
                'اذهب',
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
