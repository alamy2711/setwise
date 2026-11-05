import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/database_providers.dart';
import '../core/time/clock.dart';
import '../features/equipment/data/drift_equipment_repository.dart';
import '../features/equipment/domain/equipment.dart';
import '../features/exercises/data/drift_exercise_repository.dart';
import '../features/exercises/domain/exercise_repository.dart';
import '../features/organization/data/drift_organization_repository.dart';
import '../features/organization/domain/organization.dart';
import '../features/progress/data/drift_analytics_repository.dart';
import '../features/progress/domain/analytics.dart';
import '../features/settings/data/drift_settings_repository.dart';
import '../features/settings/domain/settings.dart';
import '../features/workout/data/drift_workout_repository.dart';

/// Repository wiring. Riverpod is the DI container: tests override [appDatabaseProvider] with an
/// in-memory database and get real repositories on top of it.
final exerciseRepositoryProvider = Provider<ExerciseRepository>(
  (ref) => DriftExerciseRepository(ref.watch(appDatabaseProvider), ref.watch(clockProvider)),
);

final organizationRepositoryProvider = Provider<OrganizationRepository>(
  (ref) => DriftOrganizationRepository(ref.watch(appDatabaseProvider), ref.watch(clockProvider)),
);

final equipmentRepositoryProvider = Provider<EquipmentRepository>(
  (ref) => DriftEquipmentRepository(ref.watch(appDatabaseProvider), ref.watch(clockProvider)),
);

/// Typed as the Drift class because the workout flow also needs `lastUsedEquipment`.
final workoutRepositoryProvider = Provider<DriftWorkoutRepository>(
  (ref) => DriftWorkoutRepository(ref.watch(appDatabaseProvider), ref.watch(clockProvider)),
);

final analyticsRepositoryProvider = Provider<AnalyticsRepository>(
  (ref) => DriftAnalyticsRepository(ref.watch(appDatabaseProvider)),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => DriftSettingsRepository(ref.watch(appDatabaseProvider)),
);

final settingsProvider = StreamProvider<Settings>((ref) => ref.watch(settingsRepositoryProvider).watch());
