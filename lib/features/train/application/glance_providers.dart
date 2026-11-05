import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../exercises/application/exercise_providers.dart';
import '../../exercises/domain/exercise.dart';
import '../../exercises/presentation/exercise_thumb.dart' show categoryMuscles;
import '../../workout/application/workout_providers.dart';
import '../../workout/domain/workout.dart';
import '../../workout/presentation/workout_format.dart' show sessionLocalStart;
import '../data/drift_glance_repository.dart';
import '../domain/glance.dart';

final glanceRepositoryProvider =
    Provider<GlanceRepository>((ref) => DriftGlanceRepository(ref.watch(appDatabaseProvider)));

/// Changes only when finished workouts change (D14).
final glanceVersionProvider =
    StreamProvider<String>((ref) => ref.watch(glanceRepositoryProvider).watchFinishedVersion());

/// Every exercise by id, archived ones too, for drawing thumbnails of plans and logs.
final exercisesByIdProvider = Provider<Map<String, Exercise>>((ref) {
  final all = ref.watch(exercisesProvider(const ExerciseQuery(includeArchived: true))).value ?? const [];
  return {for (final e in all) e.id: e};
});

/// One workout's muscles as a 0..1 heat, by completed work sets.
final sessionHeatProvider = FutureProvider.autoDispose.family<Map<String, double>, String>((ref, sessionId) async {
  await ref.watch(glanceVersionProvider.future);
  final exercises = await ref.watch(glanceRepositoryProvider).sessionExercises(sessionId);
  return muscleHeat(muscleSets(exercises, fallback: categoryMuscles));
});

/// Every template's exercises with planned set counts, keyed by template id.
final templateExercisesProvider = StreamProvider<Map<String, List<WorkedExercise>>>(
  (ref) => ref.watch(glanceRepositoryProvider).watchTemplateExercises(),
);

/// Finished workouts by the local day they started on (midnight), newest day first.
final trainingDaysProvider = Provider<Map<DateTime, List<SessionSummary>>>((ref) {
  final history = ref.watch(historyProvider).value ?? const [];
  final out = <DateTime, List<SessionSummary>>{};
  for (final s in history) {
    final local = sessionLocalStart(s.startedAt, s.utcOffsetMinutes);
    out.putIfAbsent(DateTime(local.year, local.month, local.day), () => []).add(s);
  }
  return out;
});

/// The Monday-first week holding [day], as seven midnights.
List<DateTime> weekOf(DateTime day, {int firstWeekday = DateTime.monday}) {
  final d = DateTime(day.year, day.month, day.day);
  final back = (d.weekday - firstWeekday + 7) % 7;
  return [for (var i = 0; i < 7; i++) DateTime(d.year, d.month, d.day - back + i)];
}
