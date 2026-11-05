import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/design_system/components/home_components.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/units/load.dart';
import '../../../core/units/number_format.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../equipment/application/equipment_providers.dart';
import '../../exercises/presentation/exercise_thumb.dart';
import '../../settings/domain/settings.dart';
import '../../train/application/glance_providers.dart';
import '../../workout/domain/workout.dart';
import '../../workout/presentation/workout_format.dart';
import '../../workout/presentation/workout_sheets.dart';
import '../application/template_providers.dart';
import '../domain/template.dart';
import 'template_sheets.dart';

/// The set badge, the room after it, and the width of a target's number.
const double _badgeWidth = 28;
const double _badgeGap = 12;
const double _valueWidth = 48;

typedef _Target = ({String field, String? text, VoidCallback onTap, ValueChanged<int> onStep});

/// One exercise of a template: its picture and name, machine, rest and notes, and its planned sets
/// with a stepper per target. Every change is written at once; the card re-renders from the
/// template stream.
class TemplateExerciseCard extends ConsumerWidget {
  const TemplateExerciseCard({super.key, required this.template, required this.entry, required this.index});

  final WorkoutTemplate template;
  final TemplateExercise entry;
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final settings = ref.watch(settingsProvider).value ?? const Settings();
    final equipment = entry.equipmentId == null ? null : ref.watch(equipmentItemProvider(entry.equipmentId!)).value;
    final exercise = ref.watch(exercisesByIdProvider)[entry.exerciseId];
    final unit = equipment?.loadUnit ?? settings.defaultUnit;
    final step = equipment?.increment ?? settings.incrementFor(unit);
    final cols = ledgerColumns(entry.trackingType);

    var working = 0;
    TemplateSet? before;
    final rows = <Widget>[];
    for (final s in entry.sets) {
      final badge = switch (s.setType) {
        SetType.warmup => l.setBadgeWarmup,
        SetType.drop => l.setBadgeDrop,
        SetType.failure => l.setBadgeFailure,
        SetType.backoff => l.setBadgeBackoff,
        SetType.working => '${++working}',
      };
      final prev = before;
      rows.add(_SetRow(
        key: ValueKey(s.id),
        set: s,
        badge: badge,
        showLoad: cols.showLoad,
        first: cols.firstIsDistance
            ? (
                field: l.unitKm,
                text: s.targetDistanceM == null ? null : formatKm(s.targetDistanceM!),
                onTap: () => _editDistance(context, ref, s),
                onStep: (d) => _stepDistance(ref, s, prev, d),
              )
            : (
                field: unit.label(l),
                text: _loadText(s.targetLoad, unit, l),
                onTap: () => _editLoad(context, ref, s, unit, step),
                onStep: (d) => _stepLoad(context, ref, s, prev, unit, step, d),
              ),
        second: cols.secondIsTime
            ? (
                field: l.timeLabel,
                text: s.targetDuration == null ? null : formatClock(s.targetDuration!),
                onTap: () => _editTime(context, ref, s),
                onStep: (d) => _stepTime(ref, s, prev, d),
              )
            : (
                field: l.repsLabel,
                text: s.targetReps?.toString(),
                onTap: () => _editReps(context, ref, s),
                onStep: (d) => _stepReps(ref, s, prev, d),
              ),
        onTapBadge: () => _setMenu(context, ref, s.id, badge),
      ));
      before = s;
    }

