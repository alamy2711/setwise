import 'package:flutter/widgets.dart';

import '../../../core/design_system/design_system.dart';
import '../domain/exercise.dart';

/// Muscles to light for an exercise: its primary muscles, or, for the dataset entries that list
/// none, the usual ones for its category, so every exercise still shows where it works.
Set<String> visibleMuscles(Exercise e) =>
    e.primaryMuscleIds.isNotEmpty ? e.primaryMuscleIds.toSet() : categoryMuscles[e.categoryId] ?? const {};

const categoryMuscles = <String, Set<String>>{
  'chest': {'chest'},
  'back': {'lats', 'middle_back'},
  'shoulders': {'shoulders'},
  'arms': {'biceps', 'triceps'},
  'legs': {'quadriceps', 'glutes', 'hamstrings'},
  'calves': {'calves'},
  'abs': {'abdominals'},
  'cardio': {'quadriceps', 'calves'},
};

/// An exercise at a glance: the body map cropped to the worked muscles, with the equipment icon
/// in the corner. Used in lists, the picker and the workout.
class ExerciseThumb extends StatelessWidget {
  const ExerciseThumb({super.key, required this.exercise, this.size = 56, this.secondary = const {}});

  final Exercise exercise;
  final double size;

  /// Secondary muscles, when known (the exercise page has them; list rows don't).
  final Set<String> secondary;

  @override
  Widget build(BuildContext context) {
    final sw = context.sw;
    final badge = (size * 0.36).clamp(16.0, 28.0);
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(color: sw.colors.raised, borderRadius: BorderRadius.circular(size * 0.28)),
        child: Stack(
          children: [
            Positioned.fill(
              child: Padding(
                padding: EdgeInsets.all(size * 0.06),
                child: SwBodyMap(primary: visibleMuscles(exercise), secondary: secondary, focus: true),
              ),
            ),
            Positioned(
              right: size * 0.04,
              bottom: size * 0.04,
              child: Container(
                width: badge,
                height: badge,
                decoration: BoxDecoration(color: sw.colors.surface, borderRadius: BorderRadius.circular(badge / 2)),
                alignment: Alignment.center,
                child: SwIcon(
                  SwIcons.forEquipmentKind(exercise.equipmentKindId),
                  size: badge * 0.68,
                  color: sw.colors.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
