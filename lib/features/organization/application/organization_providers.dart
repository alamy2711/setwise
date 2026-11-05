import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../exercises/application/exercise_providers.dart';
import '../../exercises/domain/exercise.dart';
import '../domain/organization.dart';

/// Collections in the user's order, with counts that leave out archived exercises.
final collectionsProvider =
    StreamProvider<List<ExerciseCollection>>((ref) => ref.watch(organizationRepositoryProvider).watchCollections());

final collectionProvider = StreamProvider.family<ExerciseCollection?, String>(
  (ref, id) => ref.watch(organizationRepositoryProvider).watchCollection(id),
);

/// A collection's exercise ids in the user's order (archived exercises included).
final collectionExerciseIdsProvider = StreamProvider.family<List<String>, String>(
  (ref, id) => ref.watch(organizationRepositoryProvider).watchCollectionExerciseIds(id),
);

/// Ids of the collections an exercise is in.
final collectionsOfProvider = StreamProvider.family<Set<String>, String>(
  (ref, exerciseId) => ref.watch(organizationRepositoryProvider).watchCollectionsOf(exerciseId),
);

/// Every tag, alphabetically, with how many exercises carry it.
final tagsProvider = StreamProvider<List<ExerciseTag>>((ref) => ref.watch(organizationRepositoryProvider).watchTags());

final tagsOfProvider = StreamProvider.family<List<ExerciseTag>, String>(
  (ref, exerciseId) => ref.watch(organizationRepositoryProvider).watchTagsOf(exerciseId),
);

/// Usage over all finished workouts, for the library's "recently used" and "most used" orders.
final allTimeUsageProvider =
    StreamProvider<List<ExerciseUsage>>((ref) => ref.watch(organizationRepositoryProvider).watchAllTimeUsage());

/// The library's chosen order (the `library.sort` setting).
final librarySortProvider =
    Provider<ExerciseSort>((ref) => ref.watch(settingsProvider).value?.librarySort ?? ExerciseSort.name);

/// The library's list for [query], in the chosen order. A search keeps its relevance ranking, so
/// the order applies only while the search text is empty. Usage is read only when an order
/// needs it; until it arrives the list stays in name order.
final libraryExercisesProvider = Provider.family<AsyncValue<List<Exercise>>, ExerciseQuery>((ref, query) {
  final list = ref.watch(exercisesProvider(query));
  final sort = ref.watch(librarySortProvider);
  if (sort == ExerciseSort.name || query.text.trim().isNotEmpty) return list;
  final usage = ref.watch(allTimeUsageProvider).value ?? const <ExerciseUsage>[];
  return list.whenData((items) => sortExercises(items, sort, usage));
});
