import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/router.dart';
import '../../../core/design_system/components/home_components.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../exercises/application/exercise_providers.dart';
import '../../train/application/glance_providers.dart';
import '../../workout/application/workout_providers.dart';
import '../../workout/domain/workout.dart';
import '../../workout/presentation/workout_format.dart';

/// Finished workouts: a month of training days at the top, then every workout by week, each with
/// the muscles it worked and its duration, sets and volume.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  /// The month the calendar shows, as its first day. Null: the current month.
  DateTime? _month;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final history = ref.watch(historyProvider);
    final now = ref.watch(clockProvider).now();
    final month = _month ?? DateTime(now.year, now.month);

    return SwScrollPage(
      title: l.historyTitle,
      actions: [
        SwIconButton(
          icon: SwIcons.trash2,
          semanticLabel: l.historyTrash,
          color: sw.colors.faint,
          onPressed: () => context.push(Routes.trash),
        ),
        const SizedBox(width: SwSpace.xs),
      ],
      slivers: [
        ...history.when(
          loading: () => [const SliverToBoxAdapter(child: SizedBox.shrink())],
          error: (e, _) => [
            SliverToBoxAdapter(child: SwGutter(top: SwSpace.lg, child: SwErrorBlock(message: l.genericError))),
          ],
          data: (sessions) {
            final calendar = SliverToBoxAdapter(
              child: SwGutter(
                top: SwSpace.md,
                child: MonthCalendarCard(
                  month: month,
                  onMonth: (m) => setState(() => _month = m),
                ),
              ),
            );
            if (sessions.isEmpty) {
              return [
                calendar,
                SliverToBoxAdapter(
                  child: SwGutter(
                    top: SwSpace.md,
                    child: SwCard(
                      padding: EdgeInsets.zero,
                      child: SwEmptyState(title: l.historyEmptyTitle, message: l.historyEmptyMessage),
                    ),
                  ),
                ),
              ];
            }
            final weeks = groupByWeek(sessions, firstWeekday: _firstWeekday(context));
            return [
              calendar,
              SliverList.builder(
                itemCount: weeks.length,
                itemBuilder: (context, i) {
                  final week = weeks[i];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      HomeSectionTitle(
                        title: weekTitle(week.start, now, l),
                        trailing: Padding(
                          padding: const EdgeInsets.only(right: SwSpace.md),
                          child: Text(
                            l.homeV2WorkoutsCount(week.sessions.length),
                            style: sw.text.caption.copyWith(color: sw.colors.muted),
                          ),
                        ),
                      ),
                      for (final s in week.sessions)
                        SwGutter(bottom: SwSpace.sm, child: SessionCard(summary: s)),
                    ],
                  );
                },
              ),
            ];
          },
        ),
      ],
    );
  }
}

int _firstWeekday(BuildContext context) => (MaterialLocalizations.of(context).firstDayOfWeekIndex + 6) % 7 + 1;

/// Sessions grouped by the local day they started on, using each session's recorded offset.
List<({DateTime day, List<SessionSummary> sessions})> groupByDay(List<SessionSummary> sessions) {
  final out = <({DateTime day, List<SessionSummary> sessions})>[];
  for (final s in sessions) {
    final local = sessionLocalStart(s.startedAt, s.utcOffsetMinutes);
    final day = DateTime(local.year, local.month, local.day);
    if (out.isNotEmpty && out.last.day == day) {
      out.last.sessions.add(s);
    } else {
      out.add((day: day, sessions: [s]));
    }
  }
  return out;
}

/// Sessions (newest first) grouped by the week they started in. [start] is the week's first day.
List<({DateTime start, List<SessionSummary> sessions})> groupByWeek(
  List<SessionSummary> sessions, {
  int firstWeekday = DateTime.monday,
}) {
  final out = <({DateTime start, List<SessionSummary> sessions})>[];
  for (final s in sessions) {
    final local = sessionLocalStart(s.startedAt, s.utcOffsetMinutes);
    final start = weekOf(DateTime(local.year, local.month, local.day), firstWeekday: firstWeekday).first;
    if (out.isNotEmpty && out.last.start == start) {
      out.last.sessions.add(s);
    } else {
      out.add((start: start, sessions: [s]));
    }
  }
  return out;
}

/// "This week", "Last week", or "24 Feb – 2 Mar".
String weekTitle(DateTime start, DateTime now, AppLocalizations l) {
  final thisWeek = weekOf(now, firstWeekday: start.weekday).first;
  if (start == thisWeek) return l.homeV2ThisWeek;
  if (start == DateTime(thisWeek.year, thisWeek.month, thisWeek.day - 7)) return l.homeV2LastWeek;
  final end = DateTime(start.year, start.month, start.day + 6);
  final f = DateFormat(start.year == now.year ? 'd MMM' : 'd MMM y', l.localeName);
  return '${f.format(start)} – ${f.format(end)}';
}

