import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/time/clock.dart';
import '../../../core/units/load.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../exercises/application/exercise_providers.dart';
import '../../history/presentation/history_screen.dart';
import '../../settings/domain/settings.dart';
import '../../workout/application/workout_providers.dart';
import '../../workout/domain/workout.dart';
import '../../workout/presentation/workout_format.dart';
import '../application/progress_providers.dart';
import '../domain/records.dart';
import 'period_bar.dart';
import 'progress_charts.dart';
import 'progress_format.dart';
import '../../insights/presentation/insights_section.dart';

/// The overview's slivers, below the Overview/Exercises switch.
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
        const SliverToBoxAdapter(child: SwGutter(top: SwSpace.sm, child: PeriodBar())),
        ...switch (data) {
          AsyncValue(value: final d?) => _sections(context, ref, d),
          AsyncError() => [
              SliverToBoxAdapter(child: SwGutter(top: SwSpace.md, child: SwErrorBlock(message: l.genericError))),
            ],
          _ => [
              SliverToBoxAdapter(
                child: SwGutter(
                  top: SwSpace.md,
                  child: Semantics(label: l.loadingLabel, child: const SwSkeleton(width: double.infinity, height: 180)),
                ),
              ),
            ],
        },
      ],
    );
  }

  List<Widget> _sections(BuildContext context, WidgetRef ref, OverviewData d) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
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
      SliverToBoxAdapter(child: SwGutter(top: SwSpace.sm, child: _Totals(data: d, unit: unit))),
      SliverToBoxAdapter(
        child: SwGutter(
          top: SwSpace.sm,
          child: Text(l.statFootnote, style: sw.text.caption.copyWith(color: sw.colors.faint)),
        ),
      ),
      if (d.bucketSize == null)
        SliverToBoxAdapter(child: _DayWorkouts(data: d))
      else
        SliverToBoxAdapter(child: _ActivitySection(data: d, unit: unit)),
      SliverToBoxAdapter(child: _ConsistencySection(data: d)),
      if (d.muscles.isNotEmpty) SliverToBoxAdapter(child: _MusclesSection(data: d)),
      if (d.mostTrained.isNotEmpty) SliverToBoxAdapter(child: _MostTrained(data: d)),
      SliverToBoxAdapter(child: _MostImproved(data: d, unit: unit)),
      SliverToBoxAdapter(child: _Records(data: d, unit: unit)),
    ];
  }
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

    final cells = <_Stat>[
      _Stat(l.statWorkouts, grouped.format(t.workouts), formatChange(t.workouts, p?.workouts)),
      _Stat(l.statVolume, formatVolumeIn(t.volumeKg, unit, l), formatChange(massIn(t.volumeKg, unit), p == null ? null : massIn(p.volumeKg, unit))),
      _Stat(l.statSets, grouped.format(t.sets), formatChange(t.sets, p?.sets)),
      _Stat(l.statReps, grouped.format(t.reps), formatChange(t.reps, p?.reps)),
      if (t.averageDuration != null)
        _Stat(
          l.statAverageTime,
          formatMinutes(t.averageDuration!, l),
          p?.averageDuration == null ? null : formatChange(t.averageDuration!.inMinutes, p!.averageDuration!.inMinutes),
          neutral: true,
        ),
      if (t.perWeek != null)
        _Stat(
          l.statPerWeek,
          formatMassNumber(t.perWeek!),
          p?.perWeek == null ? null : formatChange(t.perWeek!, p!.perWeek, decimals: 1),
        ),
    ];

    return SwCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, c) {
              final columns = c.maxWidth >= 480 ? 3 : 2;
              final w = (c.maxWidth - SwSpace.lg * (columns - 1)) / columns;
              return Wrap(
                spacing: SwSpace.lg,
                runSpacing: SwSpace.lg,
                children: [for (final cell in cells) SizedBox(width: w, child: _StatView(stat: cell))],
              );
            },
          ),
          if (p != null && prevPeriod != null) ...[
            const SizedBox(height: SwSpace.md),
            Text(
              l.periodComparedWith(formatPeriod(prevPeriod, now, l)),
              style: sw.text.caption.copyWith(color: sw.colors.muted),
            ),
          ],
        ],
      ),
    );
  }
}

class _Stat {
  const _Stat(this.label, this.value, this.change, {this.neutral = false});

  final String label;
  final String value;
  final String? change;

