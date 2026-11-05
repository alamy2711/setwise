import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/design_system/components/workout_controls.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/units/load.dart';
import '../../../core/units/number_format.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../equipment/application/equipment_providers.dart';
import '../../exercises/domain/tracking_type.dart';
import '../../notes/application/notes_providers.dart';
import '../../notes/domain/note.dart';
import '../../progress/application/progress_providers.dart';
import '../../progress/domain/records.dart';
import '../../progress/presentation/progress_format.dart';
import '../application/workout_providers.dart';
import '../domain/ledger.dart';
import '../domain/workout.dart';
import 'entry_thumb.dart';
import 'set_edits.dart';
import 'workout_format.dart';
import 'workout_sheets.dart';

/// One exercise of the workout in progress, filling the screen: its body map, the current set's
/// big numbers with steppers, the set dots and the Done button. Everything else (set type, RPE,
/// notes, machine, duplicate, delete) sits behind the set label, the `…` button or a long press.
class FocusExercisePage extends ConsumerStatefulWidget {
  const FocusExercisePage({
    super.key,
    required this.session,
    required this.entry,
    required this.index,
    required this.onPrevious,
    required this.onNext,
    required this.onOpenList,
    required this.onCompleted,
    required this.onFinish,
  });

  final WorkoutSession session;
  final SessionExercise entry;
  final int index;

  /// Null at the ends of the workout.
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback onOpenList;

  /// A set of this exercise was ticked (the screen moves on through a superset).
  final ValueChanged<SessionExercise> onCompleted;
  final VoidCallback onFinish;

  @override
  ConsumerState<FocusExercisePage> createState() => _FocusExercisePageState();
}

class _FocusExercisePageState extends ConsumerState<FocusExercisePage> {
  /// The set the user picked from the dots; null follows the first set not done.
  String? _selectedId;

  /// Sets already known to be records, so only a new one flashes.
  Set<String>? _seenRecords;
  ({String setId, Set<RecordKind> kinds})? _flash;
  Timer? _flashTimer;

  SessionExercise get entry => widget.entry;
  WorkoutSession get session => widget.session;

  @override
  void dispose() {
    _flashTimer?.cancel();
    super.dispose();
  }

  void _noteRecords(Map<String, Set<RecordKind>>? records) {
    if (records == null) return;
    final seen = _seenRecords;
    _seenRecords = records.keys.toSet();
    if (seen == null) return;
    final fresh = records.keys.where((k) => !seen.contains(k)).lastOrNull;
    if (fresh == null) return;
    _flash = (setId: fresh, kinds: records[fresh]!);
    unawaited(HapticFeedback.heavyImpact());
    _flashTimer?.cancel();
    _flashTimer = Timer(const Duration(milliseconds: 2600), () {
      if (mounted) setState(() => _flash = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final prevKey = PreviousKey(exerciseId: entry.exerciseId, equipmentId: entry.equipmentId, sessionId: session.id);
    final previous = ref.watch(previousPerformanceProvider(prevKey)).value;
    final rows = buildLedger(entry.sets, previous);
    final badges = setBadges(entry.sets, l);
    final records = entryRecords(ref, session, entry)?.bySet;
    _noteRecords(records);

    var current = rows.indexWhere((r) => r.set.id == _selectedId);
    final explicit = current >= 0;
    if (!explicit) current = rows.indexWhere((r) => !r.set.completed);
    final allDone = rows.isNotEmpty && rows.every((r) => r.set.completed);
    if (current < 0 && rows.isNotEmpty) current = rows.length - 1;
    final row = current < 0 ? null : rows[current];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: SwSpace.gutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Header(
            name: entry.exerciseName,
            index: widget.index,
            count: session.exercises.length,
            onPrevious: widget.onPrevious,
            onNext: widget.onNext,
            onOpenList: widget.onOpenList,
          ),
          const SizedBox(height: SwSpace.sm),
          Expanded(
            child: _Hero(
              session: session,
              entry: entry,
              index: widget.index,
              previous: previous,
              flash: _flash,
            ),
          ),
          const SizedBox(height: SwSpace.md),
          if (row != null) ...[
            _SetLine(
              row: row,
              badge: badges[current],
              type: entry.trackingType,
              onSetMenu: () => showSetMenu(context, ref, session.id, entry, row.set.id, badges[current]),
              onUseLast: () => copyPreviousSet(ref, row),
            ),
            const SizedBox(height: SwSpace.sm),
            _Values(
              entry: entry,
              row: row,
              onLongPress: () => showSetMenu(context, ref, session.id, entry, row.set.id, badges[current]),
            ),
          ],
          const SizedBox(height: SwSpace.sm),
          SwSetDots(
            dots: [
              for (var i = 0; i < rows.length; i++) _dot(rows[i], i, current, badges[i], records, l),
            ],
            onTap: (i) => setState(() => _selectedId = rows[i].set.id),
            onLongPress: (i) => showSetMenu(context, ref, session.id, entry, rows[i].set.id, badges[i]),
            onAdd: () => _addSet(),
            addLabel: l.workoutAddSet,
          ),
          const SizedBox(height: SwSpace.sm),
          _mainButton(context, l, row, explicit: explicit, allDone: allDone),
        ],
      ),
    );
  }

