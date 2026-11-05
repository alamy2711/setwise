import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/units/load.dart';
import '../../../core/units/number_format.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../equipment/application/equipment_providers.dart';
import '../../exercises/domain/tracking_type.dart';
import '../../settings/domain/settings.dart';
import '../application/workout_actions.dart';
import '../domain/ledger.dart';
import '../domain/workout.dart';
import 'workout_format.dart';
import 'workout_sheets.dart';

// Reading and editing one set, shared by the focus page (active workout) and the exercise card
// (a finished workout). Every edit is written at once (D7); the screens re-render from the stream.

/// The unit an entry logs in and the machine's step (its own increment, else the setting's).
({LoadUnit unit, double step}) entryLoadStep(WidgetRef ref, SessionExercise entry) {
  final equipment = entry.equipmentId == null ? null : ref.watch(equipmentItemProvider(entry.equipmentId!)).value;
  final settings = ref.watch(settingsProvider).value ?? const Settings();
  final unit = equipment?.loadUnit ?? settings.defaultUnit;
  return (unit: unit, step: equipment?.increment ?? settings.incrementFor(unit));
}

/// "1", "2"… for working sets, a letter for the others. [working] is the working set's number.
String setBadge(SetType type, int working, AppLocalizations l) => switch (type) {
      SetType.warmup => l.setBadgeWarmup,
      SetType.drop => l.setBadgeDrop,
      SetType.failure => l.setBadgeFailure,
      SetType.backoff => l.setBadgeBackoff,
      SetType.working => '$working',
    };

/// Badges for [sets] in order, numbering the working sets.
List<String> setBadges(List<WorkoutSet> sets, AppLocalizations l) {
  var working = 0;
  return [for (final s in sets) setBadge(s.setType, s.setType == SetType.working ? ++working : 0, l)];
}

String _signed(double v) => '${v > 0 ? '+' : '−'}${formatLogNumber(v.abs())}';

SwSetValue? ledgerLoadValue(LedgerRow row, TrackingType type) {
  final value = row.load;
  if (value == null) return null;
  if (row.set.load == null) return SwSetValue(text: formatLogNumber(value.value), isSuggestion: true);
  final d = loadDelta(row.set.load, row.previous?.load, lowerIsBetter: type.lowerLoadIsBetter);
  return SwSetValue(
    text: formatLogNumber(value.value),
    delta: d == null ? null : _signed(d.amount),
    deltaIsBetter: d?.isBetter,
  );
}

SwSetValue? ledgerRepsValue(LedgerRow row) {
  final value = row.reps;
  if (value == null) return null;
  if (row.set.reps == null) return SwSetValue(text: '$value', isSuggestion: true);
  final d = countDelta(row.set.reps, row.previous?.reps);
  return SwSetValue(text: '$value', delta: d == null ? null : _signed(d.amount), deltaIsBetter: d?.isBetter);
}

SwSetValue? ledgerTimeValue(LedgerRow row) {
  final value = row.duration;
  if (value == null) return null;
  if (row.set.duration == null) return SwSetValue(text: formatClock(value), isSuggestion: true);
  final d = countDelta(row.set.duration?.inSeconds, row.previous?.duration?.inSeconds);
  return SwSetValue(
    text: formatClock(value),
    delta: d == null ? null : '${d.amount > 0 ? '+' : '−'}${formatClock(Duration(seconds: d.amount.abs().round()))}',
    deltaIsBetter: d?.isBetter,
  );
}

SwSetValue? ledgerDistanceValue(LedgerRow row) {
  final value = row.distanceM;
  if (value == null) return null;
  if (row.set.distanceM == null) return SwSetValue(text: formatKm(value), isSuggestion: true);
  final d = countDelta(row.set.distanceM, row.previous?.distanceM);
  return SwSetValue(
    text: formatKm(value),
    delta: d == null ? null : _signed(d.amount / 1000),
    deltaIsBetter: d?.isBetter,
  );
}