  /// Longer workouts aren't better or worse, so the change isn't coloured.
  final bool neutral;
}

class _StatView extends StatelessWidget {
  const _StatView({required this.stat});

  final _Stat stat;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final change = stat.change;
    final up = change != null && change.startsWith('+');
    return Semantics(
      container: true,
      label: '${stat.label}: ${stat.value}${change == null ? '' : ', $change'}',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(stat.label, style: sw.text.caption.copyWith(color: sw.colors.muted)),
            const SizedBox(height: SwSpace.xxs),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(stat.value, style: sw.text.numberL, maxLines: 1),
            ),
            if (change != null)
              Text(
                change,
                style: sw.text.numberS.copyWith(
                  color: stat.neutral ? sw.colors.muted : (up ? sw.colors.positive : sw.colors.negative),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// -------------------------------------------------------------------------------------------------
// Sections

/// A titled card in the overview: heading, optional one-line help, content.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.help, this.padding = const EdgeInsets.all(SwSpace.lg)});

  final String title;
  final String? help;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwSectionHeader(title: title),
        if (help != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(SwSpace.gutter, 0, SwSpace.gutter, SwSpace.sm),
            child: Text(help!, style: sw.text.caption.copyWith(color: sw.colors.muted)),
          ),
        SwGutter(child: SwCard(padding: padding, child: child)),
      ],
    );
  }
}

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
    final measure = widget.data.totals.volumeKg > 0 ? _measure : (_measure == ActivityMeasure.volume ? ActivityMeasure.sets : _measure);
    return _Section(
      title: switch (measure) {
        ActivityMeasure.volume => l.chartVolume,
        ActivityMeasure.sets => l.chartSets,
        ActivityMeasure.workouts => l.chartWorkouts,
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwSegmented<ActivityMeasure>(
            segments: [
              if (widget.data.totals.volumeKg > 0) (ActivityMeasure.volume, l.chartVolume),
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
    final sessions = [for (final s in ref.watch(historyProvider).value ?? const <SessionSummary>[]) if (ids.contains(s.id)) s];
    return _Section(
      title: l.statWorkouts,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < sessions.length; i++) ...[
            if (i > 0) const SwDivider(),
            SessionSummaryRow(summary: sessions[i]),
          ],
        ],
      ),
    );
  }
}

class _ConsistencySection extends StatelessWidget {
  const _ConsistencySection({required this.data});

  final OverviewData data;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final c = data.consistency;
    return _Section(
      title: l.consistencyTitle,
      help: l.consistencyHelp,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(l.consistencyWeeks(c.trainedWeeks, c.weeks.length), style: sw.text.numberL, maxLines: 1),
                ),
              ),
              const SizedBox(width: SwSpace.md),
              Text(l.consistencyStreak(c.streak), style: sw.text.label.copyWith(color: c.streak > 0 ? sw.colors.ink : sw.colors.muted)),
            ],
          ),
          const SizedBox(height: SwSpace.lg),
          consistencyChart(context, c),
        ],
      ),
    );
  }
}

class _MusclesSection extends ConsumerStatefulWidget {
  const _MusclesSection({required this.data});

  final OverviewData data;

  @override
  ConsumerState<_MusclesSection> createState() => _MusclesSectionState();
}

class _MusclesSectionState extends ConsumerState<_MusclesSection> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final taxonomy = ref.watch(exerciseTaxonomyProvider).value;
    final muscles = widget.data.muscles;
    final top = muscles.first.sets;
    final total = muscles.fold(0.0, (n, m) => n + m.sets);
    final shown = _all ? muscles : muscles.take(6).toList();
    final percent = NumberFormat.percentPattern(l.localeName);

    return _Section(
      title: l.musclesTitle,
      help: l.musclesHelp,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          regionRing(context, muscles),
          const SizedBox(height: SwSpace.lg),
          for (final m in shown)
            Semantics(
              container: true,
              label: '${taxonomy?.muscle(m.muscleId)?.name ?? m.muscleId}: ${l.musclesSets(formatMassNumber(m.sets))}',
              child: ExcludeSemantics(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: SwSpace.xs),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(taxonomy?.muscle(m.muscleId)?.name ?? m.muscleId, style: sw.text.body)),
                          Text(formatMassNumber(m.sets), style: sw.text.numberS),
                          SizedBox(
                            width: 48,
                            child: Text(
                              percent.format(m.sets / total),
                              textAlign: TextAlign.right,
                              style: sw.text.numberS.copyWith(color: sw.colors.muted),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: SwSpace.xs),
                      LayoutBuilder(
                        builder: (context, c) => Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            height: 6,
                            width: c.maxWidth * (m.sets / top),
                            decoration: BoxDecoration(color: sw.colors.accent, borderRadius: SwRadius.fullAll),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (muscles.length > 6)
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
    );
  }
}

