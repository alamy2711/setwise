import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../equipment/domain/equipment.dart';
import '../domain/workout.dart';

final activeSessionProvider =
    StreamProvider<WorkoutSession?>((ref) => ref.watch(workoutRepositoryProvider).watchActive());

final sessionProvider = StreamProvider.family<WorkoutSession?, String>(
  (ref, id) => ref.watch(workoutRepositoryProvider).watchSession(id),
);

final sessionCategoriesProvider = StreamProvider.family<List<String>, String>(
  (ref, id) => ref.watch(workoutRepositoryProvider).watchSessionCategories(id),
);

final historyProvider = StreamProvider<List<SessionSummary>>((ref) => ref.watch(workoutRepositoryProvider).watchHistory());

final trashProvider = StreamProvider<List<SessionSummary>>((ref) => ref.watch(workoutRepositoryProvider).watchTrash());

/// Which "last time" to look up for one exercise entry.
class PreviousKey {
  const PreviousKey({required this.exerciseId, this.equipmentId, required this.sessionId, this.before});

  final String exerciseId;
  final String? equipmentId;

  /// The session being logged or edited; never its own "last time".
  final String sessionId;

  /// For a finished session being edited: only sessions before it count.
  final DateTime? before;

  @override
  bool operator ==(Object other) =>
      other is PreviousKey &&
      other.exerciseId == exerciseId &&
      other.equipmentId == equipmentId &&
      other.sessionId == sessionId &&
      other.before == before;

  @override
  int get hashCode => Object.hash(exerciseId, equipmentId, sessionId, before);
}

/// Last time's sets. Recomputed when the history changes (a session finished, edited or deleted).
final previousPerformanceProvider = FutureProvider.autoDispose.family<PreviousPerformance?, PreviousKey>((ref, key) {
  ref.watch(historyProvider);
  return ref.watch(workoutRepositoryProvider).previousPerformance(
        key.exerciseId,
        key.equipmentId,
        before: key.before,
        excludeSessionId: key.sessionId,
      );
});

final workoutEquipmentProvider = StreamProvider.family<EquipmentItem?, String>(
  (ref, id) => ref.watch(equipmentRepositoryProvider).watchEquipmentItem(id),
);

/// Machines linked to an exercise, with their setup notes.
final exerciseMachinesProvider = StreamProvider.family<List<LinkedEquipment>, String>(
  (ref, exerciseId) => ref.watch(equipmentRepositoryProvider).watchLinked(exerciseId),
);
