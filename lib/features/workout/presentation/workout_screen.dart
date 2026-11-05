import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/notifications/rest_notifications.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../exercises/application/exercise_providers.dart';
import '../../exercises/presentation/exercise_picker_sheet.dart';
import '../../templates/presentation/template_sheets.dart';
import '../application/workout_actions.dart';
import '../application/workout_providers.dart';
import '../domain/workout.dart';
import 'session_exercise_card.dart';
import 'workout_format.dart';
import 'workout_sheets.dart';

/// The workout in progress. It lives in the database (D7): leaving this screen, killing the app
/// or rebooting loses nothing, and the Train tab offers to resume it.
class WorkoutScreen extends ConsumerStatefulWidget {
  const WorkoutScreen({super.key});

  @override
  ConsumerState<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends ConsumerState<WorkoutScreen> {
  Timer? _minuteTick;
  bool _wakelock = false;

  @override
  void initState() {
    super.initState();
    // The subtitle shows whole minutes, so a coarse tick is enough.
    _minuteTick = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _minuteTick?.cancel();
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
      icon: LucideIcons.chevronDown,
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

class _ActiveWorkout extends ConsumerWidget {
  const _ActiveWorkout({required this.session, required this.back});

  final WorkoutSession session;
  final Widget back;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final now = ref.watch(clockProvider).now();
    final taxonomy = ref.watch(exerciseTaxonomyProvider).value;
    final categories = ref.watch(sessionCategoriesProvider(session.id)).value ?? const [];
    final elapsed = now.difference(session.startedAt);
    final exercises = session.exercises;

    return Column(
      children: [
        Expanded(
          child: SwScrollPage(
            title: sessionTitle(session.title, categories, taxonomy, l),
            subtitle: l.workoutElapsed(elapsed.inMinutes),
            leading: back,
            actions: [
              SwIconButton(
                icon: LucideIcons.ellipsis,
                semanticLabel: l.workoutOptions,
                onPressed: () => _workoutMenu(context, ref),
              ),
              Padding(
                padding: const EdgeInsets.only(right: SwSpace.md, left: SwSpace.xs),
                child: SwButton(
                  label: l.workoutFinish,
                  variant: SwButtonVariant.accent,
                  size: SwButtonSize.compact,
                  onPressed: () => _finish(context, ref),
                ),
              ),
            ],
            bottomPadding: 140,
            slivers: [
              if (exercises.isEmpty)
                SliverToBoxAdapter(
                  child: SwGutter(
                    top: SwSpace.md,
                    child: SwCard(
                      padding: EdgeInsets.zero,
                      child: SwEmptyState(title: l.workoutEmptyTitle, message: l.workoutEmptyMessage),
                    ),
                  ),
                ),
              SliverList.builder(
                itemCount: exercises.length,
                itemBuilder: (context, i) {
                  final e = exercises[i];
                  final groupStart = e.supersetKey != null && (i == 0 || exercises[i - 1].supersetKey != e.supersetKey);
                  final inGroupAfterFirst = e.supersetKey != null && !groupStart;
                  return SwGutter(
                    top: inGroupAfterFirst ? SwSpace.xs : SwSpace.md,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (groupStart) _SupersetLabel(label: l.supersetLabel),
                        SessionExerciseCard(key: ValueKey(e.id), session: session, entry: e, index: i),
                      ],
                    ),
                  );
                },
              ),
              SliverToBoxAdapter(
                child: SwGutter(
                  top: SwSpace.lg,
                  child: SwButton(
                    label: l.workoutAddExercise,
                    icon: LucideIcons.plus,
                    variant: exercises.isEmpty ? SwButtonVariant.primary : SwButtonVariant.secondary,
                    expand: true,
                    onPressed: () => addExerciseFlow(context, ref, session.id),
                  ),
                ),
              ),
            ],
          ),
        ),
        _RestBar(session: session),
      ],
    );
  }

