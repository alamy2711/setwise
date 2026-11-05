import 'package:collection/collection.dart';

import 'tracking_type.dart';

enum ExerciseSource { bundled, custom }

enum MuscleRole { primary, secondary }

class MuscleGroup {
  const MuscleGroup({required this.id, required this.name, required this.region});

  final String id;
  final String name;
  final String region;
}

class ExerciseCategory {
  const ExerciseCategory({required this.id, required this.name, required this.isCustom});

  final String id;
  final String name;
  final bool isCustom;
}

class EquipmentKind {
  const EquipmentKind({required this.id, required this.name, required this.defaultLoadMode});

  final String id;
  final String name;

  /// `external`, `bodyweight` or `none`.
  final String defaultLoadMode;
}

/// An exercise as the library lists it. Detail-only fields live in [ExerciseDetail].
class Exercise {
  const Exercise({
    required this.id,
    required this.source,
    required this.name,
    required this.customName,
    required this.categoryId,
    required this.equipmentKindId,
    required this.trackingType,
    required this.primaryMuscleIds,
    required this.archived,
    this.defaultRestSeconds,
    this.variationOfId,
  });

  final String id;
  final ExerciseSource source;

  /// The dataset's (or, for custom exercises, the user's) name.
  final String name;

  /// A rename by the user. Dataset updates never touch it.
  final String? customName;
  final String categoryId;
  final String? equipmentKindId;
  final TrackingType trackingType;
  final List<String> primaryMuscleIds;
  final bool archived;
  final int? defaultRestSeconds;
  final String? variationOfId;

  /// What the app shows.
  String get displayName => customName ?? name;
}

class ExerciseDetail {
  const ExerciseDetail({
    required this.exercise,
    required this.muscles,
    required this.aliases,
    required this.instructions,
    required this.licenseCode,
    required this.licenseAuthor,
    required this.variationOf,
    required this.variations,
    this.userAliases = const [],
  });

  final Exercise exercise;
  final Map<String, MuscleRole> muscles;

  /// Every alias, dataset and user, alphabetically.
  final List<String> aliases;

  /// The aliases the user added. The form edits only these; dataset aliases stay as shipped.
  final List<String> userAliases;
  final List<String> instructions;
  final String? licenseCode;
  final String? licenseAuthor;
  final Exercise? variationOf;
  final List<Exercise> variations;
}

/// Library filters. Empty sets mean "any".
class ExerciseQuery {
  const ExerciseQuery({
    this.text = '',
    this.muscleIds = const {},
    this.categoryIds = const {},
    this.equipmentKindIds = const {},
    this.tagIds = const {},
    this.includeArchived = false,
  });

  final String text;
  final Set<String> muscleIds;
  final Set<String> categoryIds;
  final Set<String> equipmentKindIds;

  /// Exercises with any of these tags.
  final Set<String> tagIds;
  final bool includeArchived;

  bool get hasFilters =>
      muscleIds.isNotEmpty || categoryIds.isNotEmpty || equipmentKindIds.isNotEmpty || tagIds.isNotEmpty;

  static const _sets = SetEquality<String>();

  @override
  bool operator ==(Object other) =>
      other is ExerciseQuery &&
      other.text == text &&
      other.includeArchived == includeArchived &&
      _sets.equals(other.muscleIds, muscleIds) &&
      _sets.equals(other.categoryIds, categoryIds) &&
      _sets.equals(other.equipmentKindIds, equipmentKindIds) &&
      _sets.equals(other.tagIds, tagIds);

  @override
  int get hashCode => Object.hash(
        text,
        includeArchived,
        _sets.hash(muscleIds),
        _sets.hash(categoryIds),
        _sets.hash(equipmentKindIds),
        _sets.hash(tagIds),
      );

  ExerciseQuery copyWith({
    String? text,
    Set<String>? muscleIds,
    Set<String>? categoryIds,
    Set<String>? equipmentKindIds,
    Set<String>? tagIds,
    bool? includeArchived,
  }) =>
      ExerciseQuery(
        text: text ?? this.text,
        muscleIds: muscleIds ?? this.muscleIds,
        categoryIds: categoryIds ?? this.categoryIds,
        equipmentKindIds: equipmentKindIds ?? this.equipmentKindIds,
        tagIds: tagIds ?? this.tagIds,
        includeArchived: includeArchived ?? this.includeArchived,
      );
}

/// Input for creating or editing a custom exercise (or renaming a bundled one).
class ExerciseDraft {
  const ExerciseDraft({
    required this.name,
    required this.categoryId,
    required this.equipmentKindId,
    required this.trackingType,
    this.primaryMuscleIds = const [],
    this.secondaryMuscleIds = const [],
    this.aliases = const [],
    this.variationOfId,
    this.defaultRestSeconds,
  });

  final String name;
  final String categoryId;
  final String? equipmentKindId;
  final TrackingType trackingType;
  final List<String> primaryMuscleIds;
  final List<String> secondaryMuscleIds;
  final List<String> aliases;
  final String? variationOfId;
  final int? defaultRestSeconds;
}

/// Reference lists for filters and forms.
class ExerciseTaxonomy {
  const ExerciseTaxonomy({required this.muscles, required this.categories, required this.equipmentKinds});

  final List<MuscleGroup> muscles;
  final List<ExerciseCategory> categories;
  final List<EquipmentKind> equipmentKinds;

  MuscleGroup? muscle(String id) => muscles.where((m) => m.id == id).firstOrNull;
  ExerciseCategory? category(String id) => categories.where((c) => c.id == id).firstOrNull;
  EquipmentKind? equipmentKind(String? id) => id == null ? null : equipmentKinds.where((k) => k.id == id).firstOrNull;
}
