import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/time/clock.dart';
import '../../../core/units/load.dart';
import '../../../core/units/number_format.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../exercises/domain/tracking_type.dart';
import '../../notes/application/notes_providers.dart';
import '../../notes/domain/note.dart';
import '../../progress/application/progress_providers.dart';
import '../../progress/presentation/progress_format.dart';
import '../../settings/domain/settings.dart';
import '../application/workout_actions.dart';
import '../../equipment/application/equipment_providers.dart';
import '../application/workout_providers.dart';
import '../domain/ledger.dart';
import '../domain/workout.dart';
import 'workout_format.dart';
import 'workout_sheets.dart';

/// One exercise of a workout: header, setup note, "last time" line and the set ledger.
///
/// Used for the active workout and for editing a finished one. Every change is written to the
/// database at once; this widget re-renders from the session stream.
class SessionExerciseCard extends ConsumerWidget {
  const SessionExerciseCard({
    super.key,
    required this.session,
    required this.entry,
    required this.index,
  });

  final WorkoutSession session;
  final SessionExercise entry;
  final int index;

  PreviousKey get _prevKey => PreviousKey(
        exerciseId: entry.exerciseId,
        equipmentId: entry.equipmentId,
        sessionId: session.id,
        before: session.isActive ? null : session.startedAt,
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final previous = ref.watch(previousPerformanceProvider(_prevKey)).value;
    final equipment = entry.equipmentId == null ? null : ref.watch(equipmentItemProvider(entry.equipmentId!)).value;
    final machines = ref.watch(linkedEquipmentProvider(entry.exerciseId)).value ?? const [];
    final setupNote = machines.firstWhereOrNull((m) => m.equipment.id == entry.equipmentId)?.setupNotes;
    final noteKey = (exerciseId: entry.exerciseId, equipmentId: entry.equipmentId);
    final pinnedNotes = ref.watch(pinnedNotesForLoggingProvider(noteKey)).value ?? const <Note>[];
    // The setup note and pinned exercise and machine notes carry the pin; this entry's own note
    // carries a sticky note.
    final notes = [
      if (setupNote != null) (setupNote, true),
      for (final n in pinnedNotes) (n.body, true),
      if (entry.notes != null) (entry.notes!, false),
    ];
    final settings = ref.watch(settingsProvider).value ?? const Settings();

    final unit = equipment?.loadUnit ?? settings.defaultUnit;
    final step = equipment?.increment ?? settings.incrementFor(unit);
    final type = entry.trackingType;
    final cols = ledgerColumns(type);
    final rows = buildLedger(entry.sets, previous);
    final now = ref.watch(clockProvider).now();
    final records = entryRecords(ref, session, entry)?.bySet ?? const {};

    final lastLine = previous == null
        ? l.lastTimeNone
        : previous.sameEquipment
            ? l.lastTimeDate(formatShortDate(previous.startedAt, now, l))
            : l.lastTimeOn(previous.equipmentName ?? l.noMachine, formatShortDate(previous.startedAt, now, l));

    var working = 0;
    return SwCard(
      padding: const EdgeInsets.fromLTRB(SwSpace.sm, SwSpace.md, SwSpace.sm, SwSpace.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: SwSpace.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        button: true,
                        child: GestureDetector(
                          onTap: () => context.push(Routes.exercisePath(entry.exerciseId)),
                          child: Text(entry.exerciseName, style: sw.text.subheading),
                        ),
                      ),
                      Semantics(
                        button: true,
                        child: GestureDetector(
                          onTap: () => pickMachine(context, ref, entry),
                          behavior: HitTestBehavior.opaque,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: SwSpace.xxs),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    entry.equipmentName ?? l.noMachine,
                                    style: sw.text.caption.copyWith(color: sw.colors.muted),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: SwSpace.xxs),
                                Icon(LucideIcons.chevronDown, size: 14, color: sw.colors.muted),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SwIconButton(
                  icon: LucideIcons.ellipsis,
                  semanticLabel: l.exerciseOptions,
                  onPressed: () => showExerciseMenu(context, ref, session, entry, index, previous),
                ),
              ],
            ),
          ),
          if (notes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(SwSpace.sm, SwSpace.xxs, SwSpace.sm, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (note, pinned) in notes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: SwSpace.xxs),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Icon(
                              pinned ? LucideIcons.pin : LucideIcons.stickyNote,
                              size: 14,
                              color: sw.colors.muted,
                            ),
                          ),
                          const SizedBox(width: SwSpace.xs + 2),
                          Expanded(child: Text(note, style: sw.text.caption.copyWith(color: sw.colors.muted))),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(SwSpace.sm, SwSpace.xs, SwSpace.sm, SwSpace.sm),
            child: Text(lastLine, style: sw.text.caption.copyWith(color: sw.colors.faint)),
          ),
          SwSetLedgerHeader(
            setLabel: l.setLabel,
            lastLabel: l.lastTimeLabel,
            loadLabel: cols.firstIsDistance ? l.unitKm : (cols.showLoad ? unit.label(l) : null),
            repsLabel: cols.secondIsTime ? l.timeLabel : l.repsLabel,
          ),
          for (var i = 0; i < rows.length; i++)
            Builder(builder: (context) {
              final row = rows[i];
              final s = row.set;
              final badge = switch (s.setType) {
                SetType.warmup => l.setBadgeWarmup,
                SetType.drop => l.setBadgeDrop,
                SetType.failure => l.setBadgeFailure,
                SetType.backoff => l.setBadgeBackoff,
                SetType.working => '${++working}',
              };
              final record = records[s.id];
              final semantics = ledgerSemantics(row, badge, type, l, unit);
              return SwSetRow(
                key: ValueKey(s.id),
                badge: badge,
                recordLabel: record == null ? null : l.recordBadge,
                tone: switch (s.setType) {
                  SetType.warmup => SwSetTone.warmup,
                  SetType.drop => SwSetTone.drop,
                  SetType.failure => SwSetTone.failure,
                  SetType.working || SetType.backoff => SwSetTone.working,
                },
                previous: row.previous == null ? null : formatSetNotation(row.previous!, type, l, columnUnit: unit),
                showLoad: cols.showLoad,
                load: cols.firstIsDistance ? _distanceValue(row) : _loadValue(row, type),
                reps: cols.secondIsTime ? _timeValue(row) : _repsValue(row),
                completed: s.completed,
                completeLabel: l.completeSet,
                semanticSummary: record == null
                    ? semantics
                    : '$semantics ${l.recordSemantic(record.map((k) => recordKindLabel(k, l)).join(', '))}',
                onToggleComplete: () => _toggle(context, ref, row),
                onTapPrevious: row.previous == null || s.completed ? null : () => _copyPrevious(ref, row),
                onTapLoad: () => cols.firstIsDistance ? _editDistance(context, ref, row) : _editLoad(context, ref, row, unit, step),
                onTapReps: () => cols.secondIsTime ? _editTime(context, ref, row) : _editReps(context, ref, row),
                onLongPress: () => showSetMenu(context, ref, session.id, entry, s.id, badge),
              );
            }),
          Padding(
            padding: const EdgeInsets.only(top: SwSpace.xs),
            child: Row(
              children: [
                SwButton(
                  label: l.workoutAddSet,
                  icon: LucideIcons.plus,
                  variant: SwButtonVariant.ghost,
                  size: SwButtonSize.compact,
                  onPressed: () => ref.read(workoutRepositoryProvider).addSet(entry.id),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------------------------
  // Values

  static String _signed(double v) => '${v > 0 ? '+' : '−'}${formatLogNumber(v.abs())}';

  SwSetValue? _loadValue(LedgerRow row, TrackingType type) {
    final value = row.load;
    if (value == null) return null;
    if (row.set.load == null) return SwSetValue(text: formatLogNumber(value.value), isSuggestion: true);
    final d = loadDelta(row.set.load, row.previous?.load, lowerIsBetter: type.lowerLoadIsBetter);
    return SwSetValue(text: formatLogNumber(value.value), delta: d == null ? null : _signed(d.amount), deltaIsBetter: d?.isBetter);
  }

  SwSetValue? _repsValue(LedgerRow row) {
    final value = row.reps;
    if (value == null) return null;
    if (row.set.reps == null) return SwSetValue(text: '$value', isSuggestion: true);
    final d = countDelta(row.set.reps, row.previous?.reps);
    return SwSetValue(text: '$value', delta: d == null ? null : _signed(d.amount), deltaIsBetter: d?.isBetter);
  }

  SwSetValue? _timeValue(LedgerRow row) {
    final value = row.duration;
    if (value == null) return null;
    if (row.set.duration == null) return SwSetValue(text: formatClock(value), isSuggestion: true);
    final d = countDelta(row.set.duration?.inSeconds, row.previous?.duration?.inSeconds);
    return SwSetValue(
      text: formatClock(value),
      delta: d == null ? null : '${d.amount > 0 ? '+' : '−'}${formatClock(Duration(seconds: d.amount.abs().round()))}',
      deltaIsBetter: d?.isBetter,
    );
  }

  SwSetValue? _distanceValue(LedgerRow row) {
    final value = row.distanceM;
    if (value == null) return null;
    if (row.set.distanceM == null) return SwSetValue(text: formatKm(value), isSuggestion: true);
    final d = countDelta(row.set.distanceM, row.previous?.distanceM);
    return SwSetValue(text: formatKm(value), delta: d == null ? null : _signed(d.amount / 1000), deltaIsBetter: d?.isBetter);
  }

  // ---------------------------------------------------------------------------------------------
  // Edits

  SwNumberPadLabels _pad(AppLocalizations l) => SwNumberPadLabels(
        done: l.actionDone,
        backspace: l.actionBackspace,
        decrease: l.actionDecrease,
        increase: l.actionIncrease,
      );

  Future<void> _toggle(BuildContext context, WidgetRef ref, LedgerRow row) async {
    if (row.set.completed) {
      await ref.read(workoutRepositoryProvider).uncompleteSet(row.set.id);
      return;
    }
    await ref.read(workoutActionsProvider).completeSet(
          session: session,
          entry: entry,
          row: row,
          text: restNotificationText(AppLocalizations.of(context)),
        );
  }

  Future<void> _copyPrevious(WidgetRef ref, LedgerRow row) {
    final p = row.previous!;
    return ref.read(workoutRepositoryProvider).updateSet(
          row.set.id,
          SetPatch(load: p.load, reps: p.reps, duration: p.duration, distanceM: p.distanceM),
        );
  }

  Future<void> _editLoad(BuildContext context, WidgetRef ref, LedgerRow row, LoadUnit unit, double step) async {
    final l = AppLocalizations.of(context);
    final setUnit = row.load?.unit ?? unit;
    final v = await showSwNumberPad(
      context: context,
      title: '${entry.exerciseName}, ${setUnit.label(l)}',
      initial: row.load?.value,
      unit: setUnit.label(l),
      step: setUnit == unit ? step : (setUnit == LoadUnit.level ? 1 : 2.5),
      allowDecimal: setUnit != LoadUnit.level,
      max: 2000,
      labels: _pad(l),
    );
    if (v == null) return;
    await ref.read(workoutRepositoryProvider).updateSet(row.set.id, SetPatch(load: Load(v, setUnit)));
  }

  Future<void> _editReps(BuildContext context, WidgetRef ref, LedgerRow row) async {
    final l = AppLocalizations.of(context);
    final v = await showSwNumberPad(
      context: context,
      title: '${entry.exerciseName}, ${l.repsLabel.toLowerCase()}',
      initial: row.reps?.toDouble(),
      allowDecimal: false,
      max: 999,
      labels: _pad(l),
    );
    if (v == null) return;
    await ref.read(workoutRepositoryProvider).updateSet(row.set.id, SetPatch(reps: v.round()));
  }

  Future<void> _editTime(BuildContext context, WidgetRef ref, LedgerRow row) async {
    final l = AppLocalizations.of(context);
    final v = await showSwNumberPad(
      context: context,
      title: l.timeSecondsTitle(entry.exerciseName),
      initial: row.duration?.inSeconds.toDouble(),
      unit: l.unitSeconds,
      step: 5,
      allowDecimal: false,
      max: 86400,
      labels: _pad(l),
    );
    if (v == null) return;
    await ref.read(workoutRepositoryProvider).updateSet(row.set.id, SetPatch(duration: Duration(seconds: v.round())));
  }

  Future<void> _editDistance(BuildContext context, WidgetRef ref, LedgerRow row) async {
    final l = AppLocalizations.of(context);
    final v = await showSwNumberPad(
      context: context,
      title: '${entry.exerciseName}, ${l.unitKm}',
      initial: row.distanceM == null ? null : row.distanceM! / 1000,
      unit: l.unitKm,
      step: 0.1,
      max: 1000,
      labels: _pad(l),
    );
    if (v == null) return;
    await ref.read(workoutRepositoryProvider).updateSet(row.set.id, SetPatch(distanceM: v * 1000));
  }
}