  SwSetDot _dot(
    LedgerRow r,
    int i,
    int current,
    String badge,
    Map<String, Set<RecordKind>>? records,
    AppLocalizations l,
  ) {
    final record = records?[r.set.id];
    final semantics = ledgerSemantics(r, badge, entry.trackingType, l, null);
    return SwSetDot(
      done: r.set.completed,
      current: i == current,
      kind: switch (r.set.setType) {
        SetType.working => SwDotKind.working,
        SetType.warmup => SwDotKind.warmup,
        SetType.drop => SwDotKind.drop,
        SetType.failure => SwDotKind.failure,
        SetType.backoff => SwDotKind.backoff,
      },
      number: int.tryParse(badge),
      record: record != null,
      semanticLabel: record == null
          ? semantics
          : '$semantics ${l.recordSemantic(record.map((k) => recordKindLabel(k, l)).join(', '))}',
    );
  }

  Future<void> _addSet() async {
    final id = await ref.read(workoutRepositoryProvider).addSet(entry.id);
    if (mounted) setState(() => _selectedId = id);
  }

  Future<void> _complete(LedgerRow row) async {
    setState(() => _selectedId = null);
    await toggleSet(context, ref, session, entry, row);
    widget.onCompleted(entry);
  }

  Widget _mainButton(
    BuildContext context,
    AppLocalizations l,
    LedgerRow? row, {
    required bool explicit,
    required bool allDone,
  }) {
    if (row == null) {
      return SwDoneButton(label: l.workoutAddSet, icon: SwIcons.plus, onPressed: _addSet);
    }
    if (!row.set.completed) {
      return SwDoneButton(
        label: l.workoutV2Done,
        icon: SwIcons.check,
        semanticLabel: l.completeSet,
        onPressed: () => _complete(row),
      );
    }
    if (explicit || !allDone) {
      return SwDoneButton(
        label: l.workoutV2NotDone,
        icon: SwIcons.undo2,
        filled: false,
        onPressed: () => ref.read(workoutRepositoryProvider).uncompleteSet(row.set.id),
      );
    }
    if (widget.onNext != null) {
      return SwDoneButton(label: l.workoutV2NextExercise, icon: SwIcons.chevronRight, onPressed: widget.onNext);
    }
    return SwDoneButton(label: l.workoutV2FinishWorkout, icon: SwIcons.check, onPressed: widget.onFinish);
  }
}

// -------------------------------------------------------------------------------------------------
// Header: ‹ name, position ›

class _Header extends StatelessWidget {
  const _Header({
    required this.name,
    required this.index,
    required this.count,
    required this.onPrevious,
    required this.onNext,
    required this.onOpenList,
  });

