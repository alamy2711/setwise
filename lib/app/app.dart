import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/design_system/design_system.dart';
import '../core/lifecycle/app_service.dart';
import '../features/health/application/health_service.dart';
import '../features/home_widget/application/home_widget_service.dart';
import '../features/reminders/application/reminder_service.dart';
import '../features/settings/application/theme_mode_controller.dart';
import '../l10n/generated/app_localizations.dart';
import 'router.dart';

/// The app-level services (Phase 5), in the order they start.
final appServicesProvider = Provider<List<AppService>>(
  (ref) => [
    ref.watch(healthServiceProvider),
    ref.watch(reminderServiceProvider),
    ref.watch(homeWidgetServiceProvider),
  ],
);

class SetwiseApp extends ConsumerStatefulWidget {
  const SetwiseApp({super.key});

  @override
  ConsumerState<SetwiseApp> createState() => _SetwiseAppState();
}

class _SetwiseAppState extends ConsumerState<SetwiseApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => _each((s) => s.resumed()));
    // After the first frame, so nothing here delays showing the app.
    WidgetsBinding.instance.addPostFrameCallback((_) => _each((s) => s.start()));
  }

  /// Services never take the app down: a failure is logged and the next resume tries again.
  void _each(Future<void> Function(AppService) action) {
    if (!mounted) return;
    for (final service in ref.read(appServicesProvider)) {
      action(service).catchError((Object e, StackTrace st) => debugPrint('App service failed: $e\n$st'));
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      debugShowCheckedModeBanner: false,
      theme: buildSetwiseThemeData(SetwiseTheme.light),
      darkTheme: buildSetwiseThemeData(SetwiseTheme.dark),
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(routerProvider),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}
