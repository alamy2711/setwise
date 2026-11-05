import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/notifications/rest_notifications.dart';
import '../../../core/units/load.dart';
import '../../../core/units/number_format.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/domain/settings.dart';
import '../application/workout_actions.dart';
import '../../equipment/application/equipment_providers.dart';
import '../application/workout_providers.dart';
import '../domain/workout.dart';
import 'workout_format.dart';

RestNotificationText restNotificationText(AppLocalizations l) => RestNotificationText(
  runningChannel: l.restChannelRunning,
  doneChannel: l.restChannelDone,
  runningTitle: l.restRunningTitle,
  doneTitle: l.restOver,
  doneBody: l.restDoneBody,
);

/// A sheet of actions. Returns the chosen value, or null if dismissed.
Future<T?> showActionSheet<T>(
  BuildContext context, {
  required String title,
  required List<({T value, String label, IconData icon, bool destructive})> actions,
}) {
  return showSwSheet<T>(
    context: context,
    title: title,
    builder: (context) {
      final sw = context.sw;
      return Padding(
        padding: EdgeInsets.only(bottom: SwSpace.lg + MediaQuery.paddingOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final a in actions)
              SwListRow(
                title: a.label,
                leading: Icon(a.icon, size: SwSize.icon, color: a.destructive ? sw.colors.negative : sw.colors.muted),
                onTap: () => Navigator.of(context).pop(a.value),
              ),
          ],
        ),
      );
    },
  );
}

({T value, String label, IconData icon, bool destructive}) _a<T>(
  T value,
  String label,
  IconData icon, {
  bool destructive = false,
}) => (value: value, label: label, icon: icon, destructive: destructive);

// -------------------------------------------------------------------------------------------------
// Machine

/// Chooses the machine for this entry: linked machines first, then any other equipment, "no
/// machine", or a new one. A machine picked for the first time is linked to the exercise.
Future<void> pickMachine(BuildContext context, WidgetRef ref, SessionExercise entry) async {
  final l = AppLocalizations.of(context);
  const none = '';
  const create = '+';
  final picked = await showSwSheet<String>(
    context: context,
    title: l.exerciseMenuChangeMachine,
    builder: (context) => Consumer(
      builder: (context, ref, _) {
        final sw = context.sw;
        final linked = ref.watch(linkedEquipmentProvider(entry.exerciseId)).value ?? const [];
        final all = ref.watch(equipmentListProvider(false)).value ?? const [];
        final linkedIds = {for (final m in linked) m.equipment.id};
        Widget check(String? id) => id == entry.equipmentId || (id == none && entry.equipmentId == null)
            ? Icon(LucideIcons.check, size: SwSize.icon, color: sw.colors.accent)
            : const SizedBox(width: SwSize.icon);
        return ListView(
          shrinkWrap: true,
          padding: EdgeInsets.only(bottom: SwSpace.lg + MediaQuery.paddingOf(context).bottom),
          children: [
            for (final m in linked)
              SwListRow(
                title: m.equipment.name,
                subtitle: m.setupNotes,
                trailing: check(m.equipment.id),
                onTap: () => Navigator.of(context).pop(m.equipment.id),
              ),
            for (final e in all.where((e) => !linkedIds.contains(e.id)))
              SwListRow(title: e.name, trailing: check(e.id), onTap: () => Navigator.of(context).pop(e.id)),
            SwListRow(title: l.noMachine, trailing: check(none), onTap: () => Navigator.of(context).pop(none)),
            SwListRow(
              title: l.exerciseMenuNewMachine,
              leading: Icon(LucideIcons.plus, size: SwSize.icon, color: sw.colors.muted),
              onTap: () => Navigator.of(context).pop(create),
            ),
          ],
        );
      },
    ),
  );
  if (picked == null || !context.mounted) return;
  String? equipmentId;
  if (picked == create) {
    equipmentId = await context.push<String>(Routes.equipmentNew, extra: entry.exerciseId);
    if (equipmentId == null) return;
  } else {
    equipmentId = picked == none ? null : picked;
  }
  if (equipmentId == entry.equipmentId) return;
  if (equipmentId != null) await ref.read(equipmentRepositoryProvider).link(entry.exerciseId, equipmentId);
  await ref.read(workoutRepositoryProvider).changeEquipment(entry.id, equipmentId);
}

// -------------------------------------------------------------------------------------------------
// Exercise menu

enum _ExerciseAction { machine, copyLast, rest, restDefault, notes, superset, leaveSuperset, up, down, details, remove }