  final String name;
  final int index;
  final int count;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback onOpenList;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    return Row(
      children: [
        SwIconButton(icon: SwIcons.chevronLeft, semanticLabel: l.workoutV2PreviousExercise, onPressed: onPrevious),
        Expanded(
          child: SwPressable(
            onTap: onOpenList,
            borderRadius: SwRadius.mdAll,
            semanticLabel: '$name. ${l.workoutV2Position(index + 1, count)}',
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: SwSpace.xs),
              child: Column(
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: sw.text.title.copyWith(fontSize: 26, height: 1.1),
                  ),
                  const SizedBox(height: SwSpace.xxs),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${index + 1} / $count',
                        style: sw.text.numberS.copyWith(color: sw.colors.muted, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(width: SwSpace.xxs),
                      SwIcon(SwIcons.chevronDown, size: 14, color: sw.colors.muted),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        SwIconButton(icon: SwIcons.chevronRight, semanticLabel: l.workoutV2NextExercise, onPressed: onNext),
      ],
    );
  }
}

// -------------------------------------------------------------------------------------------------
// Hero: body map, machine, notes, record flash

class _Hero extends ConsumerWidget {
  const _Hero({
    required this.session,
    required this.entry,
    required this.index,
    required this.previous,
    required this.flash,
  });

  final WorkoutSession session;
  final SessionExercise entry;
  final int index;
  final PreviousPerformance? previous;
  final ({String setId, Set<RecordKind> kinds})? flash;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final c = sw.colors;
    final muscles = entryMuscles(ref, entry.exerciseId);
    final equipment = entry.equipmentId == null ? null : ref.watch(equipmentItemProvider(entry.equipmentId!)).value;
    final kind = equipment?.equipmentKindId ?? muscles?.exercise.equipmentKindId;
    final machines = ref.watch(linkedEquipmentProvider(entry.exerciseId)).value ?? const [];
    final setupNote = machines.firstWhereOrNull((m) => m.equipment.id == entry.equipmentId)?.setupNotes;
    final noteKey = (exerciseId: entry.exerciseId, equipmentId: entry.equipmentId);
    final pinned = ref.watch(pinnedNotesForLoggingProvider(noteKey)).value ?? const <Note>[];
    final notes = [
      if (setupNote != null) (setupNote, true),
      for (final n in pinned) (n.body, true),
      if (entry.notes != null) (entry.notes!, false),
    ];
    final duration = SwMotion.duration(context, SwMotion.slow);