class _MostTrained extends StatelessWidget {
  const _MostTrained({required this.data});

  final OverviewData data;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    return _Section(
      title: l.mostTrainedTitle,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < data.mostTrained.length; i++) ...[
            if (i > 0) const SwDivider(),
            SwListRow(
              title: data.mostTrained[i].name,
              subtitle: '${l.workoutSetsCount(data.mostTrained[i].sets)} · ${l.progressWorkoutsCount(data.mostTrained[i].sessions)}',
              trailing: Icon(LucideIcons.chevronRight, size: SwSize.icon, color: sw.colors.faint),
              onTap: () => context.push(Routes.exerciseProgressPath(data.mostTrained[i].exerciseId)),
            ),
          ],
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
    final items = data.mostImproved;
    return _Section(
      title: l.mostImprovedTitle,
      help: l.mostImprovedHelp,
      padding: items.isEmpty ? const EdgeInsets.all(SwSpace.lg) : EdgeInsets.zero,
      child: items.isEmpty
          ? Text(l.mostImprovedNone, style: sw.text.body.copyWith(color: sw.colors.muted))
          : Column(
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0) const SwDivider(),
                  SwListRow(
                    title: items[i].first.exerciseName,
                    subtitle: [
                      ?items[i].first.equipmentName,
                      l.mostImprovedChange(formatMass(items[i].first.e1rmKg, unit, l), formatMass(items[i].last.e1rmKg, unit, l)),
                    ].join(' · '),
                    trailing: Text('+${percent.format(items[i].ratio)}', style: sw.text.numberM.copyWith(color: sw.colors.positive)),
                    onTap: () => context.push(Routes.exerciseProgressPath(items[i].first.exerciseId)),
                  ),
                ],
              ],
            ),
    );
  }
}

class _Records extends ConsumerWidget {
  const _Records({required this.data, required this.unit});

  final OverviewData data;
  final LoadUnit unit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final now = ref.watch(clockProvider).now();
    final records = data.records.take(12).toList();
    return _Section(
      title: data.recordsSince == null ? l.recordsTitle : l.recordsRecentTitle,
      help: l.recordsEmptyHelp,
      padding: records.isEmpty ? const EdgeInsets.all(SwSpace.lg) : EdgeInsets.zero,
      child: records.isEmpty
          ? Text(l.recordsEmpty, style: sw.text.body.copyWith(color: sw.colors.muted))
          : Column(
              children: [
                for (var i = 0; i < records.length; i++) ...[
                  if (i > 0) const SwDivider(),
                  RecordRow(records: records[i], unit: unit, now: now),
                ],
              ],
            ),
    );
  }
}

/// One workout's records for one exercise: name and machine, what was broken, the date.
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
    final meta = [
      if (showExercise) formatShortDate(s.localStart, now, l),
      ?s.equipmentName,
    ].join(' · ');
    return SwPressable(
      onTap: () => context.push(Routes.sessionPath(s.sessionId)),
      borderRadius: SwRadius.lgAll,
      pressedScale: 0.99,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: SwSpace.lg, vertical: SwSpace.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(l.recordBadge, style: sw.text.label.copyWith(color: sw.colors.accent)),
                      const SizedBox(width: SwSpace.sm),
                      Expanded(child: Text(title, style: sw.text.bodyStrong, maxLines: 1, overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                  if (meta.isNotEmpty) Text(meta, style: sw.text.caption.copyWith(color: sw.colors.muted)),
                  const SizedBox(height: SwSpace.xxs),
                  for (final line in lines) Text(line, style: sw.text.numberS),
                ],
              ),
            ),
            Icon(LucideIcons.chevronRight, size: SwSize.icon, color: sw.colors.faint),
          ],
        ),
      ),
    );
  }
}

/// Region names for the ring.
String regionLabel(String region, AppLocalizations l) => switch (region) {
      'upper' => l.regionUpper,
      'lower' => l.regionLower,
      _ => l.regionCore,
    };
