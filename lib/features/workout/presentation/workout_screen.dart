import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../exercises/application/exercise_providers.dart';
import '../../exercises/presentation/exercise_picker_sheet.dart';
import '../../templates/presentation/template_sheets.dart';
import '../application/workout_actions.dart';
import '../application/workout_providers.dart';
import '../domain/workout.dart';
import 'exercise_list_sheet.dart';
import 'focus_exercise_page.dart';
import 'workout_format.dart';
import 'workout_rest.dart';
import 'workout_sheets.dart';

/// The workout in progress, one exercise at a time. It lives in the database (D7): leaving this
/// screen, killing the app or rebooting loses nothing, and the Train tab offers to resume it.
class WorkoutScreen extends ConsumerStatefulWidget {
  const WorkoutScreen({super.key});

  @override
  ConsumerState<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends ConsumerState<WorkoutScreen> {
  bool _wakelock = false;

  @override
  void dispose() {
    if (_wakelock) unawaited(WakelockPlus.disable());
    super.dispose();
  }

  void _applyWakelock(bool on) {
    if (on == _wakelock) return;
    _wakelock = on;
    unawaited((on ? WakelockPlus.enable() : WakelockPlus.disable()).catchError((Object _) {}));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final active = ref.watch(activeSessionProvider);
    ref.listen(settingsProvider, (_, next) => _applyWakelock(next.value?.keepScreenOn ?? false));
    _applyWakelock(ref.read(settingsProvider).value?.keepScreenOn ?? false);

    final back = SwIconButton(
      icon: SwIcons.chevronDown,
      semanticLabel: l.workoutMinimize,
      onPressed: () => context.canPop() ? context.pop() : context.go(Routes.train),
    );

    return Scaffold(
      backgroundColor: sw.colors.ground,
      body: active.when(
        loading: () => const SizedBox.shrink(),
        error: (e, _) => SwScrollPage(
          title: l.workoutTitleFallback,
          leading: back,
          slivers: [SliverToBoxAdapter(child: SwGutter(top: SwSpace.lg, child: SwErrorBlock(message: l.genericError)))],
        ),
        data: (session) {
          if (session == null) {
            return SwScrollPage(
              title: l.workoutTitleFallback,
              leading: back,
              slivers: [
                SliverToBoxAdapter(
                  child: SwGutter(
                    top: SwSpace.lg,
                    child: SwCard(
                      padding: EdgeInsets.zero,
                      child: SwEmptyState(title: l.workoutNoneActiveTitle, message: l.workoutNoneActiveMessage),
                    ),
                  ),
                ),
              ],
            );
          }
          return _ActiveWorkout(session: session, back: back);
        },
      ),
    );
  }
}

class _ActiveWorkout extends ConsumerStatefulWidget {
  const _ActiveWorkout({required this.session, required this.back});

  final WorkoutSession session;
  final Widget back;

  @override
  ConsumerState<_ActiveWorkout> createState() => _ActiveWorkoutState();
}

class _ActiveWorkoutState extends ConsumerState<_ActiveWorkout> {
  PageController? _pages;

  /// The exercise on screen, by id, so reordering or removing others keeps it in view.
  String? _currentId;
  int _lastIndex = 0;

  WorkoutSession get session => widget.session;

  @override
  void dispose() {
    _pages?.dispose();
    super.dispose();
  }

  /// Where to land on open: the first exercise with a set still to do.
  int _initialIndex(List<SessionExercise> exercises) {
    final i = exercises.indexWhere((e) => e.sets.isEmpty || e.sets.any((s) => !s.completed));
    return i < 0 ? exercises.length - 1 : i;
  }

  int _resolveIndex() {
    final exercises = session.exercises;
    if (exercises.isEmpty) return 0;
    var i = exercises.indexWhere((e) => e.id == _currentId);
    if (i < 0) {
      i = _currentId == null ? _initialIndex(exercises) : _lastIndex.clamp(0, exercises.length - 1);
      _currentId = exercises[i].id;
    }
    _lastIndex = i;
    return i;
  }

  void _goTo(int index, {bool animate = true}) {
    final exercises = session.exercises;
    if (index < 0 || index >= exercises.length) return;
    setState(() => _currentId = exercises[index].id);
    final pages = _pages;
    if (pages == null || !pages.hasClients) return;
    final duration = SwMotion.duration(context, SwMotion.slow);
    if (!animate || duration == Duration.zero || (pages.page ?? 0).round() == index) {
      pages.jumpToPage(index);
    } else {
      unawaited(pages.animateToPage(index, duration: duration, curve: SwMotion.emphasized));
    }
  }

