import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';
import 'connection.dart';

/// The open database. Bootstrap overrides this after opening, migrating and seeding, so screens
/// never see a half-initialised store. Tests override it with an in-memory database.
final appDatabaseProvider = Provider<AppDatabase>(
  (ref) => throw StateError('appDatabaseProvider must be overridden at startup'),
);

/// Where the database file lives. Null in tests that use an in-memory database.
final databaseLocationProvider = Provider<DatabaseLocation?>((ref) => null);
