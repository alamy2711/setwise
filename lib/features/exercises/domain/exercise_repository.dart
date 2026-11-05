import 'exercise.dart';

/// Exercise library storage. Implemented over Drift in `data/`.
abstract interface class ExerciseRepository {
  Stream<ExerciseTaxonomy> watchTaxonomy();

  /// Exercises matching [query], ordered by display name.
  Stream<List<Exercise>> watchExercises(ExerciseQuery query);

  Future<Exercise?> getExercise(String id);

  Stream<ExerciseDetail?> watchDetail(String id);

  /// Creates a custom exercise and returns its id.
  Future<String> createCustom(ExerciseDraft draft);

  /// Edits a custom exercise fully. For a bundled exercise only the custom name, aliases the user
  /// added, variation link and rest default change; dataset-owned fields stay as shipped.
  Future<void> update(String id, ExerciseDraft draft);

  Future<void> setArchived(String id, {required bool archived});

  /// Deletes a custom exercise that no workout or template references, with its notes. Returns
  /// false (and deletes nothing) otherwise: such exercises can only be archived (D5, D15).
  Future<bool> deleteIfUnused(String id);
}
