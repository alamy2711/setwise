/// What a set of this exercise records. Drives which fields the set ledger shows.
enum TrackingType {
  weightReps('weight_reps'),
  bodyweightReps('bodyweight_reps'),
  weightedBodyweight('weighted_bodyweight'),
  assistedBodyweight('assisted_bodyweight'),
  repsOnly('reps_only'),
  duration('duration'),
  weightDuration('weight_duration'),
  distanceDuration('distance_duration');

  const TrackingType(this.dbValue);

  final String dbValue;

  static TrackingType fromDb(String value) => values.firstWhere((t) => t.dbValue == value);

  /// Shows a load column. For bodyweight variants the load is the added weight (or the assistance).
  bool get usesLoad => switch (this) {
        weightReps || weightedBodyweight || assistedBodyweight || weightDuration => true,
        _ => false,
      };

  bool get usesReps => switch (this) {
        weightReps || bodyweightReps || weightedBodyweight || assistedBodyweight || repsOnly => true,
        _ => false,
      };

  bool get usesDuration => switch (this) {
        duration || weightDuration || distanceDuration => true,
        _ => false,
      };

  bool get usesDistance => this == distanceDuration;

  /// For assisted exercises a bigger load is easier, so "better" runs the other way.
  bool get lowerLoadIsBetter => this == assistedBodyweight;
}
