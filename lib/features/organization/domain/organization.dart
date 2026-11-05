import '../../exercises/domain/exercise.dart';
import '../../exercises/domain/search_ranking.dart';

/// How often and how recently an exercise was trained (finished, non-deleted sessions).
class ExerciseUsage {
  const ExerciseUsage({required this.exerciseId, required this.lastUsedAt, required this.sessionCount});

  final String exerciseId;
  final DateTime lastUsedAt;

  /// Distinct sessions within the usage window (90 days).
  final int sessionCount;
}

abstract interface class OrganizationRepository {
  Stream<Set<String>> watchFavoriteIds();

  /// Pinned exercise ids in the user's order.
  Stream<List<String>> watchPinnedIds();

  Future<void> setFavorite(String exerciseId, {required bool favorite});

  Future<void> setPinned(String exerciseId, {required bool pinned});

  /// Moves a pinned exercise to [newIndex] in the pinned order.
  Future<void> movePin(String exerciseId, int newIndex);

  /// Usage over the last [window], newest first.
  Stream<List<ExerciseUsage>> watchUsage({Duration window = const Duration(days: 90)});
}

enum PickerSection { pinned, favorites, frequent, recent, all, results }

class PickerGroup {
  const PickerGroup(this.section, this.exercises);

  final PickerSection section;
  final List<Exercise> exercises;
}

/// The smart picker's order (ROADMAP Phase 2.3): pinned → favorites → frequent → recent → all.
/// Each exercise appears once, in the first group it qualifies for.
///
/// With a search [query], the result is one group ranked by relevance, where pinned, favourite and
/// recently used exercises move ahead of others that match equally well.
List<PickerGroup> buildPickerGroups({
  required List<Exercise> all,
  required List<String> pinnedIds,
  required Set<String> favoriteIds,
  required List<ExerciseUsage> usage,
  String query = '',
  int frequentLimit = 6,
  int recentLimit = 6,
  int frequentMinSessions = 2,
}) {
  final byId = {for (final e in all) e.id: e};
  if (query.trim().isNotEmpty) {
    final priority = <String, int>{
      for (final u in usage) u.exerciseId: 2,
      for (final id in favoriteIds) id: 1,
      for (final id in pinnedIds) id: 0,
    };
    return [PickerGroup(PickerSection.results, rankByRelevance(all, query, priority: priority))];
  }

  final used = <String>{};
  List<Exercise> take(Iterable<String> ids, [int? limit]) {
    final out = <Exercise>[];
    for (final id in ids) {
      if (limit != null && out.length >= limit) break;
      final e = byId[id];
      if (e == null || !used.add(id)) continue;
      out.add(e);
    }
    return out;
  }

  final pinned = take(pinnedIds);
  final favorites = take(
    favoriteIds.where(byId.containsKey).toList()
      ..sort((a, b) => byId[a]!.displayName.toLowerCase().compareTo(byId[b]!.displayName.toLowerCase())),
  );
  final frequentIds = (usage.where((u) => u.sessionCount >= frequentMinSessions).toList()
        ..sort((a, b) {
          final c = b.sessionCount.compareTo(a.sessionCount);
          return c != 0 ? c : b.lastUsedAt.compareTo(a.lastUsedAt);
        }))
      .map((u) => u.exerciseId);
  final frequent = take(frequentIds, frequentLimit);
  final recentIds = (usage.toList()..sort((a, b) => b.lastUsedAt.compareTo(a.lastUsedAt))).map((u) => u.exerciseId);
  final recent = take(recentIds, recentLimit);
  final rest = [for (final e in all) if (!used.contains(e.id)) e];

  return [
    if (pinned.isNotEmpty) PickerGroup(PickerSection.pinned, pinned),
    if (favorites.isNotEmpty) PickerGroup(PickerSection.favorites, favorites),
    if (frequent.isNotEmpty) PickerGroup(PickerSection.frequent, frequent),
    if (recent.isNotEmpty) PickerGroup(PickerSection.recent, recent),
    if (rest.isNotEmpty) PickerGroup(PickerSection.all, rest),
  ];
}
