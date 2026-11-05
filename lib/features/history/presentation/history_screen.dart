import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../exercises/application/exercise_providers.dart';
import '../../workout/application/workout_providers.dart';
import '../../workout/domain/workout.dart';
import '../../workout/presentation/workout_format.dart';

/// Finished workouts by day, newest first. Two sessions on one day are listed separately.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final history = ref.watch(historyProvider);
    final now = ref.watch(clockProvider).now();

    return SwScrollPage(
      title: l.historyTitle,
      actions: [
        SwIconButton(icon: LucideIcons.trash2, semanticLabel: l.historyTrash, onPressed: () => context.push(Routes.trash)),
        const SizedBox(width: SwSpace.xs),
      ],
      slivers: [
        ...history.when(
          loading: () => [const SliverToBoxAdapter(child: SizedBox.shrink())],
          error: (e, _) => [
            SliverToBoxAdapter(child: SwGutter(top: SwSpace.lg, child: SwErrorBlock(message: l.genericError))),
          ],
          data: (sessions) {
            if (sessions.isEmpty) {
              return [
                SliverToBoxAdapter(
                  child: SwGutter(
                    top: SwSpace.lg,
                    child: SwCard(
                      padding: EdgeInsets.zero,
                      child: SwEmptyState(title: l.historyEmptyTitle, message: l.historyEmptyMessage),
                    ),
                  ),
                ),
              ];
            }
            final days = groupByDay(sessions);
            return [
              SliverList.builder(
                itemCount: days.length,
                itemBuilder: (context, i) {
                  final day = days[i];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SwSectionHeader(title: formatDay(day.day, now, l)),
                      SwGutter(
                        child: SwCard(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              for (var j = 0; j < day.sessions.length; j++) ...[
                                if (j > 0) const SwDivider(),
                                SessionSummaryRow(summary: day.sessions[j]),
                              ],
                            ],
                          ),
                        ),
                      ),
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

/// One workout: title, then "6:05 PM · 52 min · 14 sets · 9,840 kg", then the exercises.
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
    final s = summary;
    final local = sessionLocalStart(s.startedAt, s.utcOffsetMinutes);
    final meta = [
      formatTime(local, l),
      if (s.duration != null) l.historyMinutes(s.duration!.inMinutes),
      l.workoutSetsCount(s.completedSets),
      if (s.volumeKg > 0) formatVolume(s.volumeKg, l),
    ].join(' · ');
    return SwPressable(
      onTap: onTap ?? () => context.push(Routes.sessionPath(s.id)),
      borderRadius: SwRadius.lgAll,
      pressedScale: 0.99,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: SwSpace.lg, vertical: SwSpace.md),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(sessionTitle(s.title, s.categoryIds, taxonomy, l), style: sw.text.bodyStrong),
                  const SizedBox(height: SwSpace.xxs),
                  Text(meta, style: sw.text.numberS.copyWith(color: sw.colors.muted)),
                  if (s.exerciseNames.isNotEmpty) ...[
                    const SizedBox(height: SwSpace.xxs),
                    Text(
                      s.exerciseNames.join(', '),
                      style: sw.text.caption.copyWith(color: sw.colors.faint),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            trailing ?? Icon(LucideIcons.chevronRight, size: SwSize.icon, color: sw.colors.faint),
          ],
        ),
      ),
    );
  }
}
