import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design_system/components/progress_visuals.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/time/clock.dart';
import '../../../core/units/load.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../exercises/application/exercise_providers.dart';
import '../../history/presentation/history_screen.dart';
import '../../insights/presentation/insights_section.dart';
import '../../settings/domain/settings.dart';
import '../../workout/application/workout_providers.dart';
import '../../workout/domain/workout.dart';
import '../../workout/presentation/workout_format.dart';
import '../application/progress_providers.dart';
import '../domain/analytics.dart';
import '../domain/period.dart';
import '../domain/records.dart';
import 'period_bar.dart';
import 'progress_charts.dart';
import 'progress_format.dart';
import 'progress_widgets.dart';

/// The overview's slivers, below the Overview/Exercises switch: insights, the period, then the
/// answer first (big figures with their change), and the pictures behind it: activity bars, the
/// week grid, a body heatmap, the top exercises and records.
class OverviewSlivers extends ConsumerWidget {
  const OverviewSlivers({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final period = ref.watch(progressPeriodProvider);
    final data = ref.watch(overviewProvider(period));

    return SliverMainAxisGroup(
      slivers: [
        // Insights are about now, whatever period is picked below (D23).
        const SliverToBoxAdapter(child: InsightsSection()),
        const SliverToBoxAdapter(child: SwGutter(top: SwSpace.md, child: PeriodBar())),
        ...switch (data) {
          AsyncValue(value: final d?) => _sections(context, ref, d),
          AsyncError() => [
              SliverToBoxAdapter(child: SwGutter(top: SwSpace.md, child: SwErrorBlock(message: l.genericError))),
            ],
          _ => [
              SliverToBoxAdapter(
                child: SwGutter(
                  top: SwSpace.md,
                  child: Semantics(label: l.loadingLabel, child: const SwSkeleton(width: double.infinity, height: 240)),
                ),
              ),
            ],
        },
      ],
    );
  }

  List<Widget> _sections(BuildContext context, WidgetRef ref, OverviewData d) {
    final l = AppLocalizations.of(context);
    final unit = displayUnit((ref.watch(settingsProvider).value ?? const Settings()).defaultUnit);

    if (d.totals.workouts == 0) {
      return [
        SliverToBoxAdapter(
          child: SwGutter(
            top: SwSpace.md,
            child: SwCard(
              padding: EdgeInsets.zero,
              child: SwEmptyState(title: l.progressNoWorkoutsInPeriod, message: l.progressNoWorkoutsInPeriodHelp),
            ),
          ),
        ),
        SliverToBoxAdapter(child: _ConsistencySection(data: d)),
      ];
    }
    return [
      SliverToBoxAdapter(child: SwGutter(top: SwSpace.md, child: _Totals(data: d, unit: unit))),
      if (d.bucketSize == null)
        SliverToBoxAdapter(child: _DayWorkouts(data: d))
      else
        SliverToBoxAdapter(child: _ActivitySection(data: d, unit: unit)),
      SliverToBoxAdapter(child: _ConsistencySection(data: d)),
      if (d.muscles.isNotEmpty) SliverToBoxAdapter(child: _MusclesSection(data: d)),
      if (d.mostTrained.isNotEmpty) SliverToBoxAdapter(child: _MostTrained(data: d)),
      if (d.mostImproved.isNotEmpty) SliverToBoxAdapter(child: _MostImproved(data: d, unit: unit)),
      SliverToBoxAdapter(child: _Records(data: d, unit: unit)),
    ];
  }
}

/// A section: its heading, then the content in the gutter.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwSectionHeader(title: title),
          SwGutter(child: child),
        ],
      );
}

// -------------------------------------------------------------------------------------------------
// Totals

class _Totals extends ConsumerWidget {
  const _Totals({required this.data, required this.unit});

  final OverviewData data;
  final LoadUnit unit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final t = data.totals;
    final p = data.previousTotals;
    final prevPeriod = data.previousPeriod;
    final now = ref.watch(clockProvider).now();
    final grouped = NumberFormat.decimalPattern(l.localeName);

    SwTrend trend(String? change) => change != null && change.startsWith('+') ? SwTrend.up : SwTrend.down;
    String? said(String? change) => change == null ? null : l.progressV2ChangeFromPrevious(change);

    Widget tile(SwIconData icon, String label, String value, String? change, {String? unit, bool neutral = false}) =>
        SwStatTile(
          icon: icon,
          label: label,
          value: value,
          unit: unit,
          delta: change,
          trend: neutral ? SwTrend.neutral : trend(change),
          semanticDelta: said(change),
        );

