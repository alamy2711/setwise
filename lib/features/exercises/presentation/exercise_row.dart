import 'package:flutter/material.dart';

import '../../../core/design_system/design_system.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/exercise.dart';
import 'exercise_thumb.dart';

/// The one quiet line under a row's name, when the exercise is the user's own or archived. What
/// it trains and with what are in the thumbnail.
String? exerciseMeta(AppLocalizations l, Exercise e) {
  final parts = [
    if (e.source == ExerciseSource.custom) l.exerciseCustom,
    if (e.archived) l.exerciseArchived,
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}

/// One exercise in a list: thumbnail, name, small pin / favourite marks. Always [extent] tall, so
/// long lists can lay out without measuring rows.
class ExerciseRow extends StatelessWidget {
  const ExerciseRow({
    super.key,
    required this.exercise,
    required this.taxonomy,
    required this.onTap,
    this.pinned = false,
    this.favorite = false,
    this.meta,
    this.selected,
    this.trailing,
    this.padding = const EdgeInsets.symmetric(horizontal: SwSpace.gutter),
  });

  static const double extent = 72;

  final Exercise exercise;
  final ExerciseTaxonomy? taxonomy;
  final VoidCallback? onTap;
  final bool pinned;
  final bool favorite;

  /// Replaces the default meta line ([exerciseMeta]).
  final String? meta;

  /// Non-null makes the row a checkbox (the picker's multi-select): a tick replaces the trailing.
  final bool? selected;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sw = context.sw;
    final c = sw.colors;
    final line = meta ?? exerciseMeta(l, exercise);
    final ticked = selected;
    final row = SizedBox(
      height: extent,
      child: Padding(
        padding: padding,
        child: Row(
          children: [
            ExerciseThumb(exercise: exercise, semanticLabel: exerciseThumbLabel(l, taxonomy, exercise)),
            const SizedBox(width: SwSpace.md + 2),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(exercise.displayName, style: sw.text.subheading, maxLines: 1, overflow: TextOverflow.ellipsis),
                  if (line != null)
                    Text(
                      line,
                      style: sw.text.caption.copyWith(color: c.faint),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            if (pinned) ...[
              const SizedBox(width: SwSpace.sm),
              SwIcon(SwIcons.pin, size: SwSize.iconSmall, color: c.faint, semanticLabel: l.exercisePinned),
            ],
            if (favorite) ...[
              const SizedBox(width: SwSpace.sm),
              SwIcon(SwIcons.star, size: SwSize.iconSmall, color: c.accent, semanticLabel: l.exerciseFavorite),
            ],
            if (ticked != null) ...[
              const SizedBox(width: SwSpace.md),
              _Tick(on: ticked),
            ] else if (trailing != null) ...[
              const SizedBox(width: SwSpace.xs),
              trailing!,
            ],
          ],
        ),
      ),
    );
    // One node per row for screen readers: "Chest · Barbell, Bench press, button".
    if (onTap == null) return MergeSemantics(child: row);
    return MergeSemantics(
      child: Semantics(
        selected: ticked,
        child: SwPressable(onTap: onTap, pressedScale: 0.985, borderRadius: SwRadius.mdAll, child: row),
      ),
    );
  }
}

class _Tick extends StatelessWidget {
  const _Tick({required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) {
    final c = context.sw.colors;
    return AnimatedContainer(
      duration: SwMotion.duration(context, SwMotion.fast),
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: on ? c.accent : const Color(0x00000000),
        shape: BoxShape.circle,
        border: Border.all(color: on ? c.accent : c.lineStrong, width: 2),
      ),
      alignment: Alignment.center,
      child: on ? SwIcon(SwIcons.check, size: SwSize.iconSmall, color: c.onAccent, strokeWidth: 2.5) : null,
    );
  }
}

SwNumberPadLabels numberPadLabels(AppLocalizations l) => SwNumberPadLabels(
      done: l.actionDone,
      backspace: l.actionBackspace,
      decrease: l.actionDecrease,
      increase: l.actionIncrease,
    );
