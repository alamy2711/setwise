import 'workout.dart';

abstract interface class WorkoutRepository {
  // Sessions
  Stream<WorkoutSession?> watchActive();
  Future<WorkoutSession?> getActive();
  Stream<WorkoutSession?> watchSession(String id);
  Future<WorkoutSession?> getSession(String id);

  /// Starts an empty workout. Throws [ActiveSessionExists] if one is in progress.
  Future<String> startSession({String? title, String? gymId});

  /// Ends the session. Sets that are not ticked and hold no values are removed, as are exercises
  /// left with no sets: they carry no data. Ticked sets and unticked sets with values are kept.
  Future<void> finishSession(String id);

  /// Discards an active workout: deleted outright when no set was ticked, otherwise moved to the
  /// trash so nothing logged is lost (D8).
  Future<void> discardActive(String id);

  Future<void> updateSessionInfo(String id, {String? title, String? notes, DateTime? startedAt, DateTime? endedAt});

  Future<void> setRestTimer(String sessionId, {required DateTime endsAt, required Duration total});
  Future<void> clearRestTimer(String sessionId);

  // Exercises in a session
  /// Adds an exercise at the end. Creates as many empty sets, with the same set types, as last
  /// time on this machine, or one working set if there is no history.
  Future<String> addExercise(String sessionId, String exerciseId, {String? equipmentId});
  Future<void> changeEquipment(String sessionExerciseId, String? equipmentId);
  Future<void> moveExercise(String sessionExerciseId, int newIndex);
  Future<SessionExercise> removeExercise(String sessionExerciseId);
  Future<void> restoreExercise(SessionExercise snapshot);

  /// Groups this exercise with the next one in a superset (or joins the next one's superset).
  Future<void> supersetWithNext(String sessionExerciseId);
  Future<void> leaveSuperset(String sessionExerciseId);
  Future<void> setExerciseRest(String sessionExerciseId, int? seconds);
  Future<void> setExerciseNotes(String sessionExerciseId, String? notes);

  /// Fills this exercise's sets with last time's values (not ticked), adding sets as needed.
  Future<void> copyPrevious(String sessionExerciseId, PreviousPerformance previous);

  // Sets
  Future<String> addSet(String sessionExerciseId, {SetType type = SetType.working});
  Future<String> duplicateSet(String setId);
  Future<void> updateSet(String setId, SetPatch patch);

  /// Ticks a set, writing [patch] first (used to accept last time's values in one tap).
  Future<void> completeSet(String setId, {SetPatch? patch});
  Future<void> uncompleteSet(String setId);
  Future<WorkoutSet> removeSet(String setId);
  Future<void> restoreSet(WorkoutSet snapshot);

  // Previous performance
  /// See [PreviousPerformance]. Only sessions that started before [before] count, so editing an
  /// old workout compares it with the one before it. [excludeSessionId] skips the session itself.
  Future<PreviousPerformance?> previousPerformance(
    String exerciseId,
    String? equipmentId, {
    DateTime? before,
    String? excludeSessionId,
  });

  // History
  Stream<List<SessionSummary>> watchHistory();
  Stream<List<SessionSummary>> watchTrash();
  Future<void> moveToTrash(String sessionId);
  Future<void> restoreFromTrash(String sessionId);
  Future<void> deletePermanently(String sessionId);

  /// Deletes trashed sessions older than [olderThan] (30 days by default). Returns how many.
  Future<int> purgeTrash({Duration olderThan = const Duration(days: 30)});
}
