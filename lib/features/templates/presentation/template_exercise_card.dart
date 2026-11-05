import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/providers.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/units/load.dart';
import '../../../core/units/number_format.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../equipment/application/equipment_providers.dart';
import '../../settings/domain/settings.dart';
import '../../workout/domain/workout.dart';
import '../../workout/presentation/workout_format.dart';
import '../../workout/presentation/workout_sheets.dart';
import '../application/template_providers.dart';
import '../domain/template.dart';
import 'template_sheets.dart';

/// Widths of the target columns. They match the workout ledger's, so a started workout lines up.
const double _badgeWidth = 32;
const double _loadWidth = 92;
const double _repsWidth = 68;

/// One exercise of a template: name, machine, notes, rest and its planned sets with targets.
/// Every change is written at once; the card re-renders from the template stream.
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
    final unit = equipment?.loadUnit ?? settings.defaultUnit;
    final step = equipment?.increment ?? settings.incrementFor(unit);
    final cols = ledgerColumns(entry.trackingType);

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
                      Text(entry.exerciseName, style: sw.text.subheading),
                      if (entry.exerciseArchived)
                        Text(l.exerciseArchived, style: sw.text.caption.copyWith(color: sw.colors.faint)),
                      Semantics(
                        button: true,
                        label: '${l.templateMachine}: ${entry.equipmentName ?? l.noMachine}',
                        excludeSemantics: true,
                        child: GestureDetector(
                          onTap: () => _pickMachine(context, ref),
                          behavior: HitTestBehavior.opaque,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: SwSize.touch - SwSpace.sm),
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
                  onPressed: () => _menu(context, ref, settings),
                ),
              ],
            ),
          ),
          for (final (icon, text) in [
            if (entry.restSeconds != null)
              (LucideIcons.timer, l.templateRestLine(formatClock(Duration(seconds: entry.restSeconds!)))),
            if (entry.notes != null) (LucideIcons.stickyNote, entry.notes!),
          ])
            Padding(
              padding: const EdgeInsets.fromLTRB(SwSpace.sm, 0, SwSpace.sm, SwSpace.xxs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(padding: const EdgeInsets.only(top: 2), child: Icon(icon, size: 14, color: sw.colors.muted)),
                  const SizedBox(width: SwSpace.xs + 2),
                  Expanded(child: Text(text, style: sw.text.caption.copyWith(color: sw.colors.muted))),
                ],
              ),
            ),
          const SizedBox(height: SwSpace.xs),
          ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: SwSpace.sm),
              child: Row(
                children: [
                  SizedBox(
                    width: _badgeWidth,
                    child: Text(l.setLabel, style: _headerStyle(sw), textAlign: TextAlign.center, maxLines: 1),
                  ),
                  const Spacer(),
                  if (cols.showLoad)
                    SizedBox(
                      width: _loadWidth,
                      child: Text(
                        cols.firstIsDistance ? l.unitKm : unit.label(l),
                        style: _headerStyle(sw),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                      ),
                    ),
                  SizedBox(
                    width: _repsWidth,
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
          ),
          for (final s in entry.sets)
            Builder(builder: (context) {
              final badge = switch (s.setType) {
                SetType.warmup => l.setBadgeWarmup,
                SetType.drop => l.setBadgeDrop,
                SetType.failure => l.setBadgeFailure,
                SetType.backoff => l.setBadgeBackoff,
                SetType.working => '${++working}',
              };
              return _SetRow(
                key: ValueKey(s.id),
                set: s,
                badge: badge,
                showLoad: cols.showLoad,
                first: cols.firstIsDistance
                    ? _cell(l.unitKm, s.targetDistanceM == null ? null : formatKm(s.targetDistanceM!))
                    : _cell(unit.label(l), _loadText(s.targetLoad, unit, l)),
                second: cols.secondIsTime
                    ? _cell(l.timeLabel, s.targetDuration == null ? null : formatClock(s.targetDuration!))
                    : _cell(l.repsLabel, s.targetReps?.toString()),
                onTapBadge: () => _setMenu(context, ref, s.id, badge),
                onTapFirst: () =>
                    cols.firstIsDistance ? _editDistance(context, ref, s) : _editLoad(context, ref, s, unit, step),
                onTapSecond: () => cols.secondIsTime ? _editTime(context, ref, s) : _editReps(context, ref, s),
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
                  onPressed: () => ref.read(templateRepositoryProvider).addSet(entry.id),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static TextStyle _headerStyle(SetwiseTheme sw) => sw.text.caption.copyWith(color: sw.colors.faint);

  static ({String field, String? text}) _cell(String field, String? text) => (field: field, text: text);

  /// A target in the column's unit is written bare; another unit is spelled out ("100 lb").
  static String? _loadText(Load? load, LoadUnit columnUnit, AppLocalizations l) {
    if (load == null) return null;
    final v = formatLogNumber(load.value);
    return load.unit == columnUnit ? v : '$v ${load.unit.label(l)}';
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
        (value: 'machine', label: l.exerciseMenuChangeMachine, icon: LucideIcons.settings2, destructive: false),
        (value: 'rest', label: restLabel, icon: LucideIcons.timer, destructive: false),
        if (entry.restSeconds != null)
          (
            value: 'restDefault',
            label: l.restUseDefault(fallbackRest),
            icon: LucideIcons.timerReset,
            destructive: false
          ),
        (value: 'notes', label: l.exerciseMenuNotes, icon: LucideIcons.stickyNote, destructive: false),
        if (index < count - 1)
          (value: 'superset', label: l.exerciseMenuSuperset, icon: LucideIcons.link, destructive: false),
        if (entry.supersetKey != null)
          (value: 'leave', label: l.exerciseMenuLeaveSuperset, icon: LucideIcons.unlink, destructive: false),
        if (index > 0) (value: 'up', label: l.exerciseMenuMoveUp, icon: LucideIcons.arrowUp, destructive: false),
        if (index < count - 1)
          (value: 'down', label: l.exerciseMenuMoveDown, icon: LucideIcons.arrowDown, destructive: false),
        (value: 'remove', label: l.templateRemoveExercise, icon: LucideIcons.trash2, destructive: true),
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
              Padding(
                padding: const EdgeInsets.fromLTRB(SwSpace.gutter, SwSpace.md, SwSpace.gutter, SwSpace.xs),
                child: Text(l.setMenuType, style: sw.text.label.copyWith(color: sw.colors.muted)),
              ),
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
                  leading: Icon(LucideIcons.eraser, size: SwSize.icon, color: sw.colors.muted),
                  onTap: () => Navigator.of(context).pop('clear'),
                ),
              SwListRow(
                title: l.templateRemoveSet,
                leading: Icon(LucideIcons.trash2, size: SwSize.icon, color: sw.colors.negative),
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

/// One planned set: its badge (tap for type and removal) and up to two targets.
class _SetRow extends StatelessWidget {
  const _SetRow({
    super.key,
    required this.set,
    required this.badge,
    required this.showLoad,
    required this.first,
    required this.second,
    required this.onTapBadge,
    required this.onTapFirst,
    required this.onTapSecond,
  });

  final TemplateSet set;
  final String badge;
  final bool showLoad;
  final ({String field, String? text}) first;
  final ({String field, String? text}) second;
  final VoidCallback onTapBadge;
  final VoidCallback onTapFirst;
  final VoidCallback onTapSecond;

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
    Widget cell(double width, ({String field, String? text}) v, VoidCallback onTap) => SizedBox(
          width: width,
          child: SwPressable(
            onTap: onTap,
            borderRadius: SwRadius.smAll,
            semanticLabel: l.templateTargetSemantic(badge, v.field, v.text ?? l.semanticsNone),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: SwSize.touch),
              child: Center(
                child: Text(v.text ?? '–', style: sw.text.numberL.copyWith(color: v.text == null ? c.faint : c.ink)),
              ),
            ),
          ),
        );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: SwSize.setRow),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: SwSpace.sm),
        child: Row(
          children: [
            Expanded(
              child: SwPressable(
                onTap: onTapBadge,
                borderRadius: SwRadius.smAll,
                semanticLabel: l.templateSetButton(badge, set.setType.label(l)),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: SwSize.touch),
                  child: Row(
                    children: [
                      SizedBox(
                        width: _badgeWidth,
                        child: Text(badge,
                            textAlign: TextAlign.center, style: sw.text.numberM.copyWith(color: badgeColor)),
                      ),
                      if (set.setType != SetType.working) ...[
                        const SizedBox(width: SwSpace.sm),
                        Flexible(
                          child: Text(
                            set.setType.label(l),
                            style: sw.text.caption.copyWith(color: c.faint),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (showLoad) cell(_loadWidth, first, onTapFirst),
            cell(_repsWidth, second, onTapSecond),
          ],
        ),
      ),
    );
  }
}
