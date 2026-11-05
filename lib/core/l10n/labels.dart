import '../../features/exercises/domain/tracking_type.dart';
import '../../features/workout/domain/workout.dart';
import '../../l10n/generated/app_localizations.dart';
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
