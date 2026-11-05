import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/dev_catalog/presentation/catalog_screen.dart';
import '../features/dev_catalog/presentation/workout_preview_screen.dart';
import '../features/history/presentation/history_screen.dart';
import '../features/library/presentation/library_screen.dart';
import '../features/progress/presentation/progress_screen.dart';
import '../features/shell/presentation/app_shell.dart';
import '../features/train/presentation/train_screen.dart';

/// Route paths in one place, so screens never build path strings by hand.
abstract final class Routes {
  static const train = '/train';
  static const history = '/history';
  static const progress = '/progress';
  static const library = '/library';
  static const catalog = '/dev/catalog';
  static const workoutPreview = '/dev/workout-preview';
}

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: Routes.train,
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
      // Developer tools: compiled into debug builds only.
      if (kDebugMode) ...[
        GoRoute(path: Routes.catalog, builder: (_, _) => const CatalogScreen()),
        GoRoute(path: Routes.workoutPreview, builder: (_, _) => const WorkoutPreviewScreen()),
      ],
    ],
  );
});
