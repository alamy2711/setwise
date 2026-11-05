import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../core/database/app_database.dart';
import '../core/database/connection.dart';
import '../core/database/database_providers.dart';
import '../core/database/seed/dataset_seeder.dart';
import '../core/notifications/local_notifications.dart';
import '../core/notifications/notification_permission.dart';
import '../core/notifications/rest_notifications.dart';
import '../core/time/clock.dart';
import '../features/body/data/photo_store.dart';
import '../features/health/application/health_providers.dart';
import '../features/health/data/plugin_health_gateway.dart';
import '../features/home_widget/application/home_widget_service.dart';
import '../features/home_widget/data/plugin_home_widget_gateway.dart';
import '../features/reminders/application/reminder_service.dart';
import '../features/reminders/data/plugin_reminder_gateway.dart';
import '../features/reminders/presentation/reminder_open.dart';
import '../features/workout/data/drift_workout_repository.dart';
import 'app.dart';
import 'providers.dart';

/// Starts the app: framework bindings, error handling, the database, then the root widget.
///
/// The database is opened, migrated (with a safety copy first) and seeded before the first frame,
/// so screens never see a half-initialised store. The splash screen covers this.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Errors stay on the device. A rotating local log the user can export arrives with Settings.
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Uncaught: $error\n$stack');
    return true;
  };

  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  final location = await DatabaseLocation.resolve();
  final db = await openAppDatabase(location);
  final localNotifications = LocalNotifications();
  final notifications = PluginRestNotifications(localNotifications);
  final photos = PhotoStore(Directory(p.join(location.directory.path, 'photos')));

  runApp(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        databaseLocationProvider.overrideWithValue(location),
        restNotificationsProvider.overrideWithValue(notifications),
        notificationPermissionProvider.overrideWithValue(notifications),
        reminderGatewayProvider.overrideWithValue(PluginReminderGateway(localNotifications)),
        reminderOpenerProvider.overrideWith((ref) => (kind) => openReminderTarget(ref, kind)),
        photoStoreProvider.overrideWithValue(photos),
        healthGatewayProvider.overrideWithValue(PluginHealthGateway()),
        if (Platform.isAndroid) homeWidgetGatewayProvider.overrideWithValue(const PluginHomeWidgetGateway()),
      ],
      child: const SetwiseApp(),
    ),
  );
}

/// Opens the database file, migrating and seeding as needed, and empties expired trash.
Future<AppDatabase> openAppDatabase(DatabaseLocation location) async {
  await copyAsideBeforeMigration(location);
  final db = AppDatabase(openDatabaseFile(location.file));
  await DatasetSeeder(db).seedIfNeeded(await DatasetSeeder.loadBundled(rootBundle));
  await DriftWorkoutRepository(db, const SystemClock()).purgeTrash();
  return db;
}
