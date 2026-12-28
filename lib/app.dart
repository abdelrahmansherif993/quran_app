import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/constants.dart';
import 'core/theme/app_theme.dart';
import 'viewmodels/reader_view_model.dart';
import 'viewmodels/settings_view_model.dart';
import 'views/reader/reader_screen.dart';

class QuranApp extends ConsumerWidget {
  const QuranApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(
      settingsViewModelProvider.select((s) => s.themeMode),
    );
    final uiScale = ref.watch(
      settingsViewModelProvider.select((s) => s.uiScale),
    );
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(themeMode),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // The app-wide size setting multiplies the phone's own text size
      // (kept within a range the layouts are tested at).
      builder: (context, child) {
        final system = MediaQuery.textScalerOf(context)
            .scale(1)
            .clamp(1.0, 1.3);
        final scale = (system * uiScale.factor).clamp(1.0, 1.6);
        return MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: AppTheme.systemBars(themeMode),
            child: child!,
          ),
        );
      },
      home: const _HomeWidgetSync(child: ReaderScreen()),
    );
  }
}

/// Keeps the app and the home screen widget on the same page: at launch and
/// every time the app comes back to the front.
class _HomeWidgetSync extends ConsumerStatefulWidget {
  const _HomeWidgetSync({required this.child});
  final Widget child;

  @override
  ConsumerState<_HomeWidgetSync> createState() => _HomeWidgetSyncState();
}

class _HomeWidgetSyncState extends ConsumerState<_HomeWidgetSync> {
  late final AppLifecycleListener _lifecycle;

  void _sync() =>
      ref.read(readerViewModelProvider.notifier).syncWithHomeWidget();

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _sync);
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
