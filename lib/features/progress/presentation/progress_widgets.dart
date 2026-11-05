import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/components/progress_visuals.dart';
import '../../../core/design_system/design_system.dart';
import '../../exercises/application/exercise_providers.dart';
import '../../exercises/presentation/exercise_thumb.dart';

/// [ExerciseThumb] for an exercise known only by id: a plain tile until its details load.
class ProgressExerciseThumb extends ConsumerWidget {
  const ProgressExerciseThumb({super.key, required this.exerciseId, this.size = 48});

  final String exerciseId;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exercise = ref.watch(exerciseDetailProvider(exerciseId)).value?.exercise;
    if (exercise != null) return ExcludeSemantics(child: ExerciseThumb(exercise: exercise, size: size));
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(color: context.sw.colors.raised, borderRadius: BorderRadius.circular(size * 0.28)),
      ),
    );
  }
}

/// A row in a Progress list: a visual on the left, a name with one short meta line, and a figure on
/// the right in large numerals.
class ProgressFigureRow extends StatelessWidget {
  const ProgressFigureRow({
    super.key,
    required this.leading,
    required this.title,
    required this.value,
    this.subtitle,
    this.unit,
    this.valueColor,
    this.onTap,
    this.semanticLabel,
  });

  final Widget leading;
  final String title;
  final String? subtitle;
  final String value;
  final String? unit;
  final Color? valueColor;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final c = sw.colors;
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: SwSpace.md, vertical: SwSpace.sm),
        child: Row(
          children: [
            leading,
            const SizedBox(width: SwSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: sw.text.subheading, maxLines: 1, overflow: TextOverflow.ellipsis),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: sw.text.caption.copyWith(color: c.muted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            const SizedBox(width: SwSpace.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(value, style: sw.text.numberL.copyWith(color: valueColor ?? c.ink), maxLines: 1),
                if (unit != null) Text(unit!, style: sw.text.caption.copyWith(color: c.muted)),
              ],
            ),
          ],
        ),
      ),
    );
    final label = semanticLabel ?? [title, ?subtitle, '$value${unit == null ? '' : ' $unit'}'].join(', ');
    if (onTap == null) return Semantics(container: true, label: label, child: ExcludeSemantics(child: row));
    return SwPressable(
      onTap: onTap,
      borderRadius: SwRadius.mdAll,
      pressedScale: 0.99,
      semanticLabel: label,
      child: ExcludeSemantics(child: row),
    );
  }
}

/// A card holding rows with hairlines between them.
class ProgressRowsCard extends StatelessWidget {
  const ProgressRowsCard({super.key, required this.children, this.footer});

  final List<Widget> children;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => SwCard(
        padding: const EdgeInsets.symmetric(vertical: SwSpace.xs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SwDivider(indent: SwSpace.md + 48 + SwSpace.md),
              children[i],
            ],
            ?footer,
          ],
        ),
      );
}

/// The medal beside a record.
class RecordBadge extends StatelessWidget {
  const RecordBadge({super.key, this.size = 48});

  final double size;

  @override
  Widget build(BuildContext context) => SwIconBadge(icon: SwIcons.record, size: size);
}
