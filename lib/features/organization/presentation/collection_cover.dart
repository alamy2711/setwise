import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/design_system.dart';
import '../../exercises/application/exercise_providers.dart';
import '../../exercises/domain/exercise.dart';
import '../../exercises/presentation/exercise_thumb.dart';
import '../application/organization_providers.dart';

/// A collection at a glance: its first four exercises' body maps in a 2 × 2 tile, or a folder
/// icon while it is empty.
class CollectionCover extends ConsumerWidget {
  const CollectionCover({super.key, required this.collectionId, this.size = 56});

  final String collectionId;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.sw.colors;
    final ids = ref.watch(collectionExerciseIdsProvider(collectionId)).value ?? const <String>[];
    final all = ref.watch(exercisesProvider(const ExerciseQuery())).value ?? const <Exercise>[];
    final byId = {for (final e in all) e.id: e};
    final shown = [for (final id in ids) ?byId[id]].take(4).toList();
    final radius = BorderRadius.circular(size * 0.28);
    final cell = (size - 6) / 2;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: c.raised, borderRadius: radius),
        padding: const EdgeInsets.all(2),
        child: shown.isEmpty
            ? Center(child: SwIcon(SwIcons.folderPlus, size: size * 0.42, color: c.faint))
            : Wrap(
                spacing: 2,
                runSpacing: 2,
                children: [
                  for (final e in shown)
                    Container(
                      width: cell,
                      height: cell,
                      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(cell * 0.3)),
                      padding: const EdgeInsets.all(2),
                      child: RepaintBoundary(child: SwBodyMap(primary: visibleMuscles(e), focus: true)),
                    ),
                ],
              ),
      ),
    );
  }
}
