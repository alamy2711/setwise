import 'package:intl/intl.dart';

import '../../../core/l10n/labels.dart';
import '../../../core/units/load.dart';
import '../../../core/units/number_format.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../exercises/domain/tracking_type.dart';
import '../../workout/domain/workout.dart';
import '../../workout/presentation/workout_format.dart';
import '../domain/analytics.dart';
import '../domain/e1rm.dart';
import '../domain/period.dart';
import '../domain/records.dart';

/// Kilograms shown in the user's unit: "102.5 kg", "226 lb". Derived figures (e1RM, averages)
/// keep one decimal at most; [decimals] = 0 rounds to whole numbers.
String formatMass(double kg, LoadUnit unit, AppLocalizations l, {int decimals = 1}) {
  final value = unit == LoadUnit.lb ? kg / kgPerLb : kg;
  return '${formatMassNumber(value, decimals: decimals)} ${(unit == LoadUnit.lb ? LoadUnit.lb : LoadUnit.kg).label(l)}';
}

String formatMassNumber(double value, {int decimals = 1}) {
  if (decimals == 0 || value.abs() >= 10000) return NumberFormat.decimalPattern().format(value.round());
  return formatLogNumber(double.parse(value.toStringAsFixed(decimals)), maxDecimals: decimals);
}

/// Mass value in the display unit (kg or lb), for chart axes.
double massIn(double kg, LoadUnit unit) => unit == LoadUnit.lb ? kg / kgPerLb : kg;

/// The unit progress figures are shown in: kg or lb, never level.
LoadUnit displayUnit(LoadUnit defaultUnit) => defaultUnit == LoadUnit.lb ? LoadUnit.lb : LoadUnit.kg;

String formatVolumeIn(double kg, LoadUnit unit, AppLocalizations l) => formatMass(kg, unit, l, decimals: 0);

/// "52 min", "1 h 05 min".
String formatMinutes(Duration d, AppLocalizations l) {
  final m = d.inMinutes;
  if (m < 60) return l.historyMinutes(m);
  return '${m ~/ 60} h ${(m % 60).toString().padLeft(2, '0')} min';
}

String metricLabel(ProgressMetric m, AppLocalizations l) => switch (m) {
      ProgressMetric.e1rm => l.metricE1rm,
      ProgressMetric.weight => l.metricWeight,
      ProgressMetric.reps => l.metricReps,
      ProgressMetric.volume => l.metricVolume,
      ProgressMetric.duration => l.metricDuration,
      ProgressMetric.distance => l.metricDistance,
    };

String recordKindLabel(RecordKind k, AppLocalizations l) => switch (k) {
      RecordKind.heaviest => l.recordHeaviest,
      RecordKind.e1rm => l.recordE1rm,
      RecordKind.repsAtLoad => l.recordRepsAtLoad,
      RecordKind.mostReps => l.recordMostReps,
      RecordKind.sessionVolume => l.recordSessionVolume,
      RecordKind.longestDuration => l.recordLongestDuration,
      RecordKind.longestDistance => l.recordLongestDistance,
    };

String formulaText(E1rmFormula f, AppLocalizations l) => switch (f) {
      E1rmFormula.epley => l.formulaEpley,
      E1rmFormula.brzycki => l.formulaBrzycki,
    };

String formulaName(E1rmFormula f, AppLocalizations l) => switch (f) {
      E1rmFormula.epley => l.e1rmEpley,
      E1rmFormula.brzycki => l.e1rmBrzycki,
    };

/// A set as written in a logbook, in its own units: "100 kg × 5", "225 lb × 5", "1:30".
String formatSet(WorkoutSet s, TrackingType type, AppLocalizations l) => formatSetNotation(s, type, l);