    final volume = massIn(t.volumeKg, unit);
    final volumeChange = p == null ? null : _compactChange(volume, massIn(p.volumeKg, unit), l);
    final tiles = [
      tile(SwIcons.calendarDays, l.statWorkouts, grouped.format(t.workouts), formatChange(t.workouts, p?.workouts)),
      tile(SwIcons.dumbbell, l.statVolume, _compact(volume, l), volumeChange, unit: unit.label(l)),
      tile(SwIcons.check, l.statSets, grouped.format(t.sets), formatChange(t.sets, p?.sets)),
      if (t.averageDuration != null)
        tile(
          SwIcons.clock,
          l.statAverageTime,
          grouped.format(t.averageDuration!.inMinutes),
          p?.averageDuration == null ? null : formatChange(t.averageDuration!.inMinutes, p!.averageDuration!.inMinutes),
          unit: l.progressV2Minutes,
          // Longer workouts aren't better or worse.
          neutral: true,
        )
      else
        tile(SwIcons.refreshCw, l.statReps, grouped.format(t.reps), formatChange(t.reps, p?.reps)),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwTileGrid(children: tiles),
        Row(
          children: [
            Expanded(
              child: p != null && prevPeriod != null
                  ? Padding(
                      padding: const EdgeInsets.only(left: SwSpace.xs),
                      child: Text(
                        l.progressV2VsPeriod(formatPeriod(prevPeriod, now, l)),
                        style: sw.text.caption.copyWith(color: sw.colors.muted),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            SwIconButton(
              icon: SwIcons.info,
              semanticLabel: l.progressV2AboutFigures,
              color: sw.colors.muted,
              onPressed: () => showSwSheet<void>(
                context: context,
                title: l.progressV2AboutFigures,
                builder: (sheet) => Padding(
                  padding: EdgeInsets.fromLTRB(
                    SwSpace.gutter,
                    0,
                    SwSpace.gutter,
                    SwSpace.xxl + MediaQuery.paddingOf(sheet).bottom,
                  ),
                  child: Text(l.statFootnote, style: sheet.sw.text.body),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// "12,450", "124K": the figure fits a half-width tile.
  static String _compact(double v, AppLocalizations l) => v.abs() >= 100000
      ? NumberFormat.compact(locale: l.localeName).format(v)
      : NumberFormat.decimalPattern(l.localeName).format(v.round());

  static String? _compactChange(double current, double previous, AppLocalizations l) {
    final diff = current - previous;
    if (diff.abs() < 0.5) return null;
    return '${diff > 0 ? '+' : '−'}${_compact(diff.abs(), l)}';
  }
}

// -------------------------------------------------------------------------------------------------
// Activity

enum ActivityMeasure { volume, sets, workouts }

class _ActivitySection extends ConsumerStatefulWidget {
  const _ActivitySection({required this.data, required this.unit});

  final OverviewData data;
  final LoadUnit unit;

  @override
  ConsumerState<_ActivitySection> createState() => _ActivitySectionState();
}

class _ActivitySectionState extends ConsumerState<_ActivitySection> {
  ActivityMeasure _measure = ActivityMeasure.volume;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final hasVolume = widget.data.totals.volumeKg > 0;
    final measure = hasVolume || _measure != ActivityMeasure.volume ? _measure : ActivityMeasure.sets;
    return _Section(
      title: l.progressV2Activity,
      child: SwCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwSegmented<ActivityMeasure>(
              segments: [
                if (hasVolume) (ActivityMeasure.volume, l.chartVolume),
                (ActivityMeasure.sets, l.chartSets),
                (ActivityMeasure.workouts, l.chartWorkouts),
              ],
              value: measure,
              onChanged: (m) => setState(() => _measure = m),
            ),
            const SizedBox(height: SwSpace.lg),
            activityChart(context, widget.data, measure, widget.unit),
          ],
        ),
      ),
    );
  }
}

class _DayWorkouts extends ConsumerWidget {
  const _DayWorkouts({required this.data});

  final OverviewData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final ids = {for (final s in data.sessions) s.id};
    final sessions = [
      for (final s in ref.watch(historyProvider).value ?? const <SessionSummary>[])
        if (ids.contains(s.id)) s,
    ];
    return _Section(
      title: l.statWorkouts,
      child: SwCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            for (var i = 0; i < sessions.length; i++) ...[
              if (i > 0) const SwDivider(),
              SessionSummaryRow(summary: sessions[i]),
            ],
          ],
        ),
      ),
    );
  }
}

// -------------------------------------------------------------------------------------------------
// Consistency

class _ConsistencySection extends StatelessWidget {
  const _ConsistencySection({required this.data});