/// Duration in minutes and volume as a short figure with its unit: (9.8, t) or (840, kg).
({String value, String unit}) volumeFigure(double kg, AppLocalizations l) {
  if (kg < 1000) return (value: NumberFormat.decimalPattern(l.localeName).format(kg.round()), unit: l.unitKg);
  final t = kg / 1000;
  final f = NumberFormat.decimalPattern(l.localeName)..maximumFractionDigits = t < 100 ? 1 : 0;
  return (value: f.format(t), unit: l.homeV2UnitTonnes);
}

/// A month of training days: each day trained is filled with the accent, deeper the more sets,
/// today is ringed. Tapping a trained day opens its workout.
class MonthCalendarCard extends ConsumerWidget {
  const MonthCalendarCard({super.key, required this.month, required this.onMonth});

  final DateTime month;
  final ValueChanged<DateTime> onMonth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final c = sw.colors;
    final now = ref.watch(clockProvider).now();
    final today = DateTime(now.year, now.month, now.day);
    final days = ref.watch(trainingDaysProvider);
    final first = _firstWeekday(context);
    final lead = (month.weekday - first + 7) % 7;
    final length = DateTime(month.year, month.month + 1, 0).day;
    final cells = ((lead + length) / 7).ceil() * 7;
    final inMonth = [for (var d = 1; d <= length; d++) DateTime(month.year, month.month, d)];
    final count = inMonth.fold(0, (n, d) => n + (days[d]?.length ?? 0));
    final isCurrent = month.year == now.year && month.month == now.month;
    final letter = DateFormat('EEEEE', l.localeName);
    final dayName = DateFormat('EEEE d MMMM', l.localeName);
    final firstLogged = days.keys.fold<DateTime?>(null, (a, b) => a == null || b.isBefore(a) ? b : a);
    final canBack = firstLogged != null && DateTime(firstLogged.year, firstLogged.month).isBefore(month);

