import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../organization/domain/organization.dart';
import '../domain/exercise.dart';

final exerciseTaxonomyProvider =
    StreamProvider<ExerciseTaxonomy>((ref) => ref.watch(exerciseRepositoryProvider).watchTaxonomy());

/// Exercises matching a query. [ExerciseQuery] has value equality, so equal queries share a stream.
final exercisesProvider = StreamProvider.family<List<Exercise>, ExerciseQuery>(
  (ref, query) => ref.watch(exerciseRepositoryProvider).watchExercises(query),
);

final exerciseDetailProvider = StreamProvider.family<ExerciseDetail?, String>(
  (ref, id) => ref.watch(exerciseRepositoryProvider).watchDetail(id),
);

final favoriteIdsProvider =
    StreamProvider<Set<String>>((ref) => ref.watch(organizationRepositoryProvider).watchFavoriteIds());

final pinnedIdsProvider =
    StreamProvider<List<String>>((ref) => ref.watch(organizationRepositoryProvider).watchPinnedIds());

final exerciseUsageProvider =
    StreamProvider<List<ExerciseUsage>>((ref) => ref.watch(organizationRepositoryProvider).watchUsage());