  Future<void> _finish(BuildContext context, WidgetRef ref) async {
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

  Future<void> _workoutMenu(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final repo = ref.read(workoutRepositoryProvider);
    final action = await showActionSheet<String>(
      context,
      title: l.workoutOptions,
      actions: [
        (value: 'rename', label: l.workoutRename, icon: LucideIcons.pencil, destructive: false),
        (value: 'notes', label: l.workoutNotes, icon: LucideIcons.stickyNote, destructive: false),
        (value: 'template', label: l.templateSaveAs, icon: LucideIcons.layoutTemplate, destructive: false),
        (value: 'discard', label: l.workoutDiscard, icon: LucideIcons.trash2, destructive: true),
      ],
    );
    if (action == null || !context.mounted) return;
    switch (action) {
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
        final t = await editTextSheet(context, title: l.workoutNotes, label: l.workoutNotesLabel, initial: session.notes);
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

/// Opens the picker and adds the chosen exercise, or creates one first. Shared with the history
/// editor so past workouts can gain an exercise too.
Future<void> addExerciseFlow(BuildContext context, WidgetRef ref, String sessionId) async {
  final result = await showExercisePicker(context);
  if (result == null || !context.mounted) return;
  final String? exerciseId = switch (result) {
    PickedExercise(:final exerciseId) => exerciseId,
    CreateExerciseRequest(:final name) => await context.push<String>(Routes.exerciseNew, extra: name),
  };
  if (exerciseId == null) return;
  await ref.read(workoutActionsProvider).addExercise(sessionId, exerciseId);
}

class _SupersetLabel extends StatelessWidget {
  const _SupersetLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    return Padding(
      padding: const EdgeInsets.only(left: SwSpace.sm, bottom: SwSpace.xs),
      child: Row(
        children: [
          Icon(LucideIcons.link, size: 14, color: sw.colors.muted),
          const SizedBox(width: SwSpace.xs),
          Text(label, style: sw.text.caption.copyWith(color: sw.colors.muted)),
        ],
      ),
    );
  }
}

/// The rest countdown. Its end time is stored with the session, so it survives the app being
/// killed; only this bar ticks every second.
class _RestBar extends ConsumerStatefulWidget {
  const _RestBar({required this.session});

  final WorkoutSession session;

  @override
  ConsumerState<_RestBar> createState() => _RestBarState();
}

class _RestBarState extends ConsumerState<_RestBar> with WidgetsBindingObserver {
  Timer? _tick;
  bool _resumed = true;

  /// The end time already handled, so a slow database round trip can't announce it twice.
  DateTime? _handledEnd;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tick = Timer.periodic(const Duration(milliseconds: 250), (_) => _onTick());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tick?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _resumed = state == AppLifecycleState.resumed;

  DateTime? get _ends => widget.session.restTimerEndsAt;

  void _onTick() {
    final ends = _ends;
    if (ends == null || !mounted) return;
    final now = ref.read(clockProvider).now();
    if (!now.isBefore(ends)) {
      if (_handledEnd == ends) return;
      _handledEnd = ends;
      // Rest is over while we're watching: say so here. In the background the notification does.
      if (_resumed) {
        unawaited(HapticFeedback.heavyImpact());
        SwToast.show(context, message: AppLocalizations.of(context).restOver, tone: SwToastTone.positive);
        unawaited(ref.read(restNotificationsProvider).cancel());
      }
      unawaited(ref.read(workoutRepositoryProvider).clearRestTimer(widget.session.id));
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final ends = _ends;
    final now = ref.watch(clockProvider).now();
    final remaining = ends?.difference(now);
    final visible = remaining != null && remaining > Duration.zero;
    final total = widget.session.restTimerTotal ?? const Duration(seconds: 90);
    final actions = ref.read(workoutActionsProvider);
    final text = restNotificationText(l);

    return AnimatedSize(
      duration: SwMotion.duration(context, SwMotion.base),
      curve: SwMotion.emphasized,
      child: !visible
          ? const SizedBox(width: double.infinity)
          : Container(
              decoration: BoxDecoration(
                color: sw.colors.surface,
                border: Border(top: BorderSide(color: sw.colors.line)),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: (remaining.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0),
                        child: Container(height: 3, color: sw.colors.accent),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(SwSpace.gutter, SwSpace.sm, SwSpace.sm, SwSpace.sm),
                      child: Row(
                        children: [
                          Semantics(
                            container: true,
                            label: '${l.restLabel} ${formatClock(remaining + const Duration(milliseconds: 999))}',
                            excludeSemantics: true,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(l.restLabel, style: sw.text.caption.copyWith(color: sw.colors.muted)),
                                Text(formatClock(remaining + const Duration(milliseconds: 999)), style: sw.text.numberL),
                              ],
                            ),
                          ),
                          const Spacer(),
                          Semantics(
                            label: l.restLess,
                            excludeSemantics: true,
                            button: true,
                            child: SwButton(
                              label: '−15',
                              variant: SwButtonVariant.secondary,
                              size: SwButtonSize.compact,
                              onPressed: () => actions.adjustRest(widget.session, const Duration(seconds: -15), text),
                            ),
                          ),
                          const SizedBox(width: SwSpace.sm),
                          Semantics(
                            label: l.restMore,
                            excludeSemantics: true,
                            button: true,
                            child: SwButton(
                              label: '+15',
                              variant: SwButtonVariant.secondary,
                              size: SwButtonSize.compact,
                              onPressed: () => actions.adjustRest(widget.session, const Duration(seconds: 15), text),
                            ),
                          ),
                          const SizedBox(width: SwSpace.xs),
                          SwButton(
                            label: l.restSkip,
                            variant: SwButtonVariant.ghost,
                            size: SwButtonSize.compact,
                            onPressed: () => actions.skipRest(widget.session.id),
                          ),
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
