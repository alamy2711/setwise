import 'package:intl/intl.dart';

import '../../../core/time/clock.dart';
import '../../../core/units/load.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../progress/domain/records.dart';
import '../../progress/presentation/progress_format.dart';
import '../../recovery/presentation/recovery_format.dart';
import '../../workout/presentation/workout_format.dart';
import '../domain/insight.dart';

/// Everything an insight's words depend on besides the insight: language, display unit, today.
class InsightFormat {
  const InsightFormat(this.l, this.unit, this.now);

  final AppLocalizations l;

  /// kg or lb (never level), as Progress shows mass.
  final LoadUnit unit;
  final DateTime now;

  String mass(double kg) => formatMass(kg, unit, l);
  String volume(double kg) => formatVolumeIn(kg, unit, l);
  String sets(double n) => formatMassNumber(n);
  String date(DateTime d) => formatShortDate(d, now, l);
  String dateStart(DateTime d) => formatShortDateStart(d, now, l);
  String weekOf(DateTime d) => l.insightWeekOf(DateFormat('d MMM', l.localeName).format(d));
  String percent(double share) => NumberFormat.percentPattern(l.localeName).format(share);
  String sleep(double minutes) => formatSleep(Duration(minutes: minutes.round()));

  /// "100 kg × 5": a set's load in the display unit.
  String set(double kg, int reps) => '${mass(kg)} × $reps';

  String names(List<String> all, {int max = 2}) =>
      all.length <= max ? all.join(', ') : l.insightAndMore(all.take(max).join(', '), all.length - max);
}

/// The card's headline: short, with the figure that matters.
String insightTitle(Insight i, InsightFormat f) {
  final l = f.l;
  return switch (i.evidence) {
    final RecordsEvidence e => l.insightRecordsTitle(e.count),
    PlateauEvidence() => l.insightPlateauTitle(i.exerciseName ?? ''),
    final VolumeJumpEvidence e => l.insightVolumeTitle(f.percent(e.increase)),
    final SleepEvidence e => l.insightSleepTitle(e.drop.round()),
    final MuscleGapEvidence e => l.insightGapTitle(i.muscleName ?? '', e.recentDays),
    final BalanceEvidence e => e.larger == BalanceSide.push ? l.insightBalancePushTitle : l.insightBalancePullTitle,
  };
}

/// At most one short line under the headline. The rule and the rows are in the "why" sheet.
String insightBody(Insight i, InsightFormat f) {
  final l = f.l;
  return switch (i.evidence) {
    final RecordsEvidence e => f.names([
        for (final name in {for (final r in e.records) r.session.exerciseName}) name,
      ]),
    final PlateauEvidence e => [
        ?i.equipmentName,
        l.insightPlateauBody(f.mass(e.recentBest.e1rmKg), e.recentWeeks),
      ].join(' · '),
    final VolumeJumpEvidence e => l.insightVolumeBody(e.baselineWeeks),
    final SleepEvidence e => l.insightSleepBody(f.sleep(e.recentAverage), e.recentDays),
    final MuscleGapEvidence e => l.insightGapBody(e.trainedWeeks, e.baselineWeeks),
    final BalanceEvidence e => l.insightBalanceBody(f.sets(e.pushSets), f.sets(e.pullSets), e.days),
  };
}

enum MiniChartKind { bars, line }

/// The small chart a card leads with: the insight's evidence at a glance. [highlight] marks the
/// values the rule turned on (drawn in the data colour, the rest muted); [reference] is the level
/// they are compared with, drawn as a thin rule.
class MiniChart {
  const MiniChart(this.kind, this.values, {this.highlight = const {}, this.reference});

  final MiniChartKind kind;
  final List<double> values;
  final Set<int> highlight;
  final double? reference;
}

MiniChart insightChart(Insight i) {
  switch (i.evidence) {
    case final RecordsEvidence e:
      // Records per day of this week, its first day first.
      final perDay = List.filled(7, 0.0);
      for (final r in e.records) {
        perDay[r.session.localStart.difference(e.since).inDays.clamp(0, 6)] += r.kinds.length;
      }
      return MiniChart(MiniChartKind.bars, perDay, highlight: {for (var d = 0; d < 7; d++) if (perDay[d] > 0) d});
    case final PlateauEvidence e:
      final values = [e.earlierBest.e1rmKg, for (final w in e.recent) w.e1rmKg];
      return MiniChart(MiniChartKind.line, values, highlight: {values.length - 1}, reference: e.earlierBest.e1rmKg);
    case final VolumeJumpEvidence e:
      return MiniChart(
        MiniChartKind.bars,
        [for (final w in e.weeks) w.volumeKg],
        highlight: {e.weeks.length - 1},
        reference: e.average,
      );
    case final SleepEvidence e:
      return MiniChart(
        MiniChartKind.bars,
        [for (final n in e.recent) n.minutes.toDouble()],
        highlight: {for (var k = 0; k < e.recent.length; k++) k},
        reference: e.baselineAverage,
      );
    case final MuscleGapEvidence e:
      return MiniChart(
        MiniChartKind.bars,
        [for (final w in e.weeks) w.sets],
        highlight: {for (final (k, w) in e.weeks.indexed) if (w.sets > 0) k},
      );
    case final BalanceEvidence e:
      return MiniChart(MiniChartKind.bars, [e.pushSets, e.pullSets], highlight: {e.larger == BalanceSide.push ? 0 : 1});
  }
}

