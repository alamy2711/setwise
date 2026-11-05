import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/time/clock.dart';
import '../../dev_catalog/data/synthetic_history.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../exercises/application/exercise_providers.dart';
import '../../exercises/domain/exercise.dart';
import '../../history/presentation/history_screen.dart';
import '../../recovery/presentation/today_card.dart';
import '../../templates/presentation/train_templates_section.dart';
import '../../workout/application/workout_actions.dart';
import '../../workout/application/workout_providers.dart';
import '../../workout/domain/workout.dart';
import '../../workout/presentation/workout_format.dart';

/// Train tab: the workout in progress (or a way to start one), pinned exercises and the last few
/// workouts.
class TrainScreen extends ConsumerWidget {
  const TrainScreen({super.key});

  /// Debug only: five years of generated workouts, for looking at Progress with real volume.
  /// Refuses when any workout exists, so it can never mix with a real log.
  Future<void> _fillSampleHistory(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final db = ref.read(appDatabaseProvider);
    final existing = await db.customSelect('SELECT COUNT(*) AS n FROM workout_sessions').getSingle();
    if (!context.mounted) return;
    if (existing.read<int>('n') > 0) {
      SwToast.show(context, message: l.devSampleHistoryRefused, tone: SwToastTone.negative);
      return;
    }
    final stats = await generateSyntheticHistory(db, end: ref.read(clockProvider).now());
    if (context.mounted) SwToast.show(context, message: l.devSampleHistoryDone('$stats'));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final active = ref.watch(activeSessionProvider);
    final history = ref.watch(historyProvider).value ?? const [];
    final pinned = ref.watch(pinnedIdsProvider).value ?? const [];
    final all = ref.watch(exercisesProvider(const ExerciseQuery())).value ?? const [];
    final byId = {for (final e in all) e.id: e};
    final pinnedExercises = [for (final id in pinned) ?byId[id]];

    return SwScrollPage(
      title: l.trainTitle,
      leading: Padding(
        padding: const EdgeInsets.only(left: SwSpace.md, right: SwSpace.md),
        child: SetwiseMark(size: 28, semanticLabel: l.appName),
      ),
      actions: [
        SwIconButton(icon: LucideIcons.notebookPen, semanticLabel: l.noteNotebook, onPressed: () => context.push(Routes.notes)),
        SwIconButton(icon: LucideIcons.settings, semanticLabel: l.actionSettings, onPressed: () => context.push(Routes.settings)),
        const SizedBox(width: SwSpace.xs),
      ],
      slivers: [
        SliverToBoxAdapter(
          child: SwGutter(
            top: SwSpace.lg,
            child: switch (active) {
              AsyncData(value: final session?) => _ActiveCard(session: session),
              AsyncData() => _StartCard(firstTime: history.isEmpty),
              AsyncError() => SwErrorBlock(message: l.genericError),
              _ => const SizedBox(height: 120),
            },
          ),
        ),
        const SliverToBoxAdapter(child: TrainTemplatesSection()),
        const SliverToBoxAdapter(child: RecoveryTodayCard()),
        if (pinnedExercises.isNotEmpty) ...[
          SliverToBoxAdapter(child: SwSectionHeader(title: l.trainPinned)),
          SliverToBoxAdapter(
            child: SwGutter(
              child: SwCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (var i = 0; i < pinnedExercises.length; i++) ...[
                      if (i > 0) const SwDivider(),
                      SwListRow(
                        title: pinnedExercises[i].displayName,
                        trailing: Icon(LucideIcons.chevronRight, size: SwSize.icon, color: sw.colors.faint),
                        onTap: () => context.push(Routes.exercisePath(pinnedExercises[i].id)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
        if (history.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: SwSectionHeader(
              title: l.trainRecent,
              actionLabel: history.length > 3 ? l.trainSeeAll : null,
              onAction: () => context.go(Routes.history),
            ),
          ),
          SliverToBoxAdapter(
            child: SwGutter(
              child: SwCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (var i = 0; i < history.length && i < 3; i++) ...[
                      if (i > 0) const SwDivider(),
                      SessionSummaryRow(summary: history[i]),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
        if (kDebugMode) ...[
          SliverToBoxAdapter(child: SwSectionHeader(title: l.designSystem)),
          SliverToBoxAdapter(
            child: SwGutter(
              child: SwCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    SwListRow(
                      title: l.designSystem,
                      subtitle: l.designSystemSubtitle,
                      trailing: Icon(LucideIcons.chevronRight, size: SwSize.icon, color: sw.colors.faint),
                      onTap: () => context.push(Routes.catalog),
                    ),
                    const SwDivider(),
                    SwListRow(
                      title: 'Workout logging preview',
                      subtitle: 'Fixture data, not saved',
                      trailing: Icon(LucideIcons.chevronRight, size: SwSize.icon, color: sw.colors.faint),
                      onTap: () => context.push(Routes.workoutPreview),
                    ),
                    const SwDivider(),
                    SwListRow(
                      title: l.devSampleHistory,
                      subtitle: l.devSampleHistorySubtitle,
                      onTap: () => _fillSampleHistory(context, ref),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _StartCard extends ConsumerWidget {
  const _StartCard({required this.firstTime});

  final bool firstTime;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return SwCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (firstTime) SwEmptyState(title: l.trainEmptyTitle, message: l.trainEmptyMessage),
          Padding(
            padding: EdgeInsets.fromLTRB(SwSpace.xl, firstTime ? 0 : SwSpace.xl, SwSpace.xl, SwSpace.xl),
            child: SwButton(
              label: l.startWorkout,
              icon: LucideIcons.play,
              expand: true,
              onPressed: () async {
                await ref.read(workoutActionsProvider).startOrResume();
                if (context.mounted) await context.push(Routes.workout);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveCard extends ConsumerWidget {
  const _ActiveCard({required this.session});

  final WorkoutSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final taxonomy = ref.watch(exerciseTaxonomyProvider).value;
    final categories = ref.watch(sessionCategoriesProvider(session.id)).value ?? const [];
    final minutes = ref.watch(clockProvider).now().difference(session.startedAt).inMinutes;
    return SwCard(
      onTap: () => context.push(Routes.workout),
      semanticLabel: l.workoutResume,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.workoutInProgress, style: sw.text.caption.copyWith(color: sw.colors.muted)),
          const SizedBox(height: SwSpace.xxs),
          Text(sessionTitle(session.title, categories, taxonomy, l), style: sw.text.heading),
          const SizedBox(height: SwSpace.xs),
          Text(
            '${l.workoutElapsed(minutes)} · ${l.workoutSetsCount(session.completedSets)}',
            style: sw.text.numberS.copyWith(color: sw.colors.muted),
          ),
          const SizedBox(height: SwSpace.lg),
          SwButton(
            label: l.workoutResume,
            icon: LucideIcons.play,
            expand: true,
            onPressed: () => context.push(Routes.workout),
          ),
        ],
      ),
    );
  }
}