    return SwCard(
      padding: const EdgeInsets.fromLTRB(SwSpace.sm, SwSpace.sm, SwSpace.sm, SwSpace.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (exercise != null) ...[ExerciseThumb(exercise: exercise, size: 52), const SizedBox(width: SwSpace.md)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.exerciseName, style: sw.text.subheading.copyWith(fontWeight: FontWeight.w700)),
                    if (entry.exerciseArchived)
                      Text(l.exerciseArchived, style: sw.text.caption.copyWith(color: sw.colors.faint)),
                    Wrap(
                      spacing: SwSpace.xs,
                      children: [
                        _Chip(
                          icon: SwIcons.forEquipmentKind(exercise?.equipmentKindId),
                          text: entry.equipmentName ?? l.noMachine,
                          semanticLabel: '${l.templateMachine}: ${entry.equipmentName ?? l.noMachine}',
                          trailing: SwIcons.chevronDown,
                          onTap: () => _pickMachine(context, ref),
                        ),
                        if (entry.restSeconds != null)
                          _Chip(
                            icon: SwIcons.timer,
                            text: formatClock(Duration(seconds: entry.restSeconds!)),
                            semanticLabel: l.templateRestLine(formatClock(Duration(seconds: entry.restSeconds!))),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              SwIconButton(
                icon: SwIcons.ellipsis,
                semanticLabel: l.exerciseOptions,
                color: sw.colors.muted,
                onPressed: () => _menu(context, ref, settings),
              ),
            ],
          ),
          if (entry.notes != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(SwSpace.xs, SwSpace.xs, SwSpace.xs, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: SwIcon(SwIcons.stickyNote, size: 14, color: sw.colors.muted),
                  ),
                  const SizedBox(width: SwSpace.xs + 2),
                  Expanded(child: Text(entry.notes!, style: sw.text.caption.copyWith(color: sw.colors.muted))),
                ],
              ),
            ),
          const SizedBox(height: SwSpace.sm),
          ExcludeSemantics(
            child: Row(
              children: [
                SizedBox(
                  width: _badgeWidth,
                  child: Text(l.setLabel, style: _headerStyle(sw), textAlign: TextAlign.center, maxLines: 1),
                ),
                const SizedBox(width: _badgeGap),
                if (cols.showLoad)
                  Expanded(
                    child: Text(
                      cols.firstIsDistance ? l.unitKm : unit.label(l),
                      style: _headerStyle(sw),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                    ),
                  )
                else
                  const Spacer(),
                Expanded(
                  child: Text(
                    cols.secondIsTime ? l.timeLabel : l.repsLabel,
                    style: _headerStyle(sw),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                  ),
                ),
              ],
            ),
          ),
          ...rows,
          Row(
            children: [
              SwButton(
                label: l.workoutAddSet,
                icon: SwIcons.plus,
                variant: SwButtonVariant.ghost,
                size: SwButtonSize.compact,
                onPressed: () => ref.read(templateRepositoryProvider).addSet(entry.id),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static TextStyle _headerStyle(SetwiseTheme sw) => sw.text.caption.copyWith(color: sw.colors.faint);

  /// A target in the column's unit is written bare; another unit is spelled out ("100 lb").
  static String? _loadText(Load? load, LoadUnit columnUnit, AppLocalizations l) {
    if (load == null) return null;
    final v = formatLogNumber(load.value);
    return load.unit == columnUnit ? v : '$v ${load.unit.label(l)}';
  }

  // ---------------------------------------------------------------------------------------------
  // Steppers. An empty target starts from the set above it; with nothing above, reps and time
  // start at a usual value and a weight asks for the number.

  Future<void> _patch(WidgetRef ref, TemplateSet s, TemplateSetPatch patch) =>
      ref.read(templateRepositoryProvider).updateSet(s.id, patch);

  Future<void> _stepLoad(
    BuildContext context,
    WidgetRef ref,
    TemplateSet s,
    TemplateSet? prev,
    LoadUnit unit,
    double step,
    int direction,
  ) async {
    final current = s.targetLoad;
    if (current == null) {
      final from = prev?.targetLoad;
      if (from == null) return _editLoad(context, ref, s, unit, step);
      return _patch(ref, s, TemplateSetPatch(targetLoad: from));
    }
    final setStep = current.unit == unit ? step : (current.unit == LoadUnit.level ? 1.0 : 2.5);
    final next = stepValue(current.value, setStep, direction: direction, max: 2000);
    await _patch(ref, s, TemplateSetPatch(targetLoad: Load(next, current.unit)));
  }

  Future<void> _stepReps(WidgetRef ref, TemplateSet s, TemplateSet? prev, int direction) async {
    final current = s.targetReps;
    if (current == null) return _patch(ref, s, TemplateSetPatch(targetReps: prev?.targetReps ?? 8));
    await _patch(ref, s, TemplateSetPatch(targetReps: (current + direction).clamp(0, 999)));
  }

  Future<void> _stepTime(WidgetRef ref, TemplateSet s, TemplateSet? prev, int direction) async {
    final current = s.targetDuration;
    if (current == null) {
      return _patch(ref, s, TemplateSetPatch(targetDuration: prev?.targetDuration ?? const Duration(seconds: 60)));
    }
    final seconds = (current.inSeconds + 5 * direction).clamp(0, 86400);
    await _patch(ref, s, TemplateSetPatch(targetDuration: Duration(seconds: seconds)));
  }

  Future<void> _stepDistance(WidgetRef ref, TemplateSet s, TemplateSet? prev, int direction) async {
    final current = s.targetDistanceM;
    if (current == null) return _patch(ref, s, TemplateSetPatch(targetDistanceM: prev?.targetDistanceM ?? 1000));
    final km = stepValue(current / 1000, 0.1, direction: direction, max: 1000);
    await _patch(ref, s, TemplateSetPatch(targetDistanceM: km * 1000));
  }

  // ---------------------------------------------------------------------------------------------
  // Edits

  SwNumberPadLabels _pad(AppLocalizations l) => SwNumberPadLabels(
        done: l.actionDone,
        backspace: l.actionBackspace,
        decrease: l.actionDecrease,
        increase: l.actionIncrease,
      );

  Future<void> _editLoad(BuildContext context, WidgetRef ref, TemplateSet s, LoadUnit unit, double step) async {
    final l = AppLocalizations.of(context);
    final setUnit = s.targetLoad?.unit ?? unit;
    final v = await showSwNumberPad(
      context: context,
      title: '${entry.exerciseName}, ${setUnit.label(l)}',
      initial: s.targetLoad?.value,
      unit: setUnit.label(l),
      step: setUnit == unit ? step : (setUnit == LoadUnit.level ? 1 : 2.5),
      allowDecimal: setUnit != LoadUnit.level,
      max: 2000,
      labels: _pad(l),
    );
    if (v == null) return;
    await ref.read(templateRepositoryProvider).updateSet(s.id, TemplateSetPatch(targetLoad: Load(v, setUnit)));
  }

  Future<void> _editReps(BuildContext context, WidgetRef ref, TemplateSet s) async {
    final l = AppLocalizations.of(context);
    final v = await showSwNumberPad(
      context: context,
      title: '${entry.exerciseName}, ${l.repsLabel.toLowerCase()}',
      initial: s.targetReps?.toDouble(),
      allowDecimal: false,
      max: 999,
      labels: _pad(l),
    );
    if (v == null) return;
    await ref.read(templateRepositoryProvider).updateSet(s.id, TemplateSetPatch(targetReps: v.round()));
  }

  Future<void> _editTime(BuildContext context, WidgetRef ref, TemplateSet s) async {
    final l = AppLocalizations.of(context);
    final v = await showSwNumberPad(
      context: context,
      title: l.timeSecondsTitle(entry.exerciseName),
      initial: s.targetDuration?.inSeconds.toDouble(),
      unit: l.unitSeconds,
      step: 5,
      allowDecimal: false,
      max: 86400,
      labels: _pad(l),
    );
    if (v == null) return;
    await ref
        .read(templateRepositoryProvider)
        .updateSet(s.id, TemplateSetPatch(targetDuration: Duration(seconds: v.round())));
  }

  Future<void> _editDistance(BuildContext context, WidgetRef ref, TemplateSet s) async {
    final l = AppLocalizations.of(context);
    final v = await showSwNumberPad(
      context: context,
      title: '${entry.exerciseName}, ${l.unitKm}',
      initial: s.targetDistanceM == null ? null : s.targetDistanceM! / 1000,
      unit: l.unitKm,
      step: 0.1,
      max: 1000,
      labels: _pad(l),
    );
    if (v == null) return;
    await ref.read(templateRepositoryProvider).updateSet(s.id, TemplateSetPatch(targetDistanceM: v * 1000));
  }

  /// The machines linked to this exercise, plus "no machine".
  Future<void> _pickMachine(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    const none = '';
    final picked = await showSwSheet<String>(
      context: context,
      title: l.exerciseMenuChangeMachine,
      builder: (context) => Consumer(
        builder: (context, ref, _) {
          final sw = context.sw;
          final linked = ref.watch(linkedEquipmentProvider(entry.exerciseId)).value ?? const [];
          Widget check(String? id) => id == entry.equipmentId
              ? SwIcon(SwIcons.check, size: SwSize.icon, color: sw.colors.accent)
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
              SwListRow(title: l.noMachine, trailing: check(null), onTap: () => Navigator.of(context).pop(none)),
            ],
          );
        },
      ),
    );
    if (picked == null) return;
    final id = picked == none ? null : picked;
    if (id != entry.equipmentId) await ref.read(templateRepositoryProvider).changeEquipment(entry.id, id);
  }

  Future<void> _menu(BuildContext context, WidgetRef ref, Settings settings) async {
    final l = AppLocalizations.of(context);
    final repo = ref.read(templateRepositoryProvider);
    final count = template.exercises.length;
    final exercise = await ref.read(exerciseRepositoryProvider).getExercise(entry.exerciseId);
    final fallbackRest = exercise?.defaultRestSeconds ?? settings.restSeconds;
    if (!context.mounted) return;
    final restLabel = entry.restSeconds == null
        ? '${l.exerciseMenuRest} · ${l.templateRestDefault}'
        : '${l.exerciseMenuRest} · ${formatClock(Duration(seconds: entry.restSeconds!))}';
    final action = await showActionSheet<String>(
      context,
      title: entry.exerciseName,
      actions: [
        (value: 'machine', label: l.exerciseMenuChangeMachine, icon: SwIcons.settings2, destructive: false),
        (value: 'rest', label: restLabel, icon: SwIcons.timer, destructive: false),
        if (entry.restSeconds != null)
          (
            value: 'restDefault',
            label: l.restUseDefault(fallbackRest),
            icon: SwIcons.timerReset,
            destructive: false
          ),
        (value: 'notes', label: l.exerciseMenuNotes, icon: SwIcons.stickyNote, destructive: false),
        if (index < count - 1)
          (value: 'superset', label: l.exerciseMenuSuperset, icon: SwIcons.link, destructive: false),
        if (entry.supersetKey != null)
          (value: 'leave', label: l.exerciseMenuLeaveSuperset, icon: SwIcons.unlink, destructive: false),
        if (index > 0) (value: 'up', label: l.exerciseMenuMoveUp, icon: SwIcons.arrowUp, destructive: false),
        if (index < count - 1)
          (value: 'down', label: l.exerciseMenuMoveDown, icon: SwIcons.arrowDown, destructive: false),
        (value: 'remove', label: l.templateRemoveExercise, icon: SwIcons.trash2, destructive: true),
      ],
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case 'machine':
        await _pickMachine(context, ref);
      case 'rest':
        final v = await showSwNumberPad(
          context: context,
          title: l.restSecondsTitle,
          initial: (entry.restSeconds ?? fallbackRest).toDouble(),
          unit: l.unitSeconds,
          step: 15,
          allowDecimal: false,
          max: 1800,
          labels: _pad(l),
        );
        if (v != null && v > 0) await repo.setExerciseRest(entry.id, v.round());
      case 'restDefault':
        await repo.setExerciseRest(entry.id, null);
      case 'notes':
        final text =
            await templateTextSheet(context, title: l.exerciseMenuNotes, label: l.sessionNotes, initial: entry.notes);
        if (text != null) await repo.setExerciseNotes(entry.id, text);
      case 'superset':
        await repo.supersetWithNext(entry.id);
      case 'leave':
        await repo.leaveSuperset(entry.id);
      case 'up':
        await repo.moveExercise(entry.id, index - 1);
      case 'down':
        await repo.moveExercise(entry.id, index + 1);
      case 'remove':
        final ok = await showSwConfirm(
          context: context,
          title: l.templateRemoveExerciseTitle(entry.exerciseName),
          message: l.templateRemoveExerciseMessage,
          confirmLabel: l.actionRemove,
          cancelLabel: l.actionCancel,
          destructive: true,
        );
        if (ok) await repo.removeExercise(entry.id);
    }
  }

  /// Set type, clear targets, remove. The type changes as it is tapped.
  Future<void> _setMenu(BuildContext context, WidgetRef ref, String setId, String badge) async {
    final l = AppLocalizations.of(context);
    final repo = ref.read(templateRepositoryProvider);
    final result = await showSwSheet<String>(
      context: context,
      title: l.setMenuTitle(badge),
      builder: (context) => Consumer(
        builder: (context, ref, _) {
          final sw = context.sw;
          final t = ref.watch(templateProvider(template.id)).value;
          final set = t?.exercises.expand((e) => e.sets).where((s) => s.id == setId).firstOrNull;
          if (set == null) return const SizedBox(height: 120);
          return ListView(
            shrinkWrap: true,
            padding: EdgeInsets.only(bottom: SwSpace.lg + MediaQuery.paddingOf(context).bottom),
            children: [
              SizedBox(
                height: SwSize.touch,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: SwSpace.gutter),
                  children: [
                    for (final type in SetType.values)
                      Padding(
                        padding: const EdgeInsets.only(right: SwSpace.sm),
                        child: SwChip(
                          label: type.label(l),
                          selected: set.setType == type,
                          onChanged: (_) => repo.updateSet(setId, TemplateSetPatch(setType: type)),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: SwSpace.md),
              if (set.hasTargets)
                SwListRow(
                  title: l.templateClearTargets,
                  leading: SwIcon(SwIcons.eraser, size: SwSize.icon, color: sw.colors.muted),
                  onTap: () => Navigator.of(context).pop('clear'),
                ),
              SwListRow(
                title: l.templateRemoveSet,
                leading: SwIcon(SwIcons.trash2, size: SwSize.icon, color: sw.colors.negative),
                onTap: () => Navigator.of(context).pop('remove'),
              ),
            ],
          );
        },
      ),
    );
    switch (result) {
      case 'clear':
        await repo.updateSet(
          setId,
          const TemplateSetPatch(clearLoad: true, clearReps: true, clearDuration: true, clearDistance: true),
        );
      case 'remove':
        await repo.removeSet(setId);
    }
  }
}

/// One planned set: its badge (tap for type and removal) and a stepper per target. Tapping a
/// target's number opens the keypad.
class _SetRow extends StatelessWidget {
  const _SetRow({
    super.key,
    required this.set,
    required this.badge,
    required this.showLoad,
    required this.first,
    required this.second,
    required this.onTapBadge,
  });

  final TemplateSet set;
  final String badge;
  final bool showLoad;
  final _Target first;
  final _Target second;
  final VoidCallback onTapBadge;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final c = sw.colors;
    final badgeColor = switch (set.setType) {
      SetType.working || SetType.backoff => c.muted,
      SetType.warmup => c.warning,
      SetType.drop => c.accent,
      SetType.failure => c.negative,
    };
    // Each stepper takes half the room after the badge, and shrinks on a narrow phone.
    Widget stepper(_Target t) => Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: HomeStepper(
              value: t.text ?? '–',
              ghost: t.text == null,
              compact: true,
              valueWidth: _valueWidth,
              label: l.templateTargetSemantic(badge, t.field, t.text ?? l.semanticsNone),
              decreaseLabel: l.actionDecrease,
              increaseLabel: l.actionIncrease,
              canDecrease: t.text != null,
              onStep: t.onStep,
              onTapValue: t.onTap,
            ),
          ),
        );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: SwSize.touch + SwSpace.xs),
      child: Row(
        children: [
          SizedBox(
            width: _badgeWidth + _badgeGap,
            child: SwPressable(
              onTap: onTapBadge,
              borderRadius: SwRadius.smAll,
              semanticLabel: l.templateSetButton(badge, set.setType.label(l)),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: SwSize.touch),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Container(
                    width: _badgeWidth,
                    height: _badgeWidth,
                    decoration: BoxDecoration(color: c.raised, shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: Text(badge, style: sw.text.numberS.copyWith(color: badgeColor, fontWeight: FontWeight.w800)),
                  ),
                ),
              ),
            ),
          ),
          if (showLoad) stepper(first) else const Spacer(),
          stepper(second),
        ],
      ),
    );
  }
}

/// A small pill: an icon, a short text, and a chevron when it opens something.
class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.text, required this.semanticLabel, this.trailing, this.onTap});

  final SwIconData icon;
  final String text;
  final String semanticLabel;
  final SwIconData? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    final pill = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: SwSize.touch - SwSpace.sm),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        widthFactor: 1,
        child: Container(
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: SwSpace.sm),
          decoration: BoxDecoration(color: c.raised, borderRadius: SwRadius.fullAll),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwIcon(icon, size: 15, color: c.muted),
              const SizedBox(width: SwSpace.xs),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 140),
                child: Text(
                  text,
                  style: sw.text.caption.copyWith(color: c.ink),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: SwSpace.xxs), SwIcon(trailing, size: 13, color: c.muted)],
            ],
          ),
        ),
      ),
    );
    if (onTap == null) return Semantics(label: semanticLabel, excludeSemantics: true, child: pill);
    return SwPressable(onTap: onTap, borderRadius: SwRadius.fullAll, semanticLabel: semanticLabel, child: pill);
  }
}