SwNumberPadLabels numberPadLabels(AppLocalizations l) => SwNumberPadLabels(
      done: l.actionDone,
      backspace: l.actionBackspace,
      decrease: l.actionDecrease,
      increase: l.actionIncrease,
    );

/// Ticks or unticks [row]'s set. Ticking accepts suggested values and may start rest.
Future<void> toggleSet(
  BuildContext context,
  WidgetRef ref,
  WorkoutSession session,
  SessionExercise entry,
  LedgerRow row,
) async {
  if (row.set.completed) {
    await ref.read(workoutRepositoryProvider).uncompleteSet(row.set.id);
    return;
  }
  await ref.read(workoutActionsProvider).completeSet(
        session: session,
        entry: entry,
        row: row,
        text: restNotificationText(AppLocalizations.of(context)),
      );
}

/// Writes last time's values into the set (one tap on the ghost values).
Future<void> copyPreviousSet(WidgetRef ref, LedgerRow row) {
  final p = row.previous!;
  return ref.read(workoutRepositoryProvider).updateSet(
        row.set.id,
        SetPatch(load: p.load, reps: p.reps, duration: p.duration, distanceM: p.distanceM),
      );
}

Future<void> editLoad(
  BuildContext context,
  WidgetRef ref,
  SessionExercise entry,
  LedgerRow row,
  LoadUnit unit,
  double step,
) async {
  final l = AppLocalizations.of(context);
  final setUnit = row.load?.unit ?? unit;
  final v = await showSwNumberPad(
    context: context,
    title: '${entry.exerciseName}, ${setUnit.label(l)}',
    initial: row.load?.value,
    unit: setUnit.label(l),
    step: setUnit == unit ? step : (setUnit == LoadUnit.level ? 1 : 2.5),
    allowDecimal: setUnit != LoadUnit.level,
    max: 2000,
    labels: numberPadLabels(l),
  );
  if (v == null) return;
  await ref.read(workoutRepositoryProvider).updateSet(row.set.id, SetPatch(load: Load(v, setUnit)));
}

Future<void> editReps(BuildContext context, WidgetRef ref, SessionExercise entry, LedgerRow row) async {
  final l = AppLocalizations.of(context);
  final v = await showSwNumberPad(
    context: context,
    title: '${entry.exerciseName}, ${l.repsLabel.toLowerCase()}',
    initial: row.reps?.toDouble(),
    allowDecimal: false,
    max: 999,
    labels: numberPadLabels(l),
  );
  if (v == null) return;
  await ref.read(workoutRepositoryProvider).updateSet(row.set.id, SetPatch(reps: v.round()));
}

Future<void> editTime(BuildContext context, WidgetRef ref, SessionExercise entry, LedgerRow row) async {
  final l = AppLocalizations.of(context);
  final v = await showSwNumberPad(
    context: context,
    title: l.timeSecondsTitle(entry.exerciseName),
    initial: row.duration?.inSeconds.toDouble(),
    unit: l.unitSeconds,
    step: 5,
    allowDecimal: false,
    max: 86400,
    labels: numberPadLabels(l),
  );
  if (v == null) return;
  await ref.read(workoutRepositoryProvider).updateSet(row.set.id, SetPatch(duration: Duration(seconds: v.round())));
}

Future<void> editDistance(BuildContext context, WidgetRef ref, SessionExercise entry, LedgerRow row) async {
  final l = AppLocalizations.of(context);
  final v = await showSwNumberPad(
    context: context,
    title: '${entry.exerciseName}, ${l.unitKm}',
    initial: row.distanceM == null ? null : row.distanceM! / 1000,
    unit: l.unitKm,
    step: 0.1,
    max: 1000,
    labels: numberPadLabels(l),
  );
  if (v == null) return;
  await ref.read(workoutRepositoryProvider).updateSet(row.set.id, SetPatch(distanceM: v * 1000));
}
