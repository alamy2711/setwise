import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/design_system/components/home_components.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../dev_catalog/data/synthetic_history.dart';
import '../../exercises/application/exercise_providers.dart';
import '../../exercises/presentation/exercise_thumb.dart';
import '../../history/presentation/history_screen.dart';
import '../../recovery/presentation/today_card.dart';
import '../../templates/presentation/train_templates_section.dart';
import '../../workout/application/workout_actions.dart';
import '../../workout/application/workout_providers.dart';
import '../../workout/domain/workout.dart';
import '../../workout/presentation/workout_format.dart';
import '../application/glance_providers.dart';
import 'week_strip.dart';

/// Train tab: what to do now. The week at a glance, today's check-in, templates to start in one
/// tap, pinned exercises and the last few workouts, with Start (or Resume) under the thumb.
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

  Future<void> _debugMenu(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final picked = await showSwSheet<int>(
      context: context,
      title: l.designSystem,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: SwSpace.lg + MediaQuery.paddingOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SwListRow(title: l.designSystem, onTap: () => Navigator.of(context).pop(0)),
            SwListRow(title: 'Workout logging preview', onTap: () => Navigator.of(context).pop(1)),
            SwListRow(title: l.devSampleHistory, onTap: () => Navigator.of(context).pop(2)),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    switch (picked) {
      case 0:
        unawaited(context.push(Routes.catalog));
      case 1:
        unawaited(context.push(Routes.workoutPreview));
      case 2:
        await _fillSampleHistory(context, ref);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final active = ref.watch(activeSessionProvider);
    final history = ref.watch(historyProvider).value ?? const [];
    final pinned = ref.watch(pinnedIdsProvider).value ?? const [];
    final byId = ref.watch(exercisesByIdProvider);
    final pinnedExercises = [for (final id in pinned) ?byId[id]];
    final ground = sw.colors.ground;

    return ColoredBox(
      color: ground,
      child: Stack(
        children: [
          CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: SwTopBar(
                  title: l.trainTitle,
                  leading: Padding(
                    padding: const EdgeInsets.only(left: SwSpace.md, right: SwSpace.md),
                    child: SetwiseMark(size: 28, color: sw.colors.accent, semanticLabel: l.appName),
                  ),
                  actions: [
                    if (kDebugMode)
                      SwIconButton(
                        icon: SwIcons.layoutTemplate,
                        semanticLabel: l.designSystem,
                        color: sw.colors.faint,
                        onPressed: () => _debugMenu(context, ref),
                      ),
                    SwIconButton(
                      icon: SwIcons.notebookPen,
                      semanticLabel: l.noteNotebook,
                      onPressed: () => context.push(Routes.notes),
                    ),
                    SwIconButton(
                      icon: SwIcons.settings,
                      semanticLabel: l.actionSettings,
                      onPressed: () => context.push(Routes.settings),
                    ),
                    const SizedBox(width: SwSpace.xs),
                  ],
                ),
              ),
              if (active case AsyncError())
                SliverToBoxAdapter(child: SwGutter(top: SwSpace.md, child: SwErrorBlock(message: l.genericError))),
              const SliverToBoxAdapter(child: SwGutter(top: SwSpace.md, child: WeekStripCard())),
              const SliverToBoxAdapter(child: RecoveryTodayCard()),
              const SliverToBoxAdapter(child: TrainTemplatesSection()),
              if (pinnedExercises.isNotEmpty) ...[
                SliverToBoxAdapter(child: HomeSectionTitle(title: l.trainPinned)),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 108,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: SwSpace.gutter),
                      itemCount: pinnedExercises.length,
                      separatorBuilder: (_, _) => const SizedBox(width: SwSpace.md),
                      itemBuilder: (context, i) {
                        final e = pinnedExercises[i];
                        return SwPressable(
                          onTap: () => context.push(Routes.exercisePath(e.id)),
                          borderRadius: SwRadius.mdAll,
                          semanticLabel: e.displayName,
                          child: SizedBox(
                            width: 72,
                            child: Column(
                              children: [
                                ExerciseThumb(exercise: e, size: 64),
                                const SizedBox(height: SwSpace.xs),
                                Text(
                                  e.displayName,
                                  style: sw.text.caption.copyWith(color: sw.colors.muted),
                                  maxLines: 2,
                                  textAlign: TextAlign.center,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
              if (history.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: HomeSectionTitle(
                    title: l.trainRecent,
                    actionLabel: l.trainSeeAll,
                    onAction: () => context.go(Routes.history),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SwGutter(
                    child: SwCard(
                      padding: const EdgeInsets.symmetric(vertical: SwSpace.xs),
                      child: Column(
                        children: [
                          for (var i = 0; i < history.length && i < 3; i++) ...[
                            if (i > 0) const SwDivider(indent: 76),
                            SessionSummaryRow(summary: history[i]),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              // Room for the Start button floating over the end of the list.
              const SliverToBoxAdapter(child: SizedBox(height: SwSize.button + SwSpace.x4 + SwSpace.lg)),
            ],
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.paddingOf(context).top,
            child: ColoredBox(color: ground),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [ground.withValues(alpha: 0), ground, ground],
                  stops: const [0, 0.35, 1],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(SwSpace.gutter, SwSpace.xxl, SwSpace.gutter, SwSpace.md),
                child: switch (active) {
                  AsyncData(value: final session?) => _ResumeButton(session: session),
                  AsyncData() => const _StartButton(),
                  _ => const SizedBox(height: SwSize.button),
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StartButton extends ConsumerWidget {
  const _StartButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return HomeActionButton(
      label: l.startWorkout,
      icon: SwIcons.play,
      onPressed: () async {
        await ref.read(workoutActionsProvider).startOrResume();
        if (context.mounted) await context.push(Routes.workout);
      },
    );
  }
}

/// The workout in progress, under the thumb: what it is, the exercise being done and the time
/// running.
class _ResumeButton extends ConsumerStatefulWidget {
  const _ResumeButton({required this.session});

  final WorkoutSession session;

  @override
  ConsumerState<_ResumeButton> createState() => _ResumeButtonState();
}

class _ResumeButtonState extends ConsumerState<_ResumeButton> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  /// The first exercise with sets still to tick, else the last one.
  SessionExercise? get _current {
    final exercises = widget.session.exercises;
    return exercises.where((e) => e.sets.any((s) => !s.completed)).firstOrNull ?? exercises.lastOrNull;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final c = sw.colors;
    final session = widget.session;
    final taxonomy = ref.watch(exerciseTaxonomyProvider).value;
    final categories = ref.watch(sessionCategoriesProvider(session.id)).value ?? const [];
    final title = sessionTitle(session.title, categories, taxonomy, l);
    final elapsed = ref.watch(clockProvider).now().difference(session.startedAt);
    final current = _current;
    final exercise = current == null ? null : ref.watch(exercisesByIdProvider)[current.exerciseId];
    final clock = formatClock(elapsed.isNegative ? Duration.zero : elapsed);

    return HomeActionButton(
      label: l.workoutResume,
      semanticLabel: '${l.workoutResume}, $title, $clock',
      onPressed: () => context.push(Routes.workout),
      leading: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(color: c.surface, shape: BoxShape.circle),
        clipBehavior: Clip.antiAlias,
        alignment: Alignment.center,
        child: exercise == null
            ? SwIcon(SwIcons.play, size: SwSize.icon, color: c.ink)
            : ExerciseThumb(exercise: exercise, size: 48),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 110),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(clock, style: sw.text.numberM.copyWith(color: c.onAccent, fontSize: 20), maxLines: 1),
                ),
                Text(
                  title,
                  style: sw.text.caption.copyWith(color: c.onAccent.withValues(alpha: 0.8)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