    return Container(
      decoration: BoxDecoration(color: c.surface, borderRadius: SwRadius.lgAll),
      child: Stack(
        children: [
          Positioned.fill(
            child: muscles == null
                ? const SizedBox.expand()
                : LayoutBuilder(
                    builder: (context, box) {
                      // When rest or a short phone squeezes the hero, front and back would shrink
                      // to nothing: show the worked muscles cropped, beside the chips, instead.
                      if (box.maxHeight < 170) {
                        return Align(
                          alignment: Alignment.centerRight,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(0, SwSpace.xs, 52, SwSpace.xs),
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: SwBodyMap(
                                primary: muscles.primary,
                                secondary: muscles.secondary,
                                focus: true,
                                semanticLabel: l.workoutV2BodyMap,
                              ),
                            ),
                          ),
                        );
                      }
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(SwSpace.x3, SwSpace.md, SwSpace.x3, 56),
                        child: SwBodyMap(
                          primary: muscles.primary,
                          secondary: muscles.secondary,
                          view: BodyMapView.both,
                          semanticLabel: l.workoutV2BodyMap,
                        ),
                      );
                    },
                  ),
          ),
          Positioned(
            top: SwSpace.xs,
            right: SwSpace.xs,
            child: SwIconButton(
              icon: SwIcons.ellipsis,
              semanticLabel: l.exerciseOptions,
              onPressed: () => showExerciseMenu(context, ref, session, entry, index, previous),
            ),
          ),
          if (entry.supersetKey != null)
            Positioned(
              top: SwSpace.md,
              left: SwSpace.md,
              child: _Pill(
                icon: SwIcons.superset,
                label: l.supersetLabel,
                color: c.accent,
              ),
            ),
          Positioned(
            left: SwSpace.sm,
            right: SwSpace.sm,
            bottom: SwSpace.sm,
            child: Row(
              children: [
                Flexible(
                  child: _Pill(
                    icon: SwIcons.forEquipmentKind(kind),
                    label: entry.equipmentName ?? l.noMachine,
                    trailing: SwIcons.chevronDown,
                    strong: true,
                    onTap: () => pickMachine(context, ref, entry),
                    semanticLabel: '${l.exerciseMenuChangeMachine}: ${entry.equipmentName ?? l.noMachine}',
                  ),
                ),
                if (notes.isNotEmpty) ...[
                  const SizedBox(width: SwSpace.xs),
                  Flexible(
                    child: _Pill(
                      icon: notes.first.$2 ? SwIcons.pin : SwIcons.stickyNote,
                      label: notes.first.$1,
                      count: notes.length > 1 ? notes.length : null,
                      onTap: () => _showNotes(context, ref, notes),
                      semanticLabel: notes.map((n) => n.$1).join('. '),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: Center(
                child: AnimatedSwitcher(
                  duration: duration,
                  reverseDuration: SwMotion.duration(context, SwMotion.base),
                  transitionBuilder: (child, a) => FadeTransition(
                    opacity: a.drive(CurveTween(curve: const Interval(0, 0.4))),
                    child: ScaleTransition(
                      scale: a.drive(CurveTween(curve: Curves.elasticOut)).drive(Tween(begin: 0.6, end: 1)),
                      child: child,
                    ),
                  ),
                  child: flash == null
                      ? const SizedBox.shrink()
                      : _RecordFlash(key: ValueKey(flash!.setId), kinds: flash!.kinds),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showNotes(BuildContext context, WidgetRef ref, List<(String, bool)> notes) async {
    final l = AppLocalizations.of(context);
    final edit = await showSwSheet<bool>(
      context: context,
      title: entry.exerciseName,
      builder: (context) {
        final sw = context.sw;
        return ListView(
          shrinkWrap: true,
          padding: EdgeInsets.only(bottom: SwSpace.lg + MediaQuery.paddingOf(context).bottom),
          children: [
            for (final (note, isPinned) in notes)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: SwSpace.gutter, vertical: SwSpace.sm),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: SwIcon(isPinned ? SwIcons.pin : SwIcons.stickyNote, size: 16, color: sw.colors.accent),
                    ),
                    const SizedBox(width: SwSpace.md),
                    Expanded(child: Text(note, style: sw.text.body)),
                  ],
                ),
              ),
            SwListRow(
              title: l.exerciseMenuNotes,
              leading: SwIcon(SwIcons.pencil, size: SwSize.icon, color: sw.colors.muted),
              onTap: () => Navigator.of(context).pop(true),
            ),
          ],
        );
      },
    );
    if (edit != true || !context.mounted) return;
    final text = await editTextSheet(context, title: l.exerciseMenuNotes, label: l.sessionNotes, initial: entry.notes);
    if (text != null) await ref.read(workoutRepositoryProvider).setExerciseNotes(entry.id, text);
  }
}

/// A small rounded label on the hero: machine, note, superset.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.icon,
    required this.label,
    this.trailing,
    this.count,
    this.color,
    this.strong = false,
    this.onTap,
    this.semanticLabel,
  });