  /// After a tick in a superset, move to the next exercise of the round that still has a set to do.
  void _afterComplete(SessionExercise entry) {
    final key = entry.supersetKey;
    if (key == null || !mounted) return;
    final exercises = session.exercises;
    final group = [for (var i = 0; i < exercises.length; i++) if (exercises[i].supersetKey == key) i];
    final at = group.indexWhere((i) => exercises[i].id == entry.id);
    if (at < 0) return;
    for (var step = 1; step < group.length; step++) {
      final i = group[(at + step) % group.length];
      if (exercises[i].sets.any((s) => !s.completed)) return _goTo(i);
    }
  }

  Future<void> _openList(int index) async {
    final result = await showExerciseListSheet(context, session.id, index);
    if (!mounted) return;
    switch (result) {
      case GoToExercise(:final index):
        _goTo(index, animate: false);
      case AddExerciseRequest():
        await _add();
      case null:
        break;
    }
  }

  Future<void> _add() async {
    final id = await addExerciseFlow(context, ref, session.id);
    if (id != null && mounted) setState(() => _currentId = id);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final taxonomy = ref.watch(exerciseTaxonomyProvider).value;
    final categories = ref.watch(sessionCategoriesProvider(session.id)).value ?? const [];
    final exercises = session.exercises;
    final index = _resolveIndex();
    final pages = _pages ??= PageController(initialPage: index);
    if (pages.hasClients && (pages.page ?? index).round() != index && !pages.position.isScrollingNotifier.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && pages.hasClients) pages.jumpToPage(_resolveIndex());
      });
    }

    return SafeArea(
      child: Column(
        children: [
          _TopBar(
            title: sessionTitle(session.title, categories, taxonomy, l),
            startedAt: session.startedAt,
            back: widget.back,
            onMenu: () => _workoutMenu(context),
            onFinish: () => _finish(context),
          ),
          Expanded(
            child: exercises.isEmpty
                ? _EmptyWorkout(onAdd: _add)
                : PageView.builder(
                    controller: pages,
                    itemCount: exercises.length,
                    onPageChanged: (i) {
                      if (i < exercises.length) setState(() => _currentId = exercises[i].id);
                    },
                    itemBuilder: (context, i) => FocusExercisePage(
                      key: ValueKey(exercises[i].id),
                      session: session,
                      entry: exercises[i],
                      index: i,
                      onPrevious: i > 0 ? () => _goTo(i - 1) : null,
                      onNext: i < exercises.length - 1 ? () => _goTo(i + 1) : null,
                      onOpenList: () => _openList(i),
                      onCompleted: _afterComplete,
                      onFinish: () => _finish(context),
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(SwSpace.gutter, 0, SwSpace.gutter, SwSpace.md),
            child: WorkoutRest(session: session),
          ),
        ],
      ),
    );
  }

  Future<void> _finish(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final actions = ref.read(workoutActionsProvider);
    final done = session.completedSets;
    if (done == 0) {
      final discard = await showSwConfirm(
        context: context,
        title: l.workoutFinishNothingTitle,
        message: l.workoutFinishNothingMessage,
        confirmLabel: l.workoutDiscard,
        cancelLabel: l.actionCancel,
        destructive: true,
      );
      if (!discard) return;
      await actions.discard(session.id);
      if (context.mounted) context.go(Routes.train);
      return;
    }
    final ok = await showSwConfirm(
      context: context,
      title: l.workoutFinishTitle,
      message: [
        l.workoutFinishMessage(done),
        if (session.exercises.any((e) => e.sets.any((x) => !x.completed))) l.workoutFinishUnticked,
      ].join(' '),
      confirmLabel: l.workoutFinish,
      cancelLabel: l.actionCancel,
    );
    if (!ok) return;
    unawaited(HapticFeedback.heavyImpact());
    await actions.finish(session.id);
    // Straight to the finished workout; its back arrow falls through to History.
    if (context.mounted) context.go(Routes.sessionPath(session.id));
  }

  Future<void> _workoutMenu(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final repo = ref.read(workoutRepositoryProvider);
    final action = await showActionSheet<String>(
      context,
      title: l.workoutOptions,
      actions: [
        (value: 'add', label: l.workoutAddExercise, icon: SwIcons.plus, destructive: false),
        (value: 'rename', label: l.workoutRename, icon: SwIcons.pencil, destructive: false),
        (value: 'notes', label: l.workoutNotes, icon: SwIcons.stickyNote, destructive: false),
        (value: 'template', label: l.templateSaveAs, icon: SwIcons.layoutTemplate, destructive: false),
        (value: 'discard', label: l.workoutDiscard, icon: SwIcons.trash2, destructive: true),
      ],
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case 'add':
        await _add();
      case 'rename':
        final t = await editTextSheet(
          context,
          title: l.workoutRename,
          label: l.workoutNameLabel,
          helper: l.workoutNameHelper,
          initial: session.title,
          maxLines: 1,
        );
        if (t != null) await repo.updateSessionInfo(session.id, title: t);
      case 'notes':
        final t = await editTextSheet(
          context,
          title: l.workoutNotes,
          label: l.workoutNotesLabel,
          initial: session.notes,
        );
        if (t != null) await repo.updateSessionInfo(session.id, notes: t);
      case 'template':
        await saveAsTemplateFlow(context, ref, session);
      case 'discard':
        final done = session.completedSets;
        final ok = await showSwConfirm(
          context: context,
          title: l.workoutDiscardTitle,
          message: done == 0 ? l.workoutDiscardEmpty : l.workoutDiscardTrash(done),
          confirmLabel: l.workoutDiscard,
          cancelLabel: l.actionCancel,
          destructive: true,
        );
        if (!ok) return;
        await ref.read(workoutActionsProvider).discard(session.id);
        if (context.mounted) context.go(Routes.train);
    }
  }
}

