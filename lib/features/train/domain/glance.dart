/// What the at-a-glance screens (Train, History, templates) draw their pictures from: which
/// exercises a workout or template holds, how many sets each, and the muscles they work.
class WorkedExercise {
  const WorkedExercise({
    required this.exerciseId,
    required this.categoryId,
    required this.sets,
    this.primary = const {},
    this.secondary = const {},
  });

  final String exerciseId;
  final String categoryId;

  /// Completed work sets (a workout) or planned sets (a template).
  final int sets;
  final Set<String> primary;
  final Set<String> secondary;
}

/// Muscle id → sets that worked it: a primary muscle counts each set once, a secondary one half.
/// Exercises without muscles in the dataset count toward [fallback]'s muscles for their category,
/// so every exercise still shows up on the figure.
Map<String, double> muscleSets(Iterable<WorkedExercise> exercises, {Map<String, Set<String>> fallback = const {}}) {
  final out = <String, double>{};
  void add(String m, double v) => out[m] = (out[m] ?? 0) + v;
  for (final e in exercises) {
    if (e.sets <= 0) continue;
    final primary = e.primary.isEmpty && e.secondary.isEmpty ? fallback[e.categoryId] ?? const {} : e.primary;
    for (final m in primary) {
      add(m, e.sets.toDouble());
    }
    for (final m in e.secondary) {
      add(m, e.sets / 2);
    }
  }
  return out;
}

/// Sets per muscle as a 0..1 heat: [full] sets or more is the hottest.
Map<String, double> muscleHeat(Map<String, double> sets, {double full = 6}) => {
      for (final MapEntry(:key, :value) in sets.entries)
        if (value > 0) key: (value / full).clamp(0.15, 1.0),
    };

abstract interface class GlanceRepository {
  /// A workout's exercises with their completed work sets (warm-ups left out).
  Future<List<WorkedExercise>> sessionExercises(String sessionId);

  /// Every template's exercises with their planned sets, keyed by template id, in template order.
  Stream<Map<String, List<WorkedExercise>>> watchTemplateExercises();

  /// Changes whenever finished workouts change.
  Stream<String> watchFinishedVersion();
}