/// The rule in words, with every threshold it used.
String insightRule(Insight i, InsightFormat f) {
  final l = f.l;
  return switch (i.evidence) {
    final RecordsEvidence e => l.insightRecordsRule(DateFormat('EEEE d MMM', l.localeName).format(e.since)),
    final PlateauEvidence e =>
      l.insightPlateauRule(e.minRecentWorkouts, e.recentWeeks, e.minTotalWorkouts, e.baselineWeeks),
    final VolumeJumpEvidence e => l.insightVolumeRule(f.percent(e.minIncrease), e.baselineWeeks, e.minTrainedWeeks),
    final SleepEvidence e => l.insightSleepRule(
        e.minRecentNights,
        e.recentDays,
        e.minBaselineNights,
        e.baselineDays,
        e.minDrop.inMinutes,
      ),
    final MuscleGapEvidence e =>
      l.insightGapRule(e.minTrainedWeeks, e.baselineWeeks, e.recentDays, e.minRecentWorkouts),
    final BalanceEvidence e => l.insightBalanceRule(
        e.days,
        formatMassNumber(e.minRatio),
        e.minSets,
        [for (final m in e.push) m.name].join(', '),
        [for (final m in e.pull) m.name].join(', '),
      ),
  };
}

/// One line of the evidence table: what, an optional detail, and the figure.
class EvidenceRow {
  const EvidenceRow(this.label, this.value, {this.detail, this.emphasis = false});

  final String label;
  final String? detail;
  final String value;

  /// The figure the rule turned on, shown in the data colour.
  final bool emphasis;
}

class EvidenceSection {
  const EvidenceSection(this.rows, {this.title, this.note});

  final String? title;
  final List<EvidenceRow> rows;

  /// A line under the rows, such as the e1RM formula.
  final String? note;
}

/// The rows the insight was based on, as the "Why am I seeing this?" table shows them.
List<EvidenceSection> insightEvidence(Insight i, InsightFormat f) {
  final l = f.l;
  switch (i.evidence) {
    case final RecordsEvidence e:
      return [
        EvidenceSection([
          for (final r in e.records)
            for (final line in _recordLines(r, f))
              EvidenceRow(
                [r.session.exerciseName, ?r.session.equipmentName].join(' · '),
                line,
                detail: f.dateStart(r.session.localStart),
                emphasis: true,
              ),
        ]),
      ];
    case final PlateauEvidence e:
      final best = e.recentBest;
      return [
        EvidenceSection(title: l.insightLastWeeks(e.recentWeeks), [
          for (final w in e.recent)
            EvidenceRow(
              f.dateStart(w.local),
              f.mass(w.e1rmKg),
              detail: f.set(w.loadKg, w.reps),
              emphasis: identical(w, best),
            ),
        ]),
        EvidenceSection(
          title: l.insightWeeksBefore(e.baselineWeeks),
          [
            EvidenceRow(
              f.dateStart(e.earlierBest.local),
              f.mass(e.earlierBest.e1rmKg),
              detail: f.set(e.earlierBest.loadKg, e.earlierBest.reps),
              emphasis: true,
            ),
          ],
          note: formulaText(e.formula, l),
        ),
      ];
    case final VolumeJumpEvidence e:
      final n = e.baselineWeeks;
      return [
        EvidenceSection([
          for (final (k, w) in e.weeks.indexed)
            EvidenceRow(
              k == n ? l.insightLastDays(7) : f.weekOf(w.start),
              f.volume(w.volumeKg),
              detail: l.progressWorkoutsCount(w.workouts),
              emphasis: k == n,
            ),
          EvidenceRow(l.insightAverageOfWeeks(n), f.volume(e.average), emphasis: true),
        ]),
      ];
    case final SleepEvidence e:
      List<EvidenceRow> nights(List<SleepNight> list, double average) => [
            for (final n in list) EvidenceRow(f.dateStart(dayFromKey(n.day)), f.sleep(n.minutes.toDouble())),
            EvidenceRow(l.insightAverage, f.sleep(average), emphasis: true),
          ];
      return [
        EvidenceSection(title: l.insightLastDays(e.recentDays), nights(e.recent, e.recentAverage)),
        EvidenceSection(title: l.insightDaysBefore(e.baselineDays), nights(e.baseline, e.baselineAverage)),
      ];
    case final MuscleGapEvidence e:
      return [
        EvidenceSection([
          for (final w in e.weeks) EvidenceRow(f.weekOf(w.start), f.sets(w.sets), emphasis: w.sets > 0),
        ]),
        EvidenceSection([
          EvidenceRow(l.insightLastTrained, f.date(e.lastTrained)),
          EvidenceRow(l.insightRecentWorkouts(e.recentDays), '${e.recentWorkouts}'),
        ]),
      ];
    case final BalanceEvidence e:
      List<EvidenceRow> side(List<MuscleSets> muscles, double total) => [
            for (final m in muscles) EvidenceRow(m.name, f.sets(m.sets)),
            EvidenceRow(l.insightTotal, f.sets(total), emphasis: true),
          ];
      return [
        EvidenceSection(title: l.insightPush, side(e.push, e.pushSets)),
        EvidenceSection(title: l.insightPull, side(e.pull, e.pullSets)),
      ];
  }
}

/// One line per record kind a workout broke, as the overview lists them.
List<String> _recordLines(SessionRecords r, InsightFormat f) {
  final lines = <String>[];
  final seen = <RecordKind>{};
  for (final MapEntry(key: setId, value: kinds) in r.bySet.entries) {
    for (final k in kinds) {
      if (seen.add(k)) lines.add(formatRecord(k, r, setId, f.unit, f.l));
    }
  }
  if (r.volume) lines.add(formatRecord(RecordKind.sessionVolume, r, null, f.unit, f.l));
  return lines;
}