  final SwIconData icon;
  final String label;
  final SwIconData? trailing;
  final int? count;
  final Color? color;
  final bool strong;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    final pill = Container(
      constraints: const BoxConstraints(minHeight: 36),
      padding: const EdgeInsets.symmetric(horizontal: SwSpace.md, vertical: SwSpace.xs),
      decoration: BoxDecoration(color: c.raised, borderRadius: SwRadius.fullAll),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SwIcon(icon, size: 18, color: color ?? (strong ? c.ink : c.muted)),
          const SizedBox(width: SwSpace.xs + 2),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: sw.text.label.copyWith(color: color ?? (strong ? c.ink : c.muted)),
            ),
          ),
          if (count != null) ...[
            const SizedBox(width: SwSpace.xs),
            Text('$count', style: sw.text.numberS.copyWith(color: c.faint, fontWeight: FontWeight.w700)),
          ],
          if (trailing != null) ...[
            const SizedBox(width: SwSpace.xxs),
            SwIcon(trailing, size: 14, color: c.muted),
          ],
        ],
      ),
    );
    if (onTap == null) return pill;
    return SwPressable(
      onTap: onTap,
      borderRadius: SwRadius.fullAll,
      semanticLabel: semanticLabel,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: SwSize.touch),
        child: Align(alignment: Alignment.centerLeft, widthFactor: 1, child: pill),
      ),
    );
  }
}

class _RecordFlash extends StatelessWidget {
  const _RecordFlash({super.key, required this.kinds});

  final Set<RecordKind> kinds;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final c = sw.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(SwSpace.lg, SwSpace.md, SwSpace.xl, SwSpace.md),
      decoration: BoxDecoration(
        color: c.accent,
        borderRadius: SwRadius.fullAll,
        boxShadow: [BoxShadow(color: c.accent.withValues(alpha: 0.45), blurRadius: 32, spreadRadius: 2)],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SwIcon(SwIcons.record, size: 30, color: c.onAccent, strokeWidth: 2),
          const SizedBox(width: SwSpace.sm),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.workoutV2NewRecord, style: sw.text.heading.copyWith(color: c.onAccent, height: 1.1)),
              if (kinds.isNotEmpty)
                Text(
                  kinds.map((k) => recordKindLabel(k, l)).join(' · '),
                  style: sw.text.caption.copyWith(color: c.onAccent, fontWeight: FontWeight.w600),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// -------------------------------------------------------------------------------------------------
// The current set: label, last time, big values

class _SetLine extends StatelessWidget {
  const _SetLine({
    required this.row,
    required this.badge,
    required this.type,
    required this.onSetMenu,
    required this.onUseLast,
  });

  final LedgerRow row;
  final String badge;
  final TrackingType type;
  final VoidCallback onSetMenu;
  final VoidCallback onUseLast;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final c = sw.colors;
    final s = row.set;
    final label = s.setType == SetType.working ? l.workoutV2SetNumber(badge) : s.setType.label(l);
    final previous = row.previous;
    final last = previous == null ? null : formatSetNotation(previous, type, l, columnUnit: row.load?.unit);
    final matchesLast = previous != null &&
        s.load == previous.load &&
        s.reps == previous.reps &&
        s.duration == previous.duration &&
        s.distanceM == previous.distanceM;

    final chip = last == null
        ? null
        : SwPressable(
            onTap: s.completed || matchesLast ? null : onUseLast,
            borderRadius: SwRadius.fullAll,
            semanticLabel: l.workoutV2UseLast(last),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: SwSize.touch),
              child: Center(
                widthFactor: 1,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: SwSpace.md, vertical: SwSpace.sm),
                  decoration: BoxDecoration(color: c.surface, borderRadius: SwRadius.fullAll),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SwIcon(SwIcons.history, size: 16, color: c.faint),
                      const SizedBox(width: SwSpace.xs + 2),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(last, maxLines: 1, style: sw.text.numberM.copyWith(color: c.muted)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );

    return Row(
      children: [
        SwPressable(
          onTap: onSetMenu,
          borderRadius: SwRadius.mdAll,
          semanticLabel: l.setMenuTitle(badge),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: SwSize.touch),
            child: Padding(
              padding: const EdgeInsets.only(left: SwSpace.xs, right: SwSpace.sm),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, style: sw.text.heading.copyWith(color: s.completed ? c.accent : c.ink)),
                  const SizedBox(width: SwSpace.xs),
                  SwIcon(SwIcons.chevronDown, size: 16, color: c.muted),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: SwSpace.sm),
        Expanded(child: Align(alignment: Alignment.centerRight, child: chip)),
      ],
    );
  }
}

