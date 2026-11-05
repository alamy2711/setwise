import '../../features/body/domain/body.dart';
import '../../features/exercises/domain/tracking_type.dart';
import '../../features/recovery/domain/recovery.dart';
import '../../features/workout/domain/workout.dart';
import '../../l10n/generated/app_localizations.dart';
import '../database/seed/builtin_rows.dart';
import '../units/load.dart';

/// User-facing names for domain enums. Domain code stays free of l10n.
extension TrackingTypeLabel on TrackingType {
  String label(AppLocalizations l) => switch (this) {
        TrackingType.weightReps => l.trackingWeightReps,
        TrackingType.bodyweightReps => l.trackingBodyweightReps,
        TrackingType.weightedBodyweight => l.trackingWeightedBodyweight,
        TrackingType.assistedBodyweight => l.trackingAssistedBodyweight,
        TrackingType.repsOnly => l.trackingRepsOnly,
        TrackingType.duration => l.trackingDuration,
        TrackingType.weightDuration => l.trackingWeightDuration,
        TrackingType.distanceDuration => l.trackingDistanceDuration,
      };
}

extension SetTypeLabel on SetType {
  String label(AppLocalizations l) => switch (this) {
        SetType.warmup => l.setTypeWarmup,
        SetType.working => l.setTypeWorking,
        SetType.drop => l.setTypeDrop,
        SetType.failure => l.setTypeFailure,
        SetType.backoff => l.setTypeBackoff,
      };
}

extension LoadUnitLabel on LoadUnit {
  /// Short unit after a number: "kg", "lb", "level".
  String label(AppLocalizations l) => switch (this) {
        LoadUnit.kg => l.unitKg,
        LoadUnit.lb => l.unitLb,
        LoadUnit.level => l.unitLevel,
      };
}

// Body and recovery (Phase 4)

extension MeasurementTypeLabel on MeasurementType {
  /// Built-in types are named in the user's language (D19) until the user renames them; custom
  /// types show their stored name.
  String label(AppLocalizations l) {
    final builtin = builtinMeasurementTypes.where((b) => b.id == id).firstOrNull;
    if (isCustom || builtin == null || builtin.name != name) return name;
    return switch (id) {
      'body_weight' => l.bodyTypeBodyWeight,
      'body_fat' => l.bodyTypeBodyFat,
      'waist' => l.bodyTypeWaist,
      'chest' => l.bodyTypeChest,
      'hips' => l.bodyTypeHips,
      'arms' => l.bodyTypeArms,
      'thighs' => l.bodyTypeThighs,
      _ => name,
    };
  }
}

extension MeasurementKindLabel on MeasurementKind {
  String label(AppLocalizations l) => switch (this) {
        MeasurementKind.mass => l.bodyKindMass,
        MeasurementKind.length => l.bodyKindLength,
        MeasurementKind.percent => l.bodyKindPercent,
      };
}

extension PhotoPoseLabel on PhotoPose {
  String label(AppLocalizations l) => switch (this) {
        PhotoPose.front => l.photoPoseFront,
        PhotoPose.side => l.photoPoseSide,
        PhotoPose.back => l.photoPoseBack,
        PhotoPose.other => l.photoPoseOther,
      };
}

extension SorenessLevelLabel on SorenessLevel {
  /// "a little", "sore", "very sore": read after a muscle's name.
  String label(AppLocalizations l) => switch (this) {
        SorenessLevel.mild => l.checkinSoreMild,
        SorenessLevel.sore => l.checkinSoreSore,
        SorenessLevel.verySore => l.checkinSoreVery,
      };
}