Future<void> showExerciseMenu(
  BuildContext context,
  WidgetRef ref,
  WorkoutSession session,
  SessionExercise entry,
  int index,
  PreviousPerformance? previous,
) async {
  final l = AppLocalizations.of(context);
  final count = session.exercises.length;
  final settings = ref.read(settingsProvider).value ?? const Settings();
  final restSeconds = await ref.read(workoutActionsProvider).restSecondsFor(entry);
  if (!context.mounted) return;
  final action = await showActionSheet<_ExerciseAction>(
    context,
    title: entry.exerciseName,
    actions: [
      _a(_ExerciseAction.machine, l.exerciseMenuChangeMachine, LucideIcons.settings2),
      if (previous != null) _a(_ExerciseAction.copyLast, l.exerciseMenuCopyLast, LucideIcons.copy),
      _a(
        _ExerciseAction.rest,
        '${l.exerciseMenuRest} · ${formatClock(Duration(seconds: restSeconds))}',
        LucideIcons.timer,
      ),
      if (entry.restSeconds != null)
        _a(_ExerciseAction.restDefault, l.restUseDefault(settings.restSeconds), LucideIcons.timerReset),
      _a(_ExerciseAction.notes, l.exerciseMenuNotes, LucideIcons.stickyNote),
      if (index < count - 1) _a(_ExerciseAction.superset, l.exerciseMenuSuperset, LucideIcons.link),
      if (entry.supersetKey != null) _a(_ExerciseAction.leaveSuperset, l.exerciseMenuLeaveSuperset, LucideIcons.unlink),
      if (index > 0) _a(_ExerciseAction.up, l.exerciseMenuMoveUp, LucideIcons.arrowUp),
      if (index < count - 1) _a(_ExerciseAction.down, l.exerciseMenuMoveDown, LucideIcons.arrowDown),
      _a(_ExerciseAction.details, l.exerciseMenuDetails, LucideIcons.info),
      _a(_ExerciseAction.remove, l.exerciseMenuRemove, LucideIcons.trash2, destructive: true),
    ],
  );
  if (action == null || !context.mounted) return;
  final repo = ref.read(workoutRepositoryProvider);
  switch (action) {
    case _ExerciseAction.machine:
      await pickMachine(context, ref, entry);
    case _ExerciseAction.copyLast:
      await repo.copyPrevious(entry.id, previous!);
      if (context.mounted) SwToast.show(context, message: l.copiedLastTime);
    case _ExerciseAction.rest:
      final v = await showSwNumberPad(
        context: context,
        title: l.restSecondsTitle,
        initial: restSeconds.toDouble(),
        unit: l.unitSeconds,
        step: 15,
        allowDecimal: false,
        max: 1800,
        labels: SwNumberPadLabels(
          done: l.actionDone,
          backspace: l.actionBackspace,
          decrease: l.actionDecrease,
          increase: l.actionIncrease,
        ),
      );
      if (v != null && v > 0) await repo.setExerciseRest(entry.id, v.round());
    case _ExerciseAction.restDefault:
      await repo.setExerciseRest(entry.id, null);
    case _ExerciseAction.notes:
      final text = await editTextSheet(
        context,
        title: l.exerciseMenuNotes,
        label: l.sessionNotes,
        initial: entry.notes,
      );
      if (text != null) await repo.setExerciseNotes(entry.id, text);
    case _ExerciseAction.superset:
      await repo.supersetWithNext(entry.id);
    case _ExerciseAction.leaveSuperset:
      await repo.leaveSuperset(entry.id);
    case _ExerciseAction.up:
      await repo.moveExercise(entry.id, index - 1);
    case _ExerciseAction.down:
      await repo.moveExercise(entry.id, index + 1);
    case _ExerciseAction.details:
      await context.push(Routes.exercisePath(entry.exerciseId));
    case _ExerciseAction.remove:
      final snapshot = await repo.removeExercise(entry.id);
      if (context.mounted) {
        SwToast.show(
          context,
          message: l.exerciseRemoved(entry.exerciseName),
          actionLabel: l.actionUndo,
          onAction: () => repo.restoreExercise(snapshot),
        );
      }
  }
}

/// A sheet with one multi-line text field. Returns the text (possibly empty), or null if dismissed.
Future<String?> editTextSheet(
  BuildContext context, {
  required String title,
  required String label,
  String? initial,
  String? helper,
  int maxLines = 4,
}) =>
    showSwSheet<String>(
      context: context,
      title: title,
      builder: (_) => _EditTextSheet(label: label, initial: initial, helper: helper, maxLines: maxLines),
    );

/// The sheet's State owns the controller, so it is disposed only when the sheet has left the tree,
/// not when the sheet's future completes while it is still animating out.
class _EditTextSheet extends StatefulWidget {
  const _EditTextSheet({required this.label, required this.maxLines, this.initial, this.helper});

  final String label;
  final String? initial;
  final String? helper;
  final int maxLines;

  @override
  State<_EditTextSheet> createState() => _EditTextSheetState();
}

class _EditTextSheetState extends State<_EditTextSheet> {
  late final _controller = TextEditingController(text: widget.initial ?? '');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        SwSpace.gutter,
        SwSpace.sm,
        SwSpace.gutter,
        SwSpace.lg + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwTextField(
            label: widget.label,
            controller: _controller,
            helper: widget.helper,
            autofocus: true,
            maxLines: widget.maxLines,
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: SwSpace.lg),
          SwButton(label: l.actionSave, expand: true, onPressed: () => Navigator.of(context).pop(_controller.text)),
        ],
      ),
    );
  }
}