    return SwCard(
      padding: const EdgeInsets.fromLTRB(SwSpace.md, SwSpace.sm, SwSpace.xs, SwSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const SizedBox(width: SwSpace.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        DateFormat('MMMM y', l.localeName).format(month),
                        style: sw.text.label.copyWith(color: c.muted),
                      ),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('$count', style: sw.text.numberL.copyWith(color: count > 0 ? c.accent : c.faint)),
                        const SizedBox(width: SwSpace.xs + 2),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Text(l.homeV2WorkoutsWord(count), style: sw.text.caption.copyWith(color: c.muted)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SwIconButton(
                icon: SwIcons.chevronLeft,
                semanticLabel: l.homeV2PreviousMonth,
                filled: true,
                onPressed: canBack ? () => onMonth(DateTime(month.year, month.month - 1)) : null,
              ),
              SwIconButton(
                icon: SwIcons.chevronRight,
                semanticLabel: l.homeV2NextMonth,
                filled: true,
                onPressed: isCurrent ? null : () => onMonth(DateTime(month.year, month.month + 1)),
              ),
            ],
          ),
          const SizedBox(height: SwSpace.sm),
          ExcludeSemantics(
            child: Row(
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Text(
                      letter.format(DateTime(2024, 1, first + i)),
                      textAlign: TextAlign.center,
                      style: sw.text.caption.copyWith(color: c.faint),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: SwSpace.xs),
          for (var row = 0; row < cells ~/ 7; row++)
            Row(
              children: [
                for (var col = 0; col < 7; col++)
                  Expanded(
                    child: Builder(builder: (context) {
                      final n = row * 7 + col - lead + 1;
                      if (n < 1 || n > length) return const SizedBox(height: 39);
                      final d = DateTime(month.year, month.month, n);
                      final sessions = days[d];
                      final sets = sessions?.fold(0, (a, s) => a + s.completedSets) ?? 0;
                      return _DayCell(
                        day: n,
                        trained: sessions != null,
                        heat: (sets / 25).clamp(0.6, 1.0),
                        today: d == today,
                        future: d.isAfter(today),
                        semanticLabel: [
                          dayName.format(d),
                          if (sessions != null) l.homeV2WorkoutsCount(sessions.length),
                        ].join(', '),
                        onTap: sessions == null ? null : () => context.push(Routes.sessionPath(sessions.last.id)),
                      );
                    }),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.trained,
    required this.heat,
    required this.today,
    required this.future,
    required this.semanticLabel,
    this.onTap,
  });

  final int day;
  final bool trained;
  final double heat;
  final bool today;
  final bool future;
  final String semanticLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    final fill = trained ? c.accent.withValues(alpha: heat) : const Color(0x00000000);
    final fg = trained ? c.onAccent : (future ? c.faint : c.muted);
    final cell = Padding(
      padding: const EdgeInsets.all(2.5),
      child: Container(
        height: 34,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: SwRadius.smAll,
          border: today ? Border.all(color: c.accent, width: 2) : null,
        ),
        alignment: Alignment.center,
        child: Text(
          '$day',
          style: sw.text.numberS.copyWith(color: today && !trained ? c.accent : fg, fontWeight: FontWeight.w700),
        ),
      ),
    );
    if (onTap == null) return Semantics(label: semanticLabel, excludeSemantics: true, child: cell);
    return SwPressable(onTap: onTap, borderRadius: SwRadius.smAll, semanticLabel: semanticLabel, child: cell);
  }
}

/// One workout as a card: the muscles it worked, its title and when, and three big numbers.
class SessionCard extends ConsumerWidget {
  const SessionCard({super.key, required this.summary});

  final SessionSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final taxonomy = ref.watch(exerciseTaxonomyProvider).value;
    final heat = ref.watch(sessionHeatProvider(summary.id)).value ?? const {};
    final now = ref.watch(clockProvider).now();
    final s = summary;
    final local = sessionLocalStart(s.startedAt, s.utcOffsetMinutes);
    final title = sessionTitle(s.title, s.categoryIds, taxonomy, l);
    final when = '${formatDay(local, now, l)} · ${formatTime(local, l)}';
    final volume = volumeFigure(s.volumeKg, l);
    final minutes = s.duration?.inMinutes;
    return SwCard(
      onTap: () => context.push(Routes.sessionPath(s.id)),
      semanticLabel: [
        title,
        when,
        if (minutes != null) l.historyMinutes(minutes),
        l.workoutSetsCount(s.completedSets),
        if (s.volumeKg > 0) formatVolume(s.volumeKg, l),
      ].join(', '),
      padding: const EdgeInsets.all(SwSpace.md),
      child: Row(
        children: [
          HomeHeatThumb(heat: heat, size: 92, width: 92),
          const SizedBox(width: SwSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: sw.text.subheading.copyWith(fontWeight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(when, style: sw.text.caption.copyWith(color: sw.colors.muted), maxLines: 1),
                const SizedBox(height: SwSpace.sm),
                Row(
                  children: [
                    Expanded(child: HomeStat(value: minutes == null ? '–' : '$minutes', unit: l.homeV2UnitMin)),
                    Expanded(child: HomeStat(value: '${s.completedSets}', unit: l.homeV2SetsWord(s.completedSets))),
                    if (s.volumeKg > 0)
                      Expanded(flex: 1, child: HomeStat(value: volume.value, unit: volume.unit))
                    else
                      const Spacer(),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One workout as a compact row: the muscles it worked, title and day, duration and sets.
class SessionSummaryRow extends ConsumerWidget {
  const SessionSummaryRow({super.key, required this.summary, this.onTap, this.trailing});

  final SessionSummary summary;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final taxonomy = ref.watch(exerciseTaxonomyProvider).value;
    final heat = ref.watch(sessionHeatProvider(summary.id)).value ?? const {};
    final now = ref.watch(clockProvider).now();
    final s = summary;
    final local = sessionLocalStart(s.startedAt, s.utcOffsetMinutes);
    final title = sessionTitle(s.title, s.categoryIds, taxonomy, l);
    final day = formatDay(local, now, l);
    final minutes = s.duration?.inMinutes;
    return SwPressable(
      onTap: onTap ?? () => context.push(Routes.sessionPath(s.id)),
      borderRadius: SwRadius.lgAll,
      pressedScale: 0.99,
      semanticLabel: [
        title,
        day,
        if (minutes != null) l.historyMinutes(minutes),
        l.workoutSetsCount(s.completedSets),
      ].join(', '),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(SwSpace.md, SwSpace.sm, SwSpace.md, SwSpace.sm),
        child: Row(
          children: [
            HomeHeatThumb(heat: heat, size: 52),
            const SizedBox(width: SwSpace.md),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: sw.text.bodyStrong, maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(
                    day,
                    style: sw.text.caption.copyWith(color: sw.colors.muted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: SwSpace.sm),
            trailing ??
                Flexible(
                  flex: 2,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerEnd,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (minutes != null) ...[
                          HomeStat(value: '$minutes', unit: l.homeV2UnitMin),
                          const SizedBox(width: SwSpace.md),
                        ],
                        HomeStat(value: '${s.completedSets}', unit: l.homeV2SetsWord(s.completedSets)),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
