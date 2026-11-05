/// Estimated one-rep max (e1RM): the heaviest single a set suggests you could lift.
///
/// Only sets of [maxReps] reps or fewer are estimated: above that, both formulas drift too far
/// from a real single to be useful. A single is its own e1RM under both formulas.
enum E1rmFormula {
  /// weight × (1 + reps ÷ 30). The default.
  epley('epley'),

  /// weight × 36 ÷ (37 − reps).
  brzycki('brzycki');

  const E1rmFormula(this.dbValue);

  final String dbValue;

  /// Sets with more reps than this get no estimate.
  static const maxReps = 12;

  static E1rmFormula fromDb(Object? value) =>
      values.firstWhere((f) => f.dbValue == value, orElse: () => epley);

  /// The estimate in the load's own unit, or null when the set can't be estimated.
  double? estimate(double load, int reps) {
    if (load <= 0 || reps < 1 || reps > maxReps) return null;
    if (reps == 1) return load;
    return switch (this) {
      epley => load * (1 + reps / 30),
      brzycki => load * 36 / (37 - reps),
    };
  }

  /// The same estimate as a SQL expression over [kg] and [reps] columns, NULL when not estimable.
  /// Kept next to [estimate] so the two can't drift apart (tested for equality).
  String sql(String kg, String reps) {
    final formula = switch (this) {
      epley => '$kg * (1 + $reps / 30.0)',
      brzycki => '$kg * 36.0 / (37 - $reps)',
    };
    return '(CASE WHEN $kg > 0 AND $reps BETWEEN 1 AND $maxReps '
        'THEN CASE WHEN $reps = 1 THEN $kg ELSE $formula END END)';
  }
}
