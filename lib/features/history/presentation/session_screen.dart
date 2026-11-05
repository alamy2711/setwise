import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../exercises/application/exercise_providers.dart';
import '../../progress/application/progress_providers.dart';
import '../../templates/presentation/template_sheets.dart';
import '../../workout/application/workout_providers.dart';
import '../../workout/domain/workout.dart';
import '../../workout/presentation/session_exercise_card.dart';
import '../../workout/presentation/workout_format.dart';
import '../../workout/presentation/workout_screen.dart';
import '../../workout/presentation/workout_sheets.dart';

/// A finished workout, editable in place: the same ledger as during the workout, compared with
/// the workout before it.
class SessionScreen extends ConsumerWidget {
  const SessionScreen({super.key, required this.sessionId});

  final String sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final session = ref.watch(sessionProvider(sessionId));
    final back = SwIconButton(
      icon: LucideIcons.arrowLeft,
      semanticLabel: l.actionBack,
      onPressed: () => context.canPop() ? context.pop() : context.go(Routes.history),
    );

    return Scaffold(
      backgroundColor: sw.colors.ground,
      body: session.when(
        loading: () => const SizedBox.shrink(),
        error: (e, _) => SwScrollPage(
          title: l.historyTitle,
          leading: back,
          slivers: [SliverToBoxAdapter(child: SwGutter(top: SwSpace.lg, child: SwErrorBlock(message: l.genericError)))],
        ),
        data: (s) {
          if (s == null) {
            return SwScrollPage(
              title: l.historyTitle,
              leading: back,
              slivers: [
                SliverToBoxAdapter(
                  child: SwGutter(
                    top: SwSpace.lg,
                    child: SwCard(child: Text(l.sessionNotFound, style: sw.text.body)),
                  ),
                ),
              ],
            );
          }
          if (s.isActive) {
            // The workout in progress has its own screen.
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (context.mounted) context.pushReplacement(Routes.workout);
            });
            return const SizedBox.shrink();
          }
          return _SessionBody(session: s, back: back);
        },
      ),
    );
  }
}

class _SessionBody extends ConsumerWidget {
  const _SessionBody({required this.session, required this.back});

  final WorkoutSession session;
  final Widget back;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final taxonomy = ref.watch(exerciseTaxonomyProvider).value;
    final categories = ref.watch(sessionCategoriesProvider(session.id)).value ?? const [];
    final now = ref.watch(clockProvider).now();
    final start = sessionLocalStart(session.startedAt, session.utcOffsetMinutes);
    final end = session.endedAt == null ? null : sessionLocalStart(session.endedAt!, session.utcOffsetMinutes);
    final summary = ref.watch(historyProvider).value?.where((h) => h.id == session.id).firstOrNull;
    var records = 0;
    for (final e in session.exercises) {
      records += entryRecords(ref, session, e)?.kinds.length ?? 0;
    }

    final meta = [
      '${formatDay(start, now, l)}, ${formatTime(start, l)}${end == null ? '' : '–${formatTime(end, l)}'}',
      if (end != null) l.historyMinutes(session.endedAt!.difference(session.startedAt).inMinutes),
      l.workoutSetsCount(session.completedSets),
      if (summary != null && summary.volumeKg > 0) formatVolume(summary.volumeKg, l),
      if (records > 0) l.sessionRecords(records),
    ].join(' · ');

    return SwScrollPage(
      title: sessionTitle(session.title, categories, taxonomy, l),
      leading: back,
      actions: [
        SwIconButton(icon: LucideIcons.ellipsis, semanticLabel: l.workoutOptions, onPressed: () => _menu(context, ref)),
        const SizedBox(width: SwSpace.xs),
      ],
      slivers: [
        SliverToBoxAdapter(
          child: SwGutter(
            child: Text(meta, style: sw.text.numberS.copyWith(color: sw.colors.muted)),
          ),
        ),
        if (session.notes != null)
          SliverToBoxAdapter(
            child: SwGutter(top: SwSpace.md, child: SwCard(child: Text(session.notes!, style: sw.text.body))),
          ),
        SliverList.builder(
          itemCount: session.exercises.length,
          itemBuilder: (context, i) => SwGutter(
            top: SwSpace.md,
            child: SessionExerciseCard(
              key: ValueKey(session.exercises[i].id),
              session: session,
              entry: session.exercises[i],
              index: i,
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SwGutter(
            top: SwSpace.lg,
            child: SwButton(
              label: l.workoutAddExercise,
              icon: LucideIcons.plus,
              variant: SwButtonVariant.secondary,
              expand: true,
              onPressed: () => addExerciseFlow(context, ref, session.id),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _menu(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final repo = ref.read(workoutRepositoryProvider);
    final action = await showActionSheet<String>(
      context,
      title: l.workoutOptions,
      actions: [
        (value: 'rename', label: l.workoutRename, icon: LucideIcons.pencil, destructive: false),
        (value: 'notes', label: l.workoutNotes, icon: LucideIcons.stickyNote, destructive: false),
        (value: 'times', label: l.sessionEditTimes, icon: LucideIcons.clock, destructive: false),
        (value: 'template', label: l.templateSaveAs, icon: LucideIcons.layoutTemplate, destructive: false),
        (value: 'delete', label: l.sessionDelete, icon: LucideIcons.trash2, destructive: true),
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
      case 'times':
        await _editTimes(context, ref);
      case 'template':
        await saveAsTemplateFlow(context, ref, session);
      case 'delete':
        await repo.moveToTrash(session.id);
        if (!context.mounted) return;
        SwToast.show(
          context,
          message: l.sessionDeleted,
          actionLabel: l.actionUndo,
          onAction: () => unawaited(repo.restoreFromTrash(session.id)),
        );
        context.pop();
    }
  }

  /// Start and end, picked as a date and two times. The duration is kept when only the start
  /// moves, so correcting a wrong day doesn't stretch the workout.
  Future<void> _editTimes(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final start = session.startedAt;
    final end = session.endedAt ?? start;
    final date = await showDatePicker(
      context: context,
      initialDate: start,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (date == null || !context.mounted) return;
    final startTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(start),
      helpText: l.sessionStarted,
    );
    if (startTime == null || !context.mounted) return;
    final newStart = DateTime(date.year, date.month, date.day, startTime.hour, startTime.minute);
    final endTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(newStart.add(end.difference(start))),
      helpText: l.sessionEnded,
    );
    if (endTime == null) return;
    var newEnd = DateTime(date.year, date.month, date.day, endTime.hour, endTime.minute);
    if (!newEnd.isAfter(newStart)) newEnd = newEnd.add(const Duration(days: 1)); // past midnight
    await ref.read(workoutRepositoryProvider).updateSessionInfo(session.id, startedAt: newStart, endedAt: newEnd);
  }
}
