import 'package:intl/intl.dart';

import '../../../core/l10n/labels.dart';
import '../../../core/units/load.dart';
import '../../../core/units/number_format.dart';
import '../../exercises/domain/exercise.dart';
import '../../exercises/domain/tracking_type.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/ledger.dart';
import '../domain/workout.dart';

/// 90 s → "1:30", 3725 s → "1:02:05".
String formatClock(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes % 60;
  final s = (d.inSeconds % 60).toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$s' : '$m:$s';
}

String formatKm(double meters) => formatLogNumber(meters / 1000, maxDecimals: 2);

/// A set in logbook notation for the "last time" column: "60 × 8", "100 lb × 5", "1:30",
/// "2.4 km · 12:00". The unit is written only when it differs from the column's [columnUnit].
String formatSetNotation(WorkoutSet s, TrackingType type, AppLocalizations l, {LoadUnit? columnUnit}) {
  String load(Load x) => x.unit == columnUnit ? formatLogNumber(x.value) : '${formatLogNumber(x.value)} ${x.unit.label(l)}';
  final parts = <String>[];
  switch (type) {
    case TrackingType.weightReps || TrackingType.weightedBodyweight || TrackingType.assistedBodyweight:
      if (s.load != null && s.reps != null) return '${load(s.load!)} × ${s.reps}';
      if (s.load != null) parts.add(load(s.load!));
      if (s.reps != null) parts.add('× ${s.reps}');
    case TrackingType.bodyweightReps || TrackingType.repsOnly:
      if (s.reps != null) parts.add('${s.reps}');
    case TrackingType.duration:
      if (s.duration != null) parts.add(formatClock(s.duration!));
    case TrackingType.weightDuration:
      if (s.load != null) parts.add(load(s.load!));
      if (s.duration != null) parts.add(formatClock(s.duration!));
    case TrackingType.distanceDuration:
      if (s.distanceM != null) parts.add('${formatKm(s.distanceM!)} ${l.unitKm}');
      if (s.duration != null) parts.add(formatClock(s.duration!));
  }
  return parts.isEmpty ? '–' : parts.join(type == TrackingType.weightDuration ? ' × ' : ' · ');
}

/// The ledger's two value columns for a tracking type: (first column shown?, second is time?).
({bool showLoad, bool firstIsDistance, bool secondIsTime}) ledgerColumns(TrackingType t) => (
      showLoad: t.usesLoad || t.usesDistance,
      firstIsDistance: t.usesDistance,
      secondIsTime: t.usesDuration,
    );

/// A spoken summary of a ledger row for screen readers.
String ledgerSemantics(LedgerRow row, String badge, TrackingType type, AppLocalizations l, LoadUnit? unit) {
  final last = row.previous == null ? l.semanticsNone : formatSetNotation(row.previous!, type, l, columnUnit: null);
  final todaySet = WorkoutSet(
    id: row.set.id,
    sessionExerciseId: row.set.sessionExerciseId,
    sortKey: row.set.sortKey,
    setType: row.set.setType,
    load: row.load,
    reps: row.reps,
    duration: row.duration,
    distanceM: row.distanceM,
  );
  final today = formatSetNotation(todaySet, type, l, columnUnit: null);
  return l.setSemantic(badge, last, today, row.set.completed ? l.semanticsDone : l.semanticsNotDone);
}

/// "Chest and back", or the user's own title.
String sessionTitle(String? title, List<String> categoryIds, ExerciseTaxonomy? taxonomy, AppLocalizations l) {
  if (title != null && title.trim().isNotEmpty) return title;
  final names = [
    for (final id in categoryIds.take(3)) taxonomy?.category(id)?.name ?? id,
  ];
  String lower(String s) => s.isEmpty ? s : s[0].toLowerCase() + s.substring(1);
  return switch (names.length) {
    0 => l.workoutTitleFallback,
    1 => names[0],
    2 => l.workoutTitleTwo(names[0], lower(names[1])),
    _ => l.workoutTitleThree(names[0], lower(names[1]), lower(names[2])),
  };
}

/// "Today", "Yesterday", or "Tue 3 Mar" (with the year when it isn't this year).
String formatDay(DateTime day, DateTime now, AppLocalizations l) {
  final d = DateTime(day.year, day.month, day.day);
  final today = DateTime(now.year, now.month, now.day);
  final diff = today.difference(d).inDays;
  if (diff == 0) return l.historyToday;
  if (diff == 1) return l.historyYesterday;
  final locale = l.localeName;
  return d.year == now.year ? DateFormat('EEE d MMM', locale).format(d) : DateFormat('EEE d MMM y', locale).format(d);
}

/// "3 Mar" for "last time" captions.
String formatShortDate(DateTime d, DateTime now, AppLocalizations l) {
  final day = formatDay(d, now, l);
  if (day == l.historyToday || day == l.historyYesterday) return day.toLowerCase();
  return d.year == now.year ? DateFormat('d MMM', l.localeName).format(d) : DateFormat('d MMM y', l.localeName).format(d);
}

/// [formatShortDate] at the start of a line: "Today", not "today".
String formatShortDateStart(DateTime d, DateTime now, AppLocalizations l) {
  final s = formatShortDate(d, now, l);
  return s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

String formatTime(DateTime t, AppLocalizations l) => DateFormat.jm(l.localeName).format(t);

String formatVolume(double kg, AppLocalizations l) =>
    l.volumeKg(NumberFormat.decimalPattern(l.localeName).format(kg.round()));

/// A workout's local day, using the offset recorded when it started (ARCHITECTURE §6, Time).
DateTime sessionLocalStart(DateTime startedAt, int utcOffsetMinutes) =>
    startedAt.toUtc().add(Duration(minutes: utcOffsetMinutes));
