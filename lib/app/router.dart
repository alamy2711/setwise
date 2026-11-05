import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/body/presentation/compare_screen.dart';
import '../features/body/presentation/measurement_screen.dart';
import '../features/body/presentation/measurement_types_screen.dart';
import '../features/body/presentation/photo_screen.dart';
import '../features/body/presentation/photos_screen.dart';
import '../features/credits/presentation/credits_screen.dart';
import '../features/dev_catalog/presentation/catalog_screen.dart';
import '../features/dev_catalog/presentation/workout_preview_screen.dart';
import '../features/equipment/presentation/equipment_screen.dart';
import '../features/exercises/presentation/exercise_detail_screen.dart';
import '../features/exercises/presentation/exercise_form_screen.dart';
import '../features/history/presentation/history_screen.dart';
import '../features/history/presentation/session_screen.dart';
import '../features/health/presentation/health_privacy_screen.dart';
import '../features/history/presentation/trash_screen.dart';
import '../features/insights/presentation/insights_screen.dart';
import '../features/library/presentation/library_screen.dart';
import '../features/notes/presentation/notebook_screen.dart';
import '../features/organization/presentation/collection_screen.dart';
import '../features/organization/presentation/tags_screen.dart';
import '../features/progress/presentation/exercise_progress_screen.dart';
import '../features/progress/presentation/progress_screen.dart';
import '../features/recovery/presentation/checkins_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/shell/presentation/app_shell.dart';
import '../features/templates/presentation/template_screen.dart';
import '../features/templates/presentation/templates_screen.dart';
import '../features/train/presentation/train_screen.dart';
import '../features/workout/presentation/workout_screen.dart';

/// Route paths in one place, so screens never build path strings by hand.
///
/// The four tabs are shell branches. Everything else is a full-screen route pushed above the
/// shell, so it can be opened from any tab (and from the active workout) the same way.
abstract final class Routes {
  static const train = '/train';
  static const history = '/history';
  static const progress = '/progress';
  static const library = '/library';

  static const workout = '/workout';
  static const session = '/session/:id';
  static String sessionPath(String id) => '/session/$id';
  static const trash = '/trash';

  static const exercise = '/exercise/:id';
  static String exercisePath(String id) => '/exercise/$id';
  static const exerciseNew = '/exercise-new';
  static const exerciseEdit = '/exercise/:id/edit';
  static String exerciseEditPath(String id) => '/exercise/$id/edit';
  static const exerciseProgress = '/exercise/:id/progress';
  static String exerciseProgressPath(String id) => '/exercise/$id/progress';

  static const equipment = '/equipment/:id';
  static String equipmentPath(String id) => '/equipment/$id';
  static const equipmentNew = '/equipment-new';

  static const templates = '/templates';
  static const template = '/template/:id';
  static String templatePath(String id) => '/template/$id';

  // Collections, tags and notes (Phase 4)
  static const collection = '/collection/:id';
  static String collectionPath(String id) => '/collection/$id';
  static const tags = '/tags';
  static const notes = '/notes';

  static const settings = '/settings';
  static const credits = '/settings/credits';

  // Body and recovery
  static const bodyTypes = '/body/types';
  static const bodyMeasurement = '/body/measurement/:typeId';
  static String bodyMeasurementPath(String typeId) => '/body/measurement/$typeId';
  static const bodyPhotos = '/body/photos';
  static const bodyPhoto = '/body/photo/:id';
  static String bodyPhotoPath(String id) => '/body/photo/$id';
  static const bodyCompare = '/body/compare';
  static const recovery = '/recovery';

  // Phase 5
  static const insights = '/insights';
  static const healthPrivacy = '/health/privacy';

  static const catalog = '/dev/catalog';
  static const workoutPreview = '/dev/workout-preview';
}

String _id(GoRouterState s) => s.pathParameters['id']!;

/// Opening a screen drops keyboard focus, so coming back doesn't re-open the keyboard over the
/// list you were reading (e.g. a search field in the library).
class _UnfocusOnPush extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute) FocusManager.instance.primaryFocus?.unfocus();
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: Routes.train,
    observers: [_UnfocusOnPush()],
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: Routes.train, builder: (_, _) => const TrainScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: Routes.history, builder: (_, _) => const HistoryScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: Routes.progress, builder: (_, _) => const ProgressScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: Routes.library, builder: (_, _) => const LibraryScreen())]),
        ],
      ),

      // Workout and history
      GoRoute(path: Routes.workout, builder: (_, _) => const WorkoutScreen()),
      GoRoute(path: Routes.session, builder: (_, s) => SessionScreen(sessionId: _id(s))),
      GoRoute(path: Routes.trash, builder: (_, _) => const TrashScreen()),

      // Library
      GoRoute(path: Routes.exerciseNew, builder: (_, s) => ExerciseFormScreen(initialName: s.extra as String?)),
      GoRoute(path: Routes.exerciseEdit, builder: (_, s) => ExerciseFormScreen(exerciseId: _id(s))),
      GoRoute(path: Routes.exerciseProgress, builder: (_, s) => ExerciseProgressScreen(exerciseId: _id(s))),
      GoRoute(path: Routes.exercise, builder: (_, s) => ExerciseDetailScreen(exerciseId: _id(s))),
      GoRoute(path: Routes.equipmentNew, builder: (_, s) => EquipmentScreen(linkExerciseId: s.extra as String?)),
      GoRoute(path: Routes.equipment, builder: (_, s) => EquipmentScreen(equipmentId: _id(s))),

      // Templates
      GoRoute(path: Routes.templates, builder: (_, _) => const TemplatesScreen()),
      GoRoute(path: Routes.template, builder: (_, s) => TemplateScreen(templateId: _id(s))),
      // Collections, tags and notes
      GoRoute(path: Routes.collection, builder: (_, s) => CollectionScreen(collectionId: _id(s))),
      GoRoute(path: Routes.tags, builder: (_, _) => const TagsScreen()),
      GoRoute(path: Routes.notes, builder: (_, _) => const NotebookScreen()),

      // Settings
      GoRoute(path: Routes.settings, builder: (_, _) => const SettingsScreen()),
      GoRoute(path: Routes.credits, builder: (_, _) => const CreditsScreen()),

      // Body and recovery
      GoRoute(path: Routes.bodyTypes, builder: (_, _) => const MeasurementTypesScreen()),
      GoRoute(path: Routes.bodyMeasurement, builder: (_, s) => MeasurementScreen(typeId: s.pathParameters['typeId']!)),
      GoRoute(path: Routes.bodyPhotos, builder: (_, _) => const PhotosScreen()),
      GoRoute(path: Routes.bodyPhoto, builder: (_, s) => PhotoScreen(photoId: _id(s))),
      GoRoute(path: Routes.bodyCompare, builder: (_, _) => const CompareScreen()),
      GoRoute(path: Routes.recovery, builder: (_, _) => const CheckinsScreen()),

      // Phase 5
      GoRoute(path: Routes.insights, builder: (_, _) => const InsightsScreen()),
      GoRoute(path: Routes.healthPrivacy, builder: (_, _) => const HealthPrivacyScreen()),

      // Developer tools: compiled into debug builds only.
      if (kDebugMode) ...[
        GoRoute(path: Routes.catalog, builder: (_, _) => const CatalogScreen()),
        GoRoute(path: Routes.workoutPreview, builder: (_, _) => const WorkoutPreviewScreen()),
      ],
    ],
  );
});
