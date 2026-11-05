import 'package:flutter/material.dart';

import '../../../core/design_system/components/library_tiles.dart';
import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/exercise.dart';
import 'exercise_thumb.dart';

/// The key to a body map: a swatch in the accent before the main muscles, a lighter one before
/// the ones also worked. Either text may be empty.
class MuscleLegend extends StatelessWidget {
  const MuscleLegend({super.key, required this.primary, this.secondary = ''});

  final String primary;
  final String secondary;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final c = sw.colors;
    Widget key(Color color, String text, String role, TextStyle style) => MergeSemantics(
          child: Semantics(
            label: role,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
                  ),
                ),
                const SizedBox(width: SwSpace.sm),
                Flexible(child: Text(text, style: style)),
              ],
            ),
          ),
        );
    return Wrap(
      spacing: SwSpace.lg,
      runSpacing: SwSpace.xs,
      children: [
        if (primary.isNotEmpty) key(c.accent, primary, l.exerciseMusclesPrimary, sw.text.bodyStrong),
        if (secondary.isNotEmpty)
          key(
            Color.lerp(c.lineStrong, c.accent, 0.45)!,
            secondary,
            l.exerciseMusclesSecondary,
            sw.text.body.copyWith(color: c.muted),
          ),
      ],
    );
  }
}

/// Categories as one scrolling row of chips, each with a small body showing what it trains.
/// One category at a time; tapping the chosen one clears it.
class CategoryChipRow extends StatelessWidget {
  const CategoryChipRow({super.key, required this.categories, required this.selected, required this.onChanged});

  final List<ExerciseCategory> categories;
  final String? selected;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: SwSize.touch,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: SwSpace.gutter),
          children: [
            for (final c in categories)
              Padding(
                padding: const EdgeInsets.only(right: SwSpace.sm),
                child: SwVisualChip(
                  label: c.name,
                  selected: selected == c.id,
                  leading: categoryMuscles[c.id] == null
                      ? null
                      : SwBodyMap(primary: categoryMuscles[c.id]!, focus: true),
                  onChanged: (on) => onChanged(on ? c.id : null),
                ),
              ),
          ],
        ),
      );
}

/// Equipment kinds, the most common first. Kinds not listed (user-added) follow in their order.
List<EquipmentKind> byCommonness(List<EquipmentKind> kinds) {
  const order = [
    'barbell', 'dumbbell', 'machine', 'cable', 'bodyweight', 'kettlebell', //
    'ez_bar', 'smith_machine', 'pullup_bar', 'bands', 'other',
  ];
  int rank(EquipmentKind k) => order.contains(k.id) ? order.indexOf(k.id) : order.length;
  return [...kinds]..sort((a, b) => rank(a).compareTo(rank(b)));
}

/// Equipment kinds as a scrolling row of icon toggles. Several can be on at once.
class EquipmentChipRow extends StatelessWidget {
  const EquipmentChipRow({super.key, required this.kinds, required this.selected, required this.onChanged});

  final List<EquipmentKind> kinds;
  final Set<String> selected;
  final ValueChanged<Set<String>> onChanged;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: SwSize.touch,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: SwSpace.gutter),
          children: [
            for (final k in byCommonness(kinds))
              Padding(
                padding: const EdgeInsets.only(right: SwSpace.sm),
                child: SwIconChip(
                  icon: SwIcons.forEquipmentKind(k.id),
                  label: k.name,
                  selected: selected.contains(k.id),
                  onChanged: (on) => onChanged(on ? {...selected, k.id} : ({...selected}..remove(k.id))),
                ),
              ),
          ],
        ),
      );
}
