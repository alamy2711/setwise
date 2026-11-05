import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../body/presentation/measurement_sheet.dart' show swPadLabels;
import '../../exercises/application/exercise_providers.dart';
import '../../exercises/domain/exercise.dart';
import '../../progress/presentation/overview_view.dart' show regionLabel;
import '../../workout/presentation/workout_format.dart';
import '../domain/recovery.dart';
import 'recovery_format.dart';

/// Opens the check-in for [day] (a day key), starting from [existing] when there is one. Saving a
/// check-in with nothing in it removes the day.
Future<void> showCheckinSheet(BuildContext context, {required String day, DailyCheckin? existing}) {
  final l = AppLocalizations.of(context);
  final now = ProviderScope.containerOf(context, listen: false).read(clockProvider).now();
  return showSwSheet<void>(
    context: context,
    title: l.checkinSheetTitle(formatDay(dayFromKey(day), now, l)),
    expand: true,
    builder: (_) => _CheckinSheet(day: day, existing: existing),
  );
}

class _CheckinSheet extends ConsumerStatefulWidget {
  const _CheckinSheet({required this.day, this.existing});

  final String day;
  final DailyCheckin? existing;

  @override
  ConsumerState<_CheckinSheet> createState() => _CheckinSheetState();
}

class _CheckinSheetState extends ConsumerState<_CheckinSheet> {
  late DailyCheckin _draft = widget.existing ?? DailyCheckin(day: widget.day);
  late final TextEditingController _note = TextEditingController(text: widget.existing?.note ?? '');
  bool _saving = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _editSleep(AppLocalizations l) async {
    final sleep = _draft.sleep;
    final hours = await showSwNumberPad(
      context: context,
      title: l.checkinSleepPadTitle,
      initial: sleep == null ? null : sleep.inMinutes / 60,
      unit: l.checkinHoursUnit,
      step: 0.25,
      max: 24,
      labels: swPadLabels(l),
    );
    if (hours == null || !mounted) return;
    setState(() => _draft = hours <= 0
        ? _draft.copyWith(clearSleep: true)
        : _draft.copyWith(sleep: Duration(minutes: (hours * 60).round())));
  }

  void _setEnergy(int e) =>
      setState(() => _draft = _draft.energy == e ? _draft.copyWith(clearEnergy: true) : _draft.copyWith(energy: e));

  /// Not sore → a little → sore → very sore → not sore.
  void _cycle(String muscleId) {
    final next = {..._draft.soreness};
    final level = next[muscleId];
    if (level == null) {
      next[muscleId] = SorenessLevel.mild;
    } else if (level == SorenessLevel.verySore) {
      next.remove(muscleId);
    } else {
      next[muscleId] = SorenessLevel.values[level.index + 1];
    }
    setState(() => _draft = _draft.copyWith(soreness: next));
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final c = DailyCheckin(
      id: _draft.id,
      day: widget.day,
      sleep: _draft.sleep,
      energy: _draft.energy,
      isRestDay: _draft.isRestDay,
      note: _note.text,
      soreness: _draft.soreness,
    );
    await ref.read(recoveryRepositoryProvider).save(c);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final taxonomy = ref.watch(exerciseTaxonomyProvider).value;
    final d = _draft;

    return ListView(
      padding: EdgeInsets.fromLTRB(0, 0, 0, SwSpace.lg + MediaQuery.paddingOf(context).bottom),
      children: [
        SwListRow(
          title: l.checkinSleep,
          trailing: Text(
            d.sleep == null ? l.bodyNoValue : formatSleep(d.sleep!),
            style: sw.text.numberM.copyWith(color: d.sleep == null ? sw.colors.faint : sw.colors.ink),
          ),
          onTap: () => _editSleep(l),
        ),
        const SwDivider(),
        Padding(
          padding: const EdgeInsets.fromLTRB(SwSpace.gutter, SwSpace.md, SwSpace.gutter, SwSpace.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.checkinEnergy, style: sw.text.subheading),
              const SizedBox(height: SwSpace.sm),
              Row(
                children: [
                  for (var e = 1; e <= 5; e++) ...[
                    if (e > 1) const SizedBox(width: SwSpace.sm),
                    Expanded(child: _EnergyOption(value: e, selected: d.energy == e, onTap: () => _setEnergy(e))),
                  ],
                ],
              ),
              const SizedBox(height: SwSpace.xs),
              ExcludeSemantics(
                child: Text(
                  d.energy == null ? l.checkinEnergyHelp : '${d.energy}/5 · ${energyLabel(d.energy!, l)}',
                  style: sw.text.caption.copyWith(color: sw.colors.muted),
                ),
              ),
            ],
          ),
        ),
        const SwDivider(),
        SwSwitchRow(
          title: l.checkinRestDay,
          subtitle: l.checkinRestDayHelp,
          value: d.isRestDay,
          onChanged: (v) => setState(() => _draft = _draft.copyWith(isRestDay: v)),
        ),
        const SwDivider(),
        Padding(
          padding: const EdgeInsets.fromLTRB(SwSpace.gutter, SwSpace.md, SwSpace.gutter, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.checkinSoreness, style: sw.text.subheading),
              const SizedBox(height: SwSpace.xxs),
              Text(l.checkinSorenessHelp, style: sw.text.caption.copyWith(color: sw.colors.muted)),
              if (taxonomy != null) ..._muscles(context, taxonomy, d),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(SwSpace.gutter, SwSpace.lg, SwSpace.gutter, 0),
          child: SwTextField(label: l.checkinNote, hint: l.bodyNoteHint, controller: _note, maxLines: 3),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(SwSpace.gutter, SwSpace.lg, SwSpace.gutter, 0),
          child: SwButton(label: l.actionSave, expand: true, loading: _saving, onPressed: _saving ? null : _save),
        ),
      ],
    );
  }

  List<Widget> _muscles(BuildContext context, ExerciseTaxonomy taxonomy, DailyCheckin d) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final byRegion = <String, List<MuscleGroup>>{};
    for (final m in taxonomy.muscles) {
      byRegion.putIfAbsent(m.region, () => []).add(m);
    }
    return [
      for (final MapEntry(key: region, value: muscles) in byRegion.entries) ...[
        const SizedBox(height: SwSpace.md),
        Semantics(
            header: true, child: Text(regionLabel(region, l), style: sw.text.label.copyWith(color: sw.colors.muted))),
        Wrap(
          spacing: SwSpace.sm,
          children: [
            for (final m in muscles)
              SwChip(
                label: d.soreness[m.id] == null ? m.name : l.checkinMuscleLevel(m.name, d.soreness[m.id]!.label(l)),
                selected: d.soreness[m.id] != null,
                onChanged: (_) => _cycle(m.id),
              ),
          ],
        ),
      ],
    ];
  }
}

/// One of five energy ratings: the number, with its word read out to screen readers.
class _EnergyOption extends StatelessWidget {
  const _EnergyOption({required this.value, required this.selected, required this.onTap});

  final int value;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.sw.colors;
    return SwPressable(
      onTap: onTap,
      haptic: SwHaptic.selection,
      selected: selected,
      borderRadius: SwRadius.mdAll,
      semanticLabel: l.checkinEnergySemantics(value, energyLabel(value, l)),
      child: AnimatedContainer(
        duration: SwMotion.duration(context, SwMotion.fast),
        height: SwSize.touch,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: selected ? c.primary : c.raised, borderRadius: SwRadius.mdAll),
        child: Text('$value', style: context.sw.text.numberM.copyWith(color: selected ? c.onPrimary : c.ink)),
      ),
    );
  }
}
