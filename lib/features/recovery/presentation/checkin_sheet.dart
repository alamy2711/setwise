import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/design_system/components/home_components.dart';
import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/labels.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../exercises/application/exercise_providers.dart';
import '../../exercises/domain/exercise.dart';
import '../../workout/presentation/workout_format.dart';
import '../domain/recovery.dart';
import 'energy_faces.dart';
import 'recovery_format.dart';
import 'soreness_map.dart';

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
  late bool _noteOpen = (widget.existing?.note ?? '').isNotEmpty;
  bool _saving = false;

  static const _sleepStep = Duration(minutes: 15);
  static const _sleepMax = Duration(hours: 16);
  static const _sleepStart = Duration(hours: 7);

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _stepSleep(int direction) {
    final current = _draft.sleep;
    var next = current == null ? _sleepStart : current + _sleepStep * direction;
    if (next > _sleepMax) next = _sleepMax;
    setState(() => _draft = next <= Duration.zero ? _draft.copyWith(clearSleep: true) : _draft.copyWith(sleep: next));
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
    final c = sw.colors;
    final taxonomy = ref.watch(exerciseTaxonomyProvider).value;
    final d = _draft;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(SwSpace.gutter, SwSpace.xs, SwSpace.gutter, SwSpace.lg),
            children: [
              Row(
                children: [
                  HomeIconBadge(icon: HomeIcons.moon, size: 40, color: d.sleep == null ? c.muted : c.accent),
                  const SizedBox(width: SwSpace.md),
                  Expanded(child: Text(l.checkinSleep, style: sw.text.subheading)),
                  HomeStepper(
                    value: d.sleep == null ? '–' : formatSleep(d.sleep!),
                    unit: d.sleep == null ? null : l.checkinHoursUnit,
                    ghost: d.sleep == null,
                    large: true,
                    label: l.checkinSleep,
                    decreaseLabel: l.homeV2SleepLess,
                    increaseLabel: l.homeV2SleepMore,
                    canDecrease: d.sleep != null,
                    canIncrease: d.sleep == null || d.sleep! < _sleepMax,
                    onStep: _stepSleep,
                    valueWidth: 92,
                  ),
                ],
              ),
              const SizedBox(height: SwSpace.lg),
              EnergyFaces(value: d.energy, onSelect: _setEnergy),
              const SizedBox(height: SwSpace.lg),
              if (taxonomy != null) ..._soreness(context, taxonomy, d),
              const SizedBox(height: SwSpace.md),
              Container(
                decoration: BoxDecoration(color: c.raised, borderRadius: SwRadius.mdAll),
                child: SwSwitchRow(
                  title: l.checkinRestDay,
                  value: d.isRestDay,
                  onChanged: (v) => setState(() => _draft = _draft.copyWith(isRestDay: v)),
                ),
              ),
              const SizedBox(height: SwSpace.md),
              if (_noteOpen)
                SwTextField(label: l.checkinNote, controller: _note, maxLines: 3, autofocus: _note.text.isEmpty)
              else
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: SwButton(
                    label: l.checkinNote,
                    icon: SwIcons.plus,
                    variant: SwButtonVariant.ghost,
                    size: SwButtonSize.compact,
                    onPressed: () => setState(() => _noteOpen = true),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            SwSpace.gutter,
            SwSpace.sm,
            SwSpace.gutter,
            SwSpace.lg + MediaQuery.paddingOf(context).bottom,
          ),
          child: HomeActionButton(label: l.actionSave, icon: SwIcons.check, onPressed: _saving ? null : _save),
        ),
      ],
    );
  }

  List<Widget> _soreness(BuildContext context, ExerciseTaxonomy taxonomy, DailyCheckin d) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final drawn = {...?BodyArt.loaded?.front.muscles, ...?BodyArt.loaded?.back.muscles};
    // Sore muscles, and any the figure can't show (all of them until it has loaded), so each stays
    // one tap away.
    final chips = [
      for (final m in taxonomy.muscles)
        if (d.soreness[m.id] != null || drawn.isEmpty || !drawn.contains(m.id)) m,
    ];
    return [
      Container(
        height: 280,
        padding: const EdgeInsets.symmetric(vertical: SwSpace.md),
        decoration: BoxDecoration(color: sw.colors.raised, borderRadius: SwRadius.lgAll),
        child: SorenessMap(soreness: d.soreness, taxonomy: taxonomy, onTapMuscle: _cycle),
      ),
      if (chips.isNotEmpty) ...[
        const SizedBox(height: SwSpace.xs),
        Wrap(
          spacing: SwSpace.sm,
          children: [
            for (final m in chips)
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
