import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'viewmodels/settings_view_model.dart';
import 'views/reader/reader_screen.dart';

class QuranApp extends ConsumerWidget {
  const QuranApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(
      settingsViewModelProvider.select((s) => s.themeMode),
    );
    return MaterialApp(
      title: 'المصحف',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(themeMode),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const ReaderScreen(),
    );
  }
}