  final OverviewData data;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final c = data.consistency;
    final weeks = c.weeks;
    final counts = [for (final w in weeks) w.workouts];
    final most = counts.fold(0, (a, b) => a > b ? a : b);
    final streak = {for (var i = weeks.length - c.streak; i < weeks.length; i++) i};
    final summary = l.consistencyWeeks(c.trainedWeeks, weeks.length);
    final streakText = l.consistencyStreak(c.streak);
    return _Section(
      title: l.consistencyTitle,
      child: SwCard(
        child: Semantics(
          container: true,
          label: '${l.progressConsistencySemantics(weeks.length)} $summary. $streakText. '
              '${[for (final w in weeks) w.workouts].join(', ')}',
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SwIconBadge(
                      icon: SwIcons.fire,
                      size: 44,
                      color: c.streak > 0 ? sw.colors.accent : sw.colors.muted,
                      background: c.streak > 0 ? sw.colors.accentSoft : sw.colors.raised,
                    ),
                    const SizedBox(width: SwSpace.md),
                    Text('${c.streak}', style: sw.text.numberXL),
                    const SizedBox(width: SwSpace.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l.progressV2WeekStreak(c.streak), style: sw.text.label, maxLines: 1),
                          Text(summary, style: sw.text.numberS.copyWith(color: sw.colors.muted), maxLines: 1),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SwSpace.lg),
                SwWeekGrid(
                  counts: counts,
                  highlight: streak,
                  rows: most.clamp(3, 7),
                  labels: weeks.isEmpty
                      ? null
                      : (
                          formatBucket(weeks.first.start, BucketSize.week, l),
                          formatBucket(weeks.last.start, BucketSize.week, l),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// -------------------------------------------------------------------------------------------------
// Muscles

class _MusclesSection extends ConsumerStatefulWidget {
  const _MusclesSection({required this.data});

  final OverviewData data;

  @override
  ConsumerState<_MusclesSection> createState() => _MusclesSectionState();
}

class _MusclesSectionState extends ConsumerState<_MusclesSection> {
  bool _all = false;

  static const _top = 5;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final taxonomy = ref.watch(exerciseTaxonomyProvider).value;
    final muscles = widget.data.muscles;
    final most = muscles.first.sets;
    String name(MuscleShare m) => taxonomy?.muscle(m.muscleId)?.name ?? m.muscleId;
    final shown = _all ? muscles : muscles.take(_top).toList();
    final heat = {for (final m in muscles) m.muscleId: most <= 0 ? 0.0 : m.sets / most};
    final described = [for (final m in muscles.take(_top)) '${name(m)} ${formatMassNumber(m.sets)}'].join(', ');

    return _Section(
      title: l.musclesTitle,
      child: SwCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 260,
              child: SwBodyMap(
                view: BodyMapView.both,
                intensity: heat,
                semanticLabel: l.progressV2MusclesSemantics(described),
              ),
            ),
            const SizedBox(height: SwSpace.md),
            for (final m in shown)
              SwMeterRow(
                label: name(m),
                value: formatMassNumber(m.sets, decimals: 0),
                fraction: heat[m.muscleId]!,
                // The same tone as the muscle on the map, so the list doubles as its legend.
                color: Color.lerp(sw.colors.lineStrong, sw.colors.accent, 0.25 + 0.75 * heat[m.muscleId]!),
              ),
            if (muscles.length > _top)
              Align(
                alignment: Alignment.centerLeft,
                child: SwButton(
                  label: _all ? l.showLess : l.showAll,
                  variant: SwButtonVariant.ghost,
                  size: SwButtonSize.compact,
                  onPressed: () => setState(() => _all = !_all),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// -------------------------------------------------------------------------------------------------
// Exercises

class _MostTrained extends StatelessWidget {
  const _MostTrained({required this.data});

  final OverviewData data;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return _Section(
      title: l.mostTrainedTitle,
      child: ProgressRowsCard(
        children: [
          for (final e in data.mostTrained)
            ProgressFigureRow(
              leading: ProgressExerciseThumb(exerciseId: e.exerciseId),
              title: e.name,
              subtitle: l.progressWorkoutsCount(e.sessions),
              value: '${e.sets}',
              unit: l.progressV2SetsUnit(e.sets),
              onTap: () => context.push(Routes.exerciseProgressPath(e.exerciseId)),
            ),
        ],
      ),
    );
  }
}

class _MostImproved extends StatelessWidget {
  const _MostImproved({required this.data, required this.unit});

  final OverviewData data;
  final LoadUnit unit;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final percent = NumberFormat.decimalPercentPattern(locale: l.localeName, decimalDigits: 1);
    return _Section(
      title: l.mostImprovedTitle,
      child: ProgressRowsCard(
        children: [
          for (final i in data.mostImproved)
            ProgressFigureRow(
              leading: ProgressExerciseThumb(exerciseId: i.first.exerciseId),
              title: i.first.exerciseName,
              subtitle: [
                ?i.first.equipmentName,
                l.mostImprovedChange(formatMass(i.first.e1rmKg, unit, l), formatMass(i.last.e1rmKg, unit, l)),
              ].join(' · '),
              value: '+${percent.format(i.ratio)}',
              unit: l.metricE1rm,
              valueColor: sw.colors.positive,
              onTap: () => context.push(Routes.exerciseProgressPath(i.first.exerciseId)),
            ),
        ],
      ),
    );
  }
}

// -------------------------------------------------------------------------------------------------
// Records

class _Records extends ConsumerStatefulWidget {
  const _Records({required this.data, required this.unit});

  final OverviewData data;
  final LoadUnit unit;

  @override
  ConsumerState<_Records> createState() => _RecordsState();
}

class _RecordsState extends ConsumerState<_Records> {
  bool _all = false;

  static const _first = 5;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final now = ref.watch(clockProvider).now();
    final all = widget.data.records.take(30).toList();
    final records = _all ? all : all.take(_first).toList();
    final title = widget.data.recordsSince == null ? l.recordsTitle : l.recordsRecentTitle;
    return _Section(
      title: title,
      child: records.isEmpty
          ? SwCard(
              child: Row(
                children: [
                  SwIconBadge(icon: SwIcons.record, color: sw.colors.muted, background: sw.colors.raised),
                  const SizedBox(width: SwSpace.md),
                  Expanded(child: Text(l.recordsEmpty, style: sw.text.body.copyWith(color: sw.colors.muted))),
                ],
              ),
            )
          : ProgressRowsCard(
              footer: all.length > _first
                  ? Padding(
                      padding: const EdgeInsets.symmetric(horizontal: SwSpace.sm),
                      child: SwButton(
                        label: _all ? l.showLess : l.progressShowAllCount(all.length),
                        variant: SwButtonVariant.ghost,
                        size: SwButtonSize.compact,
                        expand: true,
                        onPressed: () => setState(() => _all = !_all),
                      ),
                    )
                  : null,
              children: [for (final r in records) RecordRow(records: r, unit: widget.unit, now: now)],
            ),
    );
  }
}

/// One workout's records for one exercise: the medal, the exercise (or the date), what was broken
/// and when. Opens the workout.
class RecordRow extends StatelessWidget {
  const RecordRow({super.key, required this.records, required this.unit, required this.now, this.showExercise = true});

  final SessionRecords records;
  final LoadUnit unit;
  final DateTime now;
  final bool showExercise;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final s = records.session;
    final lines = <String>[];
    final seen = <RecordKind>{};
    for (final MapEntry(key: setId, value: kinds) in records.bySet.entries) {
      for (final k in kinds) {
        if (seen.add(k)) lines.add(formatRecord(k, records, setId, unit, l));
      }
    }
    if (records.volume) lines.add(formatRecord(RecordKind.sessionVolume, records, null, unit, l));
    final title = showExercise ? s.exerciseName : formatShortDate(s.localStart, now, l);
    final date = formatShortDate(s.localStart, now, l);
    return SwPressable(
      onTap: () => context.push(Routes.sessionPath(s.sessionId)),
      borderRadius: SwRadius.mdAll,
      pressedScale: 0.99,
      semanticLabel: [l.recordBadge, title, if (showExercise) date, ?s.equipmentName, ...lines].join(', '),
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: SwSpace.md, vertical: SwSpace.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const RecordBadge(),
              const SizedBox(width: SwSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(title, style: sw.text.subheading, maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                        if (showExercise) ...[
                          const SizedBox(width: SwSpace.sm),
                          Text(date, style: sw.text.caption.copyWith(color: sw.colors.muted)),
                        ],
                      ],
                    ),
                    if (s.equipmentName != null)
                      Text(s.equipmentName!, style: sw.text.caption.copyWith(color: sw.colors.muted)),
                    const SizedBox(height: SwSpace.xxs),
                    for (final line in lines) Text(line, style: sw.text.numberS.copyWith(color: sw.colors.ink)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Region names, used by the check-in sheet's soreness groups.
String regionLabel(String region, AppLocalizations l) => switch (region) {
      'upper' => l.regionUpper,
      'lower' => l.regionLower,
      _ => l.regionCore,
    };
