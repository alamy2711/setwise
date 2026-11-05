import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../equipment/application/equipment_providers.dart';
import '../../notes/application/notes_providers.dart';
import '../../notes/domain/note.dart';
import '../../progress/application/progress_providers.dart';
import '../../progress/presentation/progress_format.dart';
import '../application/workout_providers.dart';
import '../domain/ledger.dart';
import '../domain/workout.dart';
import 'entry_thumb.dart';
import 'set_edits.dart';
import 'workout_format.dart';
import 'workout_sheets.dart';

/// One exercise of a finished workout, as a list card: thumbnail, name and machine, notes, "last
/// time" and the set ledger with big numbers. The workout in progress uses the focus page.
///
/// Every change is written to the database at once; this widget re-renders from the session stream.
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
    final (:unit, :step) = entryLoadStep(ref, entry);
    final type = entry.trackingType;
    final cols = ledgerColumns(type);
    final rows = buildLedger(entry.sets, previous);
    final badges = setBadges(entry.sets, l);
    final now = ref.watch(clockProvider).now();
    final records = entryRecords(ref, session, entry)?.bySet ?? const {};

    final lastLine = previous == null
        ? l.lastTimeNone
        : previous.sameEquipment
            ? l.lastTimeDate(formatShortDate(previous.startedAt, now, l))
            : l.lastTimeOn(previous.equipmentName ?? l.noMachine, formatShortDate(previous.startedAt, now, l));

    return SwCard(
      padding: const EdgeInsets.fromLTRB(SwSpace.sm, SwSpace.md, SwSpace.sm, SwSpace.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: SwSpace.xs),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => context.push(Routes.exercisePath(entry.exerciseId)),
                  child: ExcludeSemantics(child: EntryThumb(exerciseId: entry.exerciseId, size: 52)),
                ),
                const SizedBox(width: SwSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        button: true,
                        child: GestureDetector(
                          onTap: () => context.push(Routes.exercisePath(entry.exerciseId)),
                          child: Text(entry.exerciseName, style: sw.text.heading.copyWith(fontSize: 19)),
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
                                SwIcon(SwIcons.chevronDown, size: 14, color: sw.colors.muted),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SwIconButton(
                  icon: SwIcons.ellipsis,
                  semanticLabel: l.exerciseOptions,
                  onPressed: () => showExerciseMenu(context, ref, session, entry, index, previous),
                ),
              ],
            ),
          ),
          if (notes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(SwSpace.sm, SwSpace.sm, SwSpace.sm, 0),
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
                            child: SwIcon(
                              pinned ? SwIcons.pin : SwIcons.stickyNote,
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
            padding: const EdgeInsets.all(SwSpace.sm),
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
              final badge = badges[i];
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
                load: cols.firstIsDistance ? ledgerDistanceValue(row) : ledgerLoadValue(row, type),
                reps: cols.secondIsTime ? ledgerTimeValue(row) : ledgerRepsValue(row),
                completed: s.completed,
                completeLabel: l.completeSet,
                semanticSummary: record == null
                    ? semantics
                    : '$semantics ${l.recordSemantic(record.map((k) => recordKindLabel(k, l)).join(', '))}',
                onToggleComplete: () => toggleSet(context, ref, session, entry, row),
                onTapPrevious: row.previous == null || s.completed ? null : () => copyPreviousSet(ref, row),
                onTapLoad: () => cols.firstIsDistance
                    ? editDistance(context, ref, entry, row)
                    : editLoad(context, ref, entry, row, unit, step),
                onTapReps: () =>
                    cols.secondIsTime ? editTime(context, ref, entry, row) : editReps(context, ref, entry, row),
                onLongPress: () => showSetMenu(context, ref, session.id, entry, s.id, badge),
              );
            }),
          Padding(
            padding: const EdgeInsets.only(top: SwSpace.xs),
            child: Row(
              children: [
                SwButton(
                  label: l.workoutAddSet,
                  icon: SwIcons.plus,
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
}
