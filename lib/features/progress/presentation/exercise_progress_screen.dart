import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/time/clock.dart';
import '../../../core/units/load.dart';
import '../../../core/units/number_format.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../exercises/application/exercise_providers.dart';
import '../../settings/domain/settings.dart';
import '../../workout/presentation/workout_format.dart';
import '../application/progress_providers.dart';
import '../domain/analytics.dart';
import '../domain/e1rm.dart';
import '../domain/period.dart';
import '../domain/records.dart';
import 'progress_format.dart';
import 'progress_widgets.dart';

enum _Range { m3, m6, y1, all }

/// Which machine the screen shows. [all] compares machines; otherwise one machine (D4), where a
/// null [id] is "no machine".
class _Machine {
  const _Machine.all() : all = true, id = null;
  const _Machine.one(this.id) : all = false;

  final bool all;
  final String? id;

  @override
  bool operator ==(Object other) => other is _Machine && other.all == all && other.id == id;

  @override
  int get hashCode => Object.hash(all, id);
}

/// One exercise over time: a chart of e1RM, top weight, reps or volume per workout, its records
/// and best sets per rep count, and the workouts it was done in. Per machine by default, since
/// two machines never share records (D4); "All machines" draws one line per machine.
class ExerciseProgressScreen extends ConsumerStatefulWidget {
  const ExerciseProgressScreen({super.key, required this.exerciseId});

  final String exerciseId;

  @override
  ConsumerState<ExerciseProgressScreen> createState() => _ExerciseProgressScreenState();
}

class _ExerciseProgressScreenState extends ConsumerState<ExerciseProgressScreen> {
  _Machine? _machine;
  ProgressMetric? _metric;
  _Range _range = _Range.all;
  bool _allSessions = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final progress = ref.watch(exerciseProgressProvider(widget.exerciseId));
    final name = ref.watch(exerciseDetailProvider(widget.exerciseId)).value?.exercise.displayName;
    final back = SwIconButton(icon: SwIcons.arrowLeft, semanticLabel: l.actionBack, onPressed: () => context.pop());

    Widget page(List<Widget> slivers, {String? title}) => Scaffold(
          body: SwScrollPage(
            title: title ?? name ?? '',
            subtitle: l.exerciseProgressTitle,
            leading: back,
            slivers: slivers,
          ),
        );