class _Values extends ConsumerWidget {
  const _Values({required this.entry, required this.row, required this.onLongPress});

  final SessionExercise entry;
  final LedgerRow row;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final repo = ref.read(workoutRepositoryProvider);
    final type = entry.trackingType;
    final (:unit, :step) = entryLoadStep(ref, entry);
    final s = row.set;
    final done = s.completed;

    Widget? first;
    if (type.usesLoad) {
      final setUnit = row.load?.unit ?? unit;
      final v = ledgerLoadValue(row, type);
      first = SwBigValue(
        key: ValueKey(('load', s.id)),
        value: row.load?.value,
        unit: setUnit.label(l),
        label: l.workoutV2Weight,
        decreaseLabel: l.actionDecrease,
        increaseLabel: l.actionIncrease,
        step: setUnit == unit ? step : (setUnit == LoadUnit.level ? 1 : 2.5),
        max: 2000,
        isSuggestion: v?.isSuggestion ?? false,
        done: done,
        delta: v?.delta,
        deltaIsBetter: v?.deltaIsBetter,
        onChanged: (x) => repo.updateSet(s.id, SetPatch(load: Load(x, setUnit))),
        onTapValue: () => editLoad(context, ref, entry, row, unit, step),
        onLongPress: onLongPress,
      );
    } else if (type.usesDistance) {
      final v = ledgerDistanceValue(row);
      first = SwBigValue(
        key: ValueKey(('distance', s.id)),
        value: row.distanceM == null ? null : row.distanceM! / 1000,
        unit: l.unitKm,
        format: (x) => formatLogNumber(x, maxDecimals: 2),
        label: l.workoutV2Distance,
        decreaseLabel: l.actionDecrease,
        increaseLabel: l.actionIncrease,
        step: 0.1,
        max: 1000,
        isSuggestion: v?.isSuggestion ?? false,
        done: done,
        delta: v?.delta,
        deltaIsBetter: v?.deltaIsBetter,
        onChanged: (x) => repo.updateSet(s.id, SetPatch(distanceM: x * 1000)),
        onTapValue: () => editDistance(context, ref, entry, row),
        onLongPress: onLongPress,
      );
    }

    Widget second;
    if (type.usesDuration) {
      final v = ledgerTimeValue(row);
      second = SwBigValue(
        key: ValueKey(('time', s.id)),
        value: row.duration?.inSeconds.toDouble(),
        unit: l.timeLabel,
        format: (x) => formatClock(Duration(seconds: x.round())),
        label: l.timeLabel,
        decreaseLabel: l.actionDecrease,
        increaseLabel: l.actionIncrease,
        step: type.usesDistance ? 15 : 5,
        max: 86400,
        isSuggestion: v?.isSuggestion ?? false,
        done: done,
        delta: v?.delta,
        deltaIsBetter: v?.deltaIsBetter,
        onChanged: (x) => repo.updateSet(s.id, SetPatch(duration: Duration(seconds: x.round()))),
        onTapValue: () => editTime(context, ref, entry, row),
        onLongPress: onLongPress,
      );
    } else {
      final v = ledgerRepsValue(row);
      second = SwBigValue(
        key: ValueKey(('reps', s.id)),
        value: row.reps?.toDouble(),
        unit: l.repsLabel,
        label: l.repsLabel,
        decreaseLabel: l.actionDecrease,
        increaseLabel: l.actionIncrease,
        max: 999,
        isSuggestion: v?.isSuggestion ?? false,
        done: done,
        delta: v?.delta,
        deltaIsBetter: v?.deltaIsBetter,
        onChanged: (x) => repo.updateSet(s.id, SetPatch(reps: x.round())),
        onTapValue: () => editReps(context, ref, entry, row),
        onLongPress: onLongPress,
      );
    }

    return Row(
      children: [
        if (first != null) ...[Expanded(child: first), const SizedBox(width: SwSpace.md)],
        Expanded(child: second),
      ],
    );
  }
}
