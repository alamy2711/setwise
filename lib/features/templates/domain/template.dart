import '../../../core/units/load.dart';
import '../../exercises/domain/tracking_type.dart';
import '../../workout/domain/workout.dart';

class TemplateFolder {
  const TemplateFolder({required this.id, required this.name, required this.sortKey});

  final String id;
  final String name;
  final String sortKey;
}

/// A planned set. Every target is optional; a set without targets is filled from last time while
/// logging, like any other set.
class TemplateSet {
  const TemplateSet({
    required this.id,
    required this.templateExerciseId,
    required this.sortKey,
    required this.setType,
    this.targetLoad,
    this.targetReps,
    this.targetDuration,
    this.targetDistanceM,
  });

  final String id;
  final String templateExerciseId;
  final String sortKey;
  final SetType setType;
  final Load? targetLoad;
  final int? targetReps;
  final Duration? targetDuration;
  final double? targetDistanceM;

  bool get hasTargets => targetLoad != null || targetReps != null || targetDuration != null || targetDistanceM != null;
}

/// An exercise in a template. Names are read live: a template is a plan, not history, so a rename
/// shows up in it (unlike a logged workout, D5).
class TemplateExercise {
  const TemplateExercise({
    required this.id,
    required this.templateId,
    required this.exerciseId,
    required this.exerciseName,
    required this.trackingType,
    required this.exerciseArchived,
    required this.sortKey,
    required this.sets,
    this.equipmentId,
    this.equipmentName,
    this.supersetKey,
    this.restSeconds,
    this.notes,
  });

  final String id;
  final String templateId;
  final String exerciseId;
  final String exerciseName;
  final TrackingType trackingType;
  final bool exerciseArchived;
  final String? equipmentId;
  final String? equipmentName;
  final String sortKey;
  final String? supersetKey;
  final int? restSeconds;
  final String? notes;
  final List<TemplateSet> sets;
}

class WorkoutTemplate {
  const WorkoutTemplate({
    required this.id,
    required this.name,
    required this.sortKey,
    required this.exercises,
    this.folderId,
    this.notes,
    this.archivedAt,
  });

  final String id;
  final String? folderId;
  final String name;
  final String? notes;
  final String sortKey;
  final DateTime? archivedAt;
  final List<TemplateExercise> exercises;

  bool get archived => archivedAt != null;
  int get setCount => exercises.fold(0, (n, e) => n + e.sets.length);
}

/// One row of the templates list.
class TemplateSummary {
  const TemplateSummary({
    required this.id,
    required this.name,
    required this.sortKey,
    required this.exerciseNames,
    required this.setCount,
    required this.timesUsed,
    this.folderId,
    this.notes,
    this.archived = false,
    this.lastUsedAt,
  });

  final String id;
  final String? folderId;
  final String name;
  final String? notes;
  final String sortKey;
  final bool archived;
  final List<String> exerciseNames;
  final int setCount;

  /// Workouts started from it (finished and in progress, not in the trash).
  final int timesUsed;
  final DateTime? lastUsedAt;
}

/// Partial update of a template set. Null fields are left unchanged; `clear*` sets NULL.
class TemplateSetPatch {
  const TemplateSetPatch({
    this.setType,
    this.targetLoad,
    this.clearLoad = false,
    this.targetReps,
    this.clearReps = false,
    this.targetDuration,
    this.clearDuration = false,
    this.targetDistanceM,
    this.clearDistance = false,
  });

  final SetType? setType;
  final Load? targetLoad;
  final bool clearLoad;
  final int? targetReps;
  final bool clearReps;
  final Duration? targetDuration;
  final bool clearDuration;
  final double? targetDistanceM;
  final bool clearDistance;
}

abstract interface class TemplateRepository {
  // Folders, in the user's order.
  Stream<List<TemplateFolder>> watchFolders();
  Future<String> createFolder(String name);
  Future<void> renameFolder(String id, String name);

  /// Deletes the folder. Its templates stay, outside any folder.
  Future<void> deleteFolder(String id);
  Future<void> moveFolder(String id, int newIndex);

  // Templates
  /// Templates in the user's order: by folder order, then by their order inside the folder.
  /// Templates outside any folder come first.
  Stream<List<TemplateSummary>> watchTemplates({bool includeArchived = false});
  Stream<WorkoutTemplate?> watchTemplate(String id);
  Future<WorkoutTemplate?> getTemplate(String id);

  Future<String> createTemplate({required String name, String? folderId});
  Future<void> updateTemplateInfo(String id, {String? name, String? notes});

  /// Moves the template into [folderId] (null: no folder), at the end of it.
  Future<void> setFolder(String id, String? folderId);

  /// Moves the template to [newIndex] among the templates of its folder.
  Future<void> moveTemplate(String id, int newIndex);
  Future<String> duplicate(String id, {required String name});
  Future<void> setArchived(String id, {required bool archived});

  /// Deletes the template. Workouts started from it keep everything and just lose the link.
  Future<void> deleteTemplate(String id);

  // Exercises in a template
  /// Adds an exercise at the end with [sets] working sets.
  Future<String> addExercise(String templateId, String exerciseId, {String? equipmentId, int sets = 3});
  Future<void> removeExercise(String templateExerciseId);
  Future<void> moveExercise(String templateExerciseId, int newIndex);
  Future<void> changeEquipment(String templateExerciseId, String? equipmentId);
  Future<void> setExerciseRest(String templateExerciseId, int? seconds);
  Future<void> setExerciseNotes(String templateExerciseId, String? notes);
  Future<void> supersetWithNext(String templateExerciseId);
  Future<void> leaveSuperset(String templateExerciseId);

  // Sets
  Future<String> addSet(String templateExerciseId, {SetType type = SetType.working});
  Future<void> updateSet(String setId, TemplateSetPatch patch);
  Future<void> removeSet(String setId);

  // Between templates and workouts
  /// Copies a workout into a new template: exercises, machines, order, supersets, rest and set
  /// types. Today's values become targets only with [includeValues]. Sets that were not ticked
  /// count too, so a planned workout can be saved before it is done.
  Future<String> saveSessionAsTemplate(
    String sessionId, {
    required String name,
    String? folderId,
    bool includeValues = false,
  });

  /// Starts a workout from the template in one transaction and returns its id. Sets get the
  /// template's set types; targets become entered values that still need a tick. Throws
  /// [ActiveSessionExists] when a workout is in progress (D12).
  Future<String> startWorkout(String templateId);
}