/// Opens the picker and adds the chosen exercise, or creates one first. Returns the new entry's
/// id. Shared with the history editor so past workouts can gain an exercise too.
Future<String?> addExerciseFlow(BuildContext context, WidgetRef ref, String sessionId) async {
  final result = await showExercisePicker(context);
  if (result == null || !context.mounted) return null;
  final String? exerciseId = switch (result) {
    PickedExercise(:final exerciseId) => exerciseId,
    CreateExerciseRequest(:final name) => await context.push<String>(Routes.exerciseNew, extra: name),
  };
  if (exerciseId == null) return null;
  return ref.read(workoutActionsProvider).addExercise(sessionId, exerciseId);
}

// -------------------------------------------------------------------------------------------------
// Top bar: minimise, title and clock, options, Finish

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.title,
    required this.startedAt,
    required this.back,
    required this.onMenu,
    required this.onFinish,
  });

  final String title;
  final DateTime startedAt;
  final Widget back;
  final VoidCallback onMenu;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    return Padding(
      padding: const EdgeInsets.fromLTRB(SwSpace.xs, SwSpace.xs, SwSpace.md, 0),
      child: Row(
        children: [
          back,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: sw.text.caption.copyWith(color: sw.colors.muted),
                ),
                _Elapsed(startedAt: startedAt),
              ],
            ),
          ),
          SwIconButton(icon: SwIcons.ellipsis, semanticLabel: l.workoutOptions, onPressed: onMenu),
          const SizedBox(width: SwSpace.xs),
          SwButton(
            label: l.workoutFinish,
            variant: SwButtonVariant.secondary,
            size: SwButtonSize.compact,
            onPressed: onFinish,
          ),
        ],
      ),
    );
  }
}

/// The workout clock. Only this ticks every second.
class _Elapsed extends ConsumerStatefulWidget {
  const _Elapsed({required this.startedAt});

  final DateTime startedAt;

  @override
  ConsumerState<_Elapsed> createState() => _ElapsedState();
}

class _ElapsedState extends ConsumerState<_Elapsed> {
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

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final elapsed = ref.watch(clockProvider).now().difference(widget.startedAt);
    final text = formatClock(elapsed.isNegative ? Duration.zero : elapsed);
    return Semantics(
      label: l.workoutElapsed(elapsed.inMinutes),
      excludeSemantics: true,
      child: Text(text, style: sw.text.numberM.copyWith(fontSize: 20, height: 1.15)),
    );
  }
}

// -------------------------------------------------------------------------------------------------
// Empty workout

class _EmptyWorkout extends StatelessWidget {
  const _EmptyWorkout({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final c = sw.colors;
    return Padding(
      padding: const EdgeInsets.all(SwSpace.gutter),
      child: Center(
        child: SwPressable(
          onTap: onAdd,
          borderRadius: SwRadius.lgAll,
          semanticLabel: l.workoutAddExercise,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: SwSpace.xl, vertical: SwSpace.x4),
            decoration: BoxDecoration(color: c.surface, borderRadius: SwRadius.lgAll),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: SwIcon(SwIcons.plus, size: 44, color: c.onAccent, strokeWidth: 2.2),
                ),
                const SizedBox(height: SwSpace.xl),
                Text(l.workoutAddExercise, style: sw.text.title, textAlign: TextAlign.center),
                const SizedBox(height: SwSpace.sm),
                Text(
                  l.workoutEmptyMessage,
                  style: sw.text.body.copyWith(color: c.muted),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