// -------------------------------------------------------------------------------------------------
// Set menu

/// Set details: type, effort, unit, note, duplicate and delete. Edits save as they are made.
Future<void> showSetMenu(
  BuildContext context,
  WidgetRef ref,
  String sessionId,
  SessionExercise entry,
  String setId,
  String badge,
) async {
  final l = AppLocalizations.of(context);
  final repo = ref.read(workoutRepositoryProvider);
  final result = await showSwSheet<String>(
    context: context,
    title: l.setMenuTitle(badge),
    builder: (context) => Consumer(
      builder: (context, ref, _) {
        final sw = context.sw;
        final session = ref.watch(sessionProvider(sessionId)).value;
        final set = session?.exercises.expand((e) => e.sets).where((s) => s.id == setId).firstOrNull;
        if (set == null) return const SizedBox(height: 120);
        Widget label(String text) => Padding(
          padding: const EdgeInsets.fromLTRB(SwSpace.gutter, SwSpace.md, SwSpace.gutter, SwSpace.xs),
          child: Text(text, style: sw.text.label.copyWith(color: sw.colors.muted)),
        );
        Widget chips(List<Widget> children) => SizedBox(
          height: SwSize.touch,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: SwSpace.gutter),
            children: [
              for (final c in children)
                Padding(
                  padding: const EdgeInsets.only(right: SwSpace.sm),
                  child: c,
                ),
            ],
          ),
        );
        const rpeValues = [6.0, 6.5, 7.0, 7.5, 8.0, 8.5, 9.0, 9.5, 10.0];
        return ListView(
          shrinkWrap: true,
          padding: EdgeInsets.only(bottom: SwSpace.lg + MediaQuery.paddingOf(context).bottom),
          children: [
            label(l.setMenuType),
            chips([
              for (final t in SetType.values)
                SwChip(
                  label: t.label(l),
                  selected: set.setType == t,
                  onChanged: (_) => repo.updateSet(setId, SetPatch(setType: t)),
                ),
            ]),
            label(l.setMenuRpe),
            chips([
              SwChip(
                label: l.setMenuNone,
                selected: set.rpe == null,
                onChanged: (_) => repo.updateSet(setId, const SetPatch(clearRpe: true)),
              ),
              for (final v in rpeValues)
                SwChip(
                  label: formatLogNumber(v),
                  selected: set.rpe == v,
                  onChanged: (_) => repo.updateSet(setId, SetPatch(rpe: v)),
                ),
            ]),
            label(l.setMenuRir),
            chips([
              SwChip(
                label: l.setMenuNone,
                selected: set.rir == null,
                onChanged: (_) => repo.updateSet(setId, const SetPatch(clearRir: true)),
              ),
              for (var v = 0; v <= 5; v++)
                SwChip(
                  label: '$v',
                  selected: set.rir == v,
                  onChanged: (_) => repo.updateSet(setId, SetPatch(rir: v)),
                ),
            ]),
            if (entry.trackingType.usesLoad && set.load != null) ...[
              label(l.setMenuUnit),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: SwSpace.gutter),
                child: SwSegmented<LoadUnit>(
                  segments: [for (final u in LoadUnit.values) (u, u.label(l))],
                  value: set.load!.unit,
                  onChanged: (u) => repo.updateSet(setId, SetPatch(load: Load(set.load!.value, u))),
                ),
              ),
            ],
            const SizedBox(height: SwSpace.md),
            SwListRow(
              title: l.setMenuNote,
              subtitle: set.notes,
              leading: Icon(LucideIcons.stickyNote, size: SwSize.icon, color: sw.colors.muted),
              onTap: () => Navigator.of(context).pop('note'),
            ),
            SwListRow(
              title: l.setMenuDuplicate,
              leading: Icon(LucideIcons.copyPlus, size: SwSize.icon, color: sw.colors.muted),
              onTap: () => Navigator.of(context).pop('duplicate'),
            ),
            SwListRow(
              title: l.setMenuDelete,
              leading: Icon(LucideIcons.trash2, size: SwSize.icon, color: sw.colors.negative),
              onTap: () => Navigator.of(context).pop('delete'),
            ),
          ],
        );
      },
    ),
  );
  if (result == null || !context.mounted) return;
  switch (result) {
    case 'note':
      final current = entry.sets.where((s) => s.id == setId).firstOrNull?.notes;
      final text = await editTextSheet(context, title: l.setMenuTitle(badge), label: l.setMenuNote, initial: current);
      if (text != null) await repo.updateSet(setId, SetPatch(notes: text, clearNotes: text.trim().isEmpty));
    case 'duplicate':
      await repo.duplicateSet(setId);
    case 'delete':
      final snapshot = await repo.removeSet(setId);
      if (context.mounted) {
        SwToast.show(
          context,
          message: l.setRemoved,
          actionLabel: l.actionUndo,
          onAction: () => repo.restoreSet(snapshot),
        );
      }
  }
}
