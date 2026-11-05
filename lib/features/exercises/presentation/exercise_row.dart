import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/exercise.dart';

/// "Chest · Barbell", plus "Your exercise" / "Archived" when they apply.
String exerciseMeta(AppLocalizations l, ExerciseTaxonomy? t, Exercise e) => [
      t?.category(e.categoryId)?.name,
      t?.equipmentKind(e.equipmentKindId)?.name,
      if (e.source == ExerciseSource.custom) l.exerciseCustom,
      if (e.archived) l.exerciseArchived,
    ].whereType<String>().join(' · ');

/// One exercise in a list: name, meta line, and quiet pin / favourite markers.
class ExerciseRow extends StatelessWidget {
  const ExerciseRow({
    super.key,
    required this.exercise,
    required this.taxonomy,
    required this.onTap,
    this.pinned = false,
    this.favorite = false,
  });

  final Exercise exercise;
  final ExerciseTaxonomy? taxonomy;
  final VoidCallback onTap;
  final bool pinned;
  final bool favorite;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final faint = context.sw.colors.faint;
    final meta = exerciseMeta(l, taxonomy, exercise);
    return SwListRow(
      title: exercise.displayName,
      subtitle: meta.isEmpty ? null : meta,
      onTap: onTap,
      trailing: pinned || favorite
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (pinned) Icon(LucideIcons.pin, size: SwSize.iconSmall, color: faint, semanticLabel: l.exercisePinned),
                if (pinned && favorite) const SizedBox(width: SwSpace.xs),
                if (favorite) Icon(LucideIcons.star, size: SwSize.iconSmall, color: faint, semanticLabel: l.exerciseFavorite),
              ],
            )
          : null,
    );
  }
}

SwNumberPadLabels numberPadLabels(AppLocalizations l) => SwNumberPadLabels(
      done: l.actionDone,
      backspace: l.actionBackspace,
      decrease: l.actionDecrease,
      increase: l.actionIncrease,
    );
