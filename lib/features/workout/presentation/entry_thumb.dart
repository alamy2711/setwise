import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/design_system.dart';
import '../../exercises/application/exercise_providers.dart';
import '../../exercises/domain/exercise.dart';
import '../../exercises/presentation/exercise_thumb.dart';

/// The muscles an exercise works, from the library: primary (or its category's usual ones when
/// the dataset lists none) and secondary. Null while loading or if the exercise is gone.
({Exercise exercise, Set<String> primary, Set<String> secondary})? entryMuscles(WidgetRef ref, String exerciseId) {
  final detail = ref.watch(exerciseDetailProvider(exerciseId)).value;
  if (detail == null) return null;
  return (
    exercise: detail.exercise,
    primary: visibleMuscles(detail.exercise),
    secondary: {
      for (final MapEntry(:key, :value) in detail.muscles.entries)
        if (value == MuscleRole.secondary) key,
    },
  );
}

/// [ExerciseThumb] for a workout entry, looked up by the exercise id its snapshot keeps.
class EntryThumb extends ConsumerWidget {
  const EntryThumb({super.key, required this.exerciseId, this.size = 48});

  final String exerciseId;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = entryMuscles(ref, exerciseId);
    if (m == null) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: context.sw.colors.raised, borderRadius: BorderRadius.circular(size * 0.28)),
      );
    }
    return ExerciseThumb(exercise: m.exercise, size: size, secondary: m.secondary);
  }
}