    return switch (progress) {
      AsyncValue(value: final p?) when p.isEmpty => page([
          SliverToBoxAdapter(
            child: SwGutter(
              top: SwSpace.lg,
              child: SwCard(child: Text(l.exerciseProgressNone, style: context.sw.text.body)),
            ),
          ),
        ]),
      AsyncValue(value: final p?) => page(_body(context, p), title: name ?? p.sessions.last.exerciseName),
      AsyncError() => page([SliverToBoxAdapter(child: SwGutter(top: SwSpace.lg, child: SwErrorBlock(message: l.genericError)))]),
      _ => page([
          SliverToBoxAdapter(
            child: SwGutter(
              top: SwSpace.lg,
              child: Semantics(label: l.loadingLabel, child: const SwSkeleton(width: double.infinity, height: 240)),
            ),
          ),
        ]),
    };
  }

  List<Widget> _body(BuildContext context, ExerciseProgress p) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final settings = ref.watch(settingsProvider).value ?? const Settings();
    final unit = displayUnit(settings.defaultUnit);
    final formula = ref.watch(e1rmFormulaProvider);
    final now = ref.watch(clockProvider).now();
    final machines = p.machines;

    // Default to the machine used most recently.
    final machine = _machine != null && (_machine!.all || machines.any((m) => m.$1 == _machine!.id))
        ? _machine!
        : _Machine.one(machines.first.$1);
    final type = p.trackingType!;
    final metrics = metricsFor(type);
    final metric = metrics.contains(_metric) ? _metric! : metrics.first;

    final scoped = machine.all ? p.sessions : p.forMachine(machine.id);
    final points = [for (final s in scoped) ProgressPoint.of(s, formula)];
    final level = !machine.all &&
        points.any((x) => x.topLevel != null) &&
        points.every((x) => x.topKg == null) &&
        metric == ProgressMetric.weight;
    final from = switch (_range) {
      _Range.m3 => wallDay(now).subtract(const Duration(days: 91)),
      _Range.m6 => wallDay(now).subtract(const Duration(days: 182)),
      _Range.y1 => wallDay(now).subtract(const Duration(days: 365)),
      _Range.all => null,
    };
    final inRange = [for (final x in points) if (from == null || !x.session.localStart.isBefore(from)) x];

    double? chartValue(ProgressPoint x) {
      final v = x.value(metric, level: level);
      if (v == null) return null;
      final isMass = metric == ProgressMetric.e1rm || metric == ProgressMetric.volume || (metric == ProgressMetric.weight && !level);
      return isMass ? massIn(v, unit) : v;
    }

    String formatY(double v) => formatMetricDisplay(metric, v, unit, l, level: level);

    // Series: one for a machine, one per machine (up to four, most recent first) for all.
    final groups = <(String?, String?), List<ProgressPoint>>{};
    if (machine.all) {
      for (final m in machines) {
        final list = [for (final x in inRange) if (x.session.equipmentId == m.$1 && chartValue(x) != null) x];
        if (list.isNotEmpty && groups.length < SwLineChart.maxSeries) groups[m] = list;
      }
    } else {
      groups[(machine.id, null)] = [for (final x in inRange) if (chartValue(x) != null) x];
    }
    final seriesPoints = groups.values.toList();
    final series = [
      for (final e in groups.entries)
        SwChartSeries(
          label: e.key.$2 ?? (e.key.$1 == null ? l.noMachine : ''),
          points: [for (final x in e.value) SwChartPoint(x.session.localStart, chartValue(x)!)],
        ),
    ];
    final flat = [for (final g in seriesPoints) ...g];
    ProgressPoint? latest;
    ProgressPoint? best;
    for (final x in flat) {
      if (latest == null || x.session.localStart.isAfter(latest.session.localStart)) latest = x;
      if (best == null || chartValue(x)! > chartValue(best)!) best = x;
    }
    final levelMachines = machine.all && machines.any((m) {
      final pts = [for (final x in points) if (x.session.equipmentId == m.$1) x];
      return pts.isNotEmpty && pts.every((x) => x.topKg == null) && pts.any((x) => x.topLevel != null);
    });

    final notes = [
      if (metric == ProgressMetric.e1rm) formulaText(formula, l),
      if (levelMachines && metric != ProgressMetric.reps) l.progressLevelExcluded,
      if (level) l.progressMachineLevelNote,
    ];
    final bestValue = best == null ? null : formatY(chartValue(best)!);
    final bestDate = best == null ? null : formatShortDate(best.session.localStart, now, l);

    return [
      // The answer first: what this is (body map and equipment) and the best so far, big.
      SliverToBoxAdapter(
        child: SwGutter(
          top: SwSpace.sm,
          child: SwCard(
            child: Semantics(
              container: true,
              label: bestValue == null ? null : '${l.progressV2BestOn(metricLabel(metric, l), bestDate!)}: $bestValue',
              child: ExcludeSemantics(
                child: Row(
                  children: [
                    ProgressExerciseThumb(exerciseId: widget.exerciseId, size: 88),
                    const SizedBox(width: SwSpace.lg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              SwIcon(SwIcons.record, size: SwSize.iconSmall, color: sw.colors.accent),
                              const SizedBox(width: SwSpace.xs),
                              Expanded(
                                child: Text(
                                  bestDate == null
                                      ? metricLabel(metric, l)
                                      : l.progressV2BestOn(metricLabel(metric, l), bestDate),
                                  style: sw.text.caption.copyWith(color: sw.colors.muted),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(bestValue ?? l.bodyNoValue, style: sw.text.numberXL.copyWith(fontSize: 52)),
                          ),
                          if (latest != null && latest != best)
                            Text(
                              l.progressV2Latest(
                                formatY(chartValue(latest)!),
                                formatShortDate(latest.session.localStart, now, l),
                              ),
                              style: sw.text.numberS.copyWith(color: sw.colors.muted),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),

      // Machine filter
      if (machines.length > 1 || machines.first.$1 != null)
        SliverToBoxAdapter(
          child: SizedBox(
            height: SwSize.touch + SwSpace.lg,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(SwSpace.gutter, SwSpace.sm, SwSpace.gutter, 0),
              children: [
                for (final m in machines) ...[
                  SwChip(
                    label: m.$2 ?? l.noMachine,
                    selected: machine == _Machine.one(m.$1),
                    onChanged: (_) => setState(() => _machine = _Machine.one(m.$1)),
                  ),
                  const SizedBox(width: SwSpace.sm),
                ],
                if (machines.length > 1)
                  SwChip(
                    label: l.progressAllMachines,
                    selected: machine.all,
                    onChanged: (_) => setState(() => _machine = const _Machine.all()),
                  ),
              ],
            ),
          ),
        ),

      // Chart, full width, its measure switchable above it.
      SliverToBoxAdapter(
        child: SwGutter(
          top: SwSpace.md,
          child: SwCard(
            padding: const EdgeInsets.all(SwSpace.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    if (metrics.length > 1)
                      Expanded(
                        child: SwSegmented<ProgressMetric>(
                          segments: [for (final m in metrics) (m, metricLabel(m, l))],
                          value: metric,
                          onChanged: (m) => setState(() => _metric = m),
                        ),
                      )
                    else
                      Expanded(child: Text(metricLabel(metric, l), style: sw.text.subheading)),
                    if (notes.isNotEmpty)
                      SwIconButton(
                        icon: SwIcons.info,
                        semanticLabel: l.progressV2AboutChart,
                        color: sw.colors.muted,
                        onPressed: () => _showNotes(context, notes, showFormula: metric == ProgressMetric.e1rm),
                      ),
                  ],
                ),
                const SizedBox(height: SwSpace.lg),
                if (flat.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: SwSpace.xxl),
                    child: Text(
                      l.progressNoDataForMetric,
                      textAlign: TextAlign.center,
                      style: sw.text.body.copyWith(color: sw.colors.muted),
                    ),
                  )
                else ...[
                  SwLineChart(
                    height: 240,
                    series: series,
                    formatX: (d) => formatShortDate(d, now, l),
                    formatY: formatY,
                    wholeNumbers: metric == ProgressMetric.reps,
                    detail: (si, pi) {
                      final x = seriesPoints[si][pi];
                      final set = x.setFor(metric, level: level);
                      // The callout already names the machine's series.
                      return set == null ? null : formatSetNotation(set, x.session.trackingType, l);
                    },
                    semanticLabel: l.progressChartSemantics(
                      metricLabel(metric, l),
                      flat.length,
                      formatShortDate(
                        flat.map((x) => x.session.localStart).reduce((a, b) => a.isBefore(b) ? a : b),
                        now,
                        l,
                      ),
                      formatShortDate(latest!.session.localStart, now, l),
                      formatY(chartValue(latest)!),
                      formatY(chartValue(best!)!),
                    ),
                  ),
                  if (flat.length == 1) ...[
                    const SizedBox(height: SwSpace.sm),
                    Text(l.progressOnePoint, style: sw.text.caption.copyWith(color: sw.colors.muted)),
                  ],
                ],
                const SizedBox(height: SwSpace.md),
                SwSegmented<_Range>(
                  segments: [
                    (_Range.m3, l.range3m),
                    (_Range.m6, l.range6m),
                    (_Range.y1, l.range1y),
                    (_Range.all, l.rangeAll),
                  ],
                  value: _range,
                  onChanged: (r) => setState(() => _range = r),
                ),
              ],
            ),
          ),
        ),
      ),

      // Records and best by reps (one machine only)
      if (machine.all)
        SliverToBoxAdapter(
          child: SwGutter(
            top: SwSpace.lg,
            child: Text(l.progressPickMachineForRecords, style: sw.text.caption.copyWith(color: sw.colors.muted)),
          ),
        )
      else
        ..._records(context, scoped, formula, unit, now),

      // Workouts
      SliverToBoxAdapter(child: SwSectionHeader(title: l.progressSessionsTitle)),
      SliverToBoxAdapter(child: SwGutter(child: _sessions(context, scoped, machine.all, now))),
    ];
  }

  /// The notes behind the chart, one tap away: how e1RM is estimated (with a way to change the
  /// formula) and why pin-loaded machines read as levels.
  void _showNotes(BuildContext context, List<String> notes, {required bool showFormula}) {
    final l = AppLocalizations.of(context);
    showSwSheet<void>(
      context: context,
      title: l.progressV2AboutChart,
      builder: (sheet) => Padding(
        padding: EdgeInsets.fromLTRB(
          SwSpace.gutter,
          0,
          SwSpace.gutter,
          SwSpace.xl + MediaQuery.paddingOf(sheet).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final n in notes)
              Padding(
                padding: const EdgeInsets.only(bottom: SwSpace.md),
                child: Text(n, style: sheet.sw.text.body),
              ),
            if (showFormula)
              Align(
                alignment: Alignment.centerLeft,
                child: SwButton(
                  label: l.formulaChange,
                  variant: SwButtonVariant.secondary,
                  size: SwButtonSize.compact,
                  onPressed: () {
                    Navigator.of(sheet).pop();
                    context.push(Routes.settings);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _records(
    BuildContext context,
    List<ScopeSession> sessions,
    E1rmFormula formula,
    LoadUnit unit,
    DateTime now,
  ) {
    final l = AppLocalizations.of(context);
    final tracker = RecordTracker(formula: formula);
    for (final s in sessions) {
      tracker.add(s);
    }
    const order = RecordKind.values;
    final records = tracker.records.where((r) => r.kind != RecordKind.repsAtLoad).toList()
      ..sort((a, b) => order.indexOf(a.kind).compareTo(order.indexOf(b.kind)));
    final repMaxes = tracker.repMaxes;

    String value(RecordEntry r) => switch (r.kind) {
          RecordKind.heaviest => r.isLevel ? '${formatLogNumber(r.value)} ${l.unitLevel}' : formatMass(r.value, unit, l),
          RecordKind.e1rm => formatMass(r.value, unit, l),
          RecordKind.sessionVolume => formatVolumeIn(r.value, unit, l),
          RecordKind.mostReps || RecordKind.repsAtLoad => l.bestSetsReps(r.value.round()),
          RecordKind.longestDuration => formatClock(Duration(milliseconds: (r.value * 1000).round())),
          RecordKind.longestDistance => '${formatKm(r.value)} ${l.unitKm}',
        };

    return [
      if (records.isNotEmpty) ...[
        SliverToBoxAdapter(child: SwSectionHeader(title: l.recordsTitle)),
        SliverToBoxAdapter(
          child: SwGutter(
            child: ProgressRowsCard(
              children: [
                for (final r in records)
                  ProgressFigureRow(
                    leading: const RecordBadge(),
                    title: recordKindLabel(r.kind, l),
                    subtitle: [
                      formatShortDate(r.session.localStart, now, l),
                      if (r.set != null && r.kind != RecordKind.heaviest)
                        formatSetNotation(r.set!, r.session.trackingType, l),
                      if (r.set != null && r.kind == RecordKind.heaviest && r.set!.reps != null)
                        l.bestSetsReps(r.set!.reps!),
                    ].join(' · '),
                    value: value(r),
                    onTap: () => context.push(Routes.sessionPath(r.session.sessionId)),
                  ),
              ],
            ),
          ),
        ),
      ],
      if (repMaxes.isNotEmpty) ...[
        SliverToBoxAdapter(child: SwSectionHeader(title: l.bestSetsTitle)),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 112,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: SwSpace.gutter),
              children: [
                for (final (i, MapEntry(key: reps, value: r)) in repMaxes.entries.indexed) ...[
                  if (i > 0) const SizedBox(width: SwSpace.sm),
                  _RepMaxTile(
                    reps: reps,
                    value: switch (r.set?.load) {
                      final load? => '${formatLogNumber(load.value)} ${load.unit.label(l)}',
                      null => formatMass(r.value, unit, l),
                    },
                    date: formatShortDate(r.session.localStart, now, l),
                    onTap: () => context.push(Routes.sessionPath(r.session.sessionId)),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    ];
  }

  Widget _sessions(BuildContext context, List<ScopeSession> sessions, bool showMachine, DateTime now) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final newest = sessions.reversed.toList();
    final shown = _allSessions ? newest : newest.take(8).toList();
    return SwCard(
      padding: const EdgeInsets.symmetric(vertical: SwSpace.xs),
      child: Column(
        children: [
          for (var i = 0; i < shown.length; i++) ...[
            if (i > 0) const SwDivider(),
            SwPressable(
              onTap: () => context.push(Routes.sessionPath(shown[i].sessionId)),
              borderRadius: SwRadius.mdAll,
              pressedScale: 0.99,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: SwSize.touch + SwSpace.sm),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: SwSpace.lg, vertical: SwSpace.sm),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 76,
                        child: Text(formatShortDate(shown[i].localStart, now, l), style: sw.text.label, maxLines: 2),
                      ),
                      const SizedBox(width: SwSpace.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (showMachine)
                              Text(
                                shown[i].equipmentName ?? l.noMachine,
                                style: sw.text.caption.copyWith(color: sw.colors.muted),
                              ),
                            Text(
                              formatSetsCompact(shown[i].workSets.toList(), shown[i].trackingType, l),
                              style: sw.text.numberS,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: SwSpace.xs),
                      SwIcon(SwIcons.chevronRight, size: SwSize.iconSmall, color: sw.colors.faint),
                    ],
                  ),
                ),
              ),
            ),
          ],
          if (newest.length > shown.length)
            Padding(
              padding: const EdgeInsets.all(SwSpace.sm),
              child: SwButton(
                label: l.progressShowAllCount(newest.length),
                variant: SwButtonVariant.ghost,
                size: SwButtonSize.compact,
                expand: true,
                onPressed: () => setState(() => _allSessions = true),
              ),
            ),
        ],
      ),
    );
  }
}

/// The heaviest set for one rep count: the reps big, the load under them.
class _RepMaxTile extends StatelessWidget {
  const _RepMaxTile({required this.reps, required this.value, required this.date, required this.onTap});

  final int reps;
  final String value;
  final String date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    return SwPressable(
      onTap: onTap,
      borderRadius: SwRadius.lgAll,
      pressedScale: 0.98,
      semanticLabel: '${l.bestSetsReps(reps)}: $value, $date',
      child: ExcludeSemantics(
        child: Container(
          width: 104,
          padding: const EdgeInsets.all(SwSpace.md),
          decoration: BoxDecoration(color: sw.colors.surface, borderRadius: SwRadius.lgAll),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text('$reps', style: sw.text.numberL),
                    const SizedBox(width: SwSpace.xs),
                    Text(l.progressV2RepsUnit(reps), style: sw.text.caption.copyWith(color: sw.colors.muted)),
                  ],
                ),
              ),
              const Spacer(),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(value, style: sw.text.numberM.copyWith(color: sw.colors.accent)),
              ),
              Text(
                date,
                style: sw.text.caption.copyWith(color: sw.colors.muted),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A chart value already in the display unit (or a level, reps, seconds, metres).
String formatMetricDisplay(ProgressMetric m, double v, LoadUnit unit, AppLocalizations l, {bool level = false}) {
  final massUnit = unit == LoadUnit.lb ? l.unitLb : l.unitKg;
  return switch (m) {
    ProgressMetric.e1rm => '${formatMassNumber(v)} $massUnit',
    ProgressMetric.weight => level ? '${formatLogNumber(v)} ${l.unitLevel}' : '${formatMassNumber(v)} $massUnit',
    ProgressMetric.volume => '${formatMassNumber(v, decimals: 0)} $massUnit',
    ProgressMetric.reps => '${v.round()}',
    ProgressMetric.duration => formatClock(Duration(milliseconds: (v * 1000).round())),
    ProgressMetric.distance => '${formatKm(v)} ${l.unitKm}',
  };
}