/// What a record is, with its set: "Heaviest · 102.5 kg × 3", "Best workout volume · 4,250 kg".
String formatRecord(RecordKind kind, SessionRecords r, String? setId, LoadUnit unit, AppLocalizations l) {
  final type = r.session.trackingType;
  final set = setId == null ? null : r.session.sets.where((s) => s.id == setId).firstOrNull;
  final detail = switch (kind) {
    RecordKind.sessionVolume => formatVolumeIn(
        r.session.workSets.fold(0.0, (v, s) => v + ((s.load?.kg ?? 0) * (s.reps ?? 0))),
        unit,
        l,
      ),
    _ => set == null ? '' : formatSet(set, type, l),
  };
  return detail.isEmpty ? recordKindLabel(kind, l) : '${recordKindLabel(kind, l)} · $detail';
}

/// The period as a heading: "Today", "This week", "2–8 Mar", "March 2026", "2026", "All time".
String formatPeriod(Period p, DateTime now, AppLocalizations l) {
  final locale = l.localeName;
  final today = wallDay(now);
  final s = p.start;
  if (s == null) return l.periodAllTime;
  final last = p.lastDay!;
  String dayMonth(DateTime d) => DateFormat('d MMM', locale).format(d);
  String withYear(DateTime d, String text) => d.year == today.year ? text : '$text ${d.year}';
  switch (p.kind) {
    case PeriodKind.day:
      return formatDay(s, today, l);
    case PeriodKind.week:
      if (p.contains(today)) return l.periodThisWeek;
      return s.month == last.month
          ? withYear(last, '${s.day}–${dayMonth(last)}')
          : withYear(last, '${dayMonth(s)} – ${dayMonth(last)}');
    case PeriodKind.month:
      return DateFormat('MMMM y', locale).format(s);
    case PeriodKind.year:
      return '${s.year}';
    case PeriodKind.all:
      return l.periodAllTime;
    case PeriodKind.custom:
      if (s == last) return withYear(s, dayMonth(s));
      return s.year == last.year
          ? withYear(last, '${dayMonth(s)} – ${dayMonth(last)}')
          : '${DateFormat('d MMM y', locale).format(s)} – ${DateFormat('d MMM y', locale).format(last)}';
  }
}

/// Bucket labels for bar charts: weekday initial for days in a week, day number for a month,
/// month initial for a year, the year for years.
String formatBucket(DateTime start, BucketSize size, AppLocalizations l, {bool long = false}) {
  final locale = l.localeName;
  return switch (size) {
    BucketSize.day => long ? DateFormat('EEE d MMM', locale).format(start) : DateFormat('d', locale).format(start),
    BucketSize.week => DateFormat('d MMM', locale).format(start),
    BucketSize.month => long ? DateFormat('MMMM y', locale).format(start) : DateFormat('MMM', locale).format(start),
    BucketSize.year => '${start.year}',
  };
}

/// "+2", "−1.5", for comparisons. Null when there's nothing to compare or no change.
String? formatChange(num current, num? previous, {int decimals = 0}) {
  if (previous == null) return null;
  final diff = current - previous;
  if (diff.abs() < (decimals == 0 ? 0.5 : 0.05)) return null;
  final text = decimals == 0 ? NumberFormat.decimalPattern().format(diff.abs().round()) : formatLogNumber(double.parse(diff.abs().toStringAsFixed(decimals)));
  return '${diff > 0 ? '+' : '−'}$text';
}

/// A workout's sets in short: a run at the same load shares it, "135 kg × 9/9/5, 140 kg × 3".
String formatSetsCompact(List<WorkoutSet> sets, TrackingType type, AppLocalizations l) {
  final parts = <String>[];
  var i = 0;
  while (i < sets.length) {
    final load = sets[i].load;
    var j = i;
    final reps = <int>[];
    while (load != null && j < sets.length && sets[j].load == load && sets[j].reps != null) {
      reps.add(sets[j].reps!);
      j++;
    }
    final notation = formatSet(sets[i], type, l);
    if (reps.length > 1 && notation.contains(' × ')) {
      parts.add('${notation.substring(0, notation.lastIndexOf(' × '))} × ${reps.join('/')}');
      i = j;
    } else {
      parts.add(notation);
      i++;
    }
  }
  return parts.join(', ');
}
