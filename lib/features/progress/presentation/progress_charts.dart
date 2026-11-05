import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/units/load.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/progress_providers.dart';
import '../domain/analytics.dart';
import 'overview_view.dart';
import 'progress_format.dart';

/// Volume, sets or workouts per bucket of the period.
Widget activityChart(BuildContext context, OverviewData d, ActivityMeasure measure, LoadUnit unit) {
  final l = AppLocalizations.of(context);
  final size = d.bucketSize!;
  double value(Bucket b) => switch (measure) {
        ActivityMeasure.volume => massIn(b.volumeKg, unit),
        ActivityMeasure.sets => b.sets.toDouble(),
        ActivityMeasure.workouts => b.workouts.toDouble(),
      };
  String formatY(double v) => switch (measure) {
        ActivityMeasure.volume => formatMassNumber(v, decimals: 0),
        _ => NumberFormat.decimalPattern(l.localeName).format(v.round()),
      };
  final buckets = d.buckets;
  final total = buckets.fold(0.0, (n, b) => n + value(b));
  final metric = switch (measure) {
    ActivityMeasure.volume => l.chartVolume,
    ActivityMeasure.sets => l.chartSets,
    ActivityMeasure.workouts => l.chartWorkouts,
  };
  return SwBarChart(
    bars: [
      for (final b in buckets)
        SwBarDatum(label: formatBucket(b.start, size, l, long: true), value: value(b), axisLabel: formatBucket(b.start, size, l)),
    ],
    formatY: (v) => measure == ActivityMeasure.volume ? '${formatY(v)} ${unit.label(l)}' : formatY(v),
    wholeNumbers: measure != ActivityMeasure.volume,
    // Every bar is data, so all of them carry the accent; today is not singled out.
    detail: (i) => [
      l.progressWorkoutsCount(buckets[i].workouts),
      l.workoutSetsCount(buckets[i].sets),
      if (buckets[i].volumeKg > 0) formatVolumeIn(buckets[i].volumeKg, unit, l),
    ].join(' · '),
    semanticLabel: l.progressBarSemantics(
      metric,
      buckets.length,
      measure == ActivityMeasure.volume ? '${formatY(total)} ${unit.label(l)}' : formatY(total),
    ),
  );
}
