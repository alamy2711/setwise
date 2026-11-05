import '../../../core/units/load.dart';
import 'workout.dart';

/// Today's set as the ledger shows it: what was entered, what is suggested, and last time's
/// counterpart to compare with (DESIGN.md, "The set ledger").
class LedgerRow {
  const LedgerRow({
    required this.set,
    required this.previous,
    this.suggestedLoad,
    this.suggestedReps,
    this.suggestedDuration,
    this.suggestedDistanceM,
  });

  final WorkoutSet set;

  /// Last time's matching set (same set type, same ordinal), if any.
  final WorkoutSet? previous;

  final Load? suggestedLoad;
  final int? suggestedReps;
  final Duration? suggestedDuration;
  final double? suggestedDistanceM;

  Load? get load => set.load ?? suggestedLoad;
  int? get reps => set.reps ?? suggestedReps;
  Duration? get duration => set.duration ?? suggestedDuration;
  double? get distanceM => set.distanceM ?? suggestedDistanceM;

  /// The patch that turns suggestions into entered values: what one tap on "done" saves.
  SetPatch acceptPatch() => SetPatch(
        load: set.load == null ? suggestedLoad : null,
        reps: set.reps == null ? suggestedReps : null,
        duration: set.duration == null ? suggestedDuration : null,
        distanceM: set.distanceM == null ? suggestedDistanceM : null,
      );
}

/// Builds ledger rows for [sets]. Each set is suggested last time's counterpart; a set with no
/// counterpart (an extra set today) is suggested the values of the set above it.
List<LedgerRow> buildLedger(List<WorkoutSet> sets, PreviousPerformance? previous) {
  final rows = <LedgerRow>[];
  for (var i = 0; i < sets.length; i++) {
    final s = sets[i];
    final prev = previous?.counterpart(sets, i);
    final above = rows.isEmpty ? null : rows.last;
    rows.add(LedgerRow(
      set: s,
      previous: prev,
      suggestedLoad: prev?.load ?? above?.load,
      suggestedReps: prev?.reps ?? above?.reps,
      suggestedDuration: prev?.duration ?? above?.duration,
      suggestedDistanceM: prev?.distanceM ?? above?.distanceM,
    ));
  }
  return rows;
}

/// A change against last time, ready to show: "+2.5", "−1".
class Delta {
  const Delta(this.amount, {required this.isBetter});

  final double amount;
  final bool isBetter;
}

/// Load difference between today's entered load and last time's. Mass loads in different units
/// are compared in today's unit; `level` loads compare only with `level`.
Delta? loadDelta(Load? today, Load? last, {bool lowerIsBetter = false}) {
  if (today == null || last == null) return null;
  if (today.unit.isMass != last.unit.isMass) return null;
  final lastValue = last.convertTo(today.unit).value;
  final diff = double.parse((today.value - lastValue).toStringAsFixed(2));
  if (diff == 0) return null;
  return Delta(diff, isBetter: lowerIsBetter ? diff < 0 : diff > 0);
}

Delta? countDelta(num? today, num? last, {bool lowerIsBetter = false}) {
  if (today == null || last == null || today == last) return null;
  final diff = (today - last).toDouble();
  return Delta(diff, isBetter: lowerIsBetter ? diff < 0 : diff > 0);
}
