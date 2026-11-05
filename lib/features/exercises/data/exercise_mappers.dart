import 'dart:convert';

import '../../../core/database/app_database.dart';
import '../domain/exercise.dart';
import '../domain/tracking_type.dart';

Exercise exerciseFromRow(ExerciseRow r, {List<String> primaryMuscleIds = const []}) => Exercise(
      id: r.id,
      source: r.source == 'custom' ? ExerciseSource.custom : ExerciseSource.bundled,
      name: r.name,
      customName: r.customName,
      categoryId: r.categoryId,
      equipmentKindId: r.equipmentKindId,
      trackingType: TrackingType.fromDb(r.trackingType),
      primaryMuscleIds: primaryMuscleIds,
      archived: r.archivedAt != null,
      defaultRestSeconds: r.defaultRestSeconds,
      variationOfId: r.variationOfId,
    );

List<String> instructionsFromJson(String? json) =>
    json == null ? const [] : (jsonDecode(json) as List).cast<String>();
