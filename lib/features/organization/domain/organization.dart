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

/// A user-ordered list of exercises.
class ExerciseCollection {
  const ExerciseCollection({required this.id, required this.name, required this.sortKey, required this.count});

  final String id;
  final String name;
  final String sortKey;
  final int count;
}

class ExerciseTag {
  const ExerciseTag({required this.id, required this.name, this.count = 0});

  final String id;
  final String name;

  /// Exercises carrying the tag (0 where it isn't counted).
  final int count;
}

/// Thrown when a tag would get the same name as another one (names ignore case).
class DuplicateTagName implements Exception {
  const DuplicateTagName(this.existingId);

  final String existingId;
}

/// How the library lists exercises. The choice is a setting (`library.sort`).
enum ExerciseSort {
  name('name'),
  recent('recent'),
  frequent('frequent');

  const ExerciseSort(this.dbValue);

  final String dbValue;

  static ExerciseSort fromDb(Object? v) => values.firstWhere((s) => s.dbValue == v, orElse: () => name);
}

/// Orders [list] by [sort]. Usage ties, and exercises never used, fall back to name order, which
/// is how [list] arrives from the repository.
List<Exercise> sortExercises(List<Exercise> list, ExerciseSort sort, List<ExerciseUsage> usage) {
  if (sort == ExerciseSort.name) return list;
  final byId = {for (final u in usage) u.exerciseId: u};
  final indexed = [for (var i = 0; i < list.length; i++) (i, list[i])];
  int compare((int, Exercise) a, (int, Exercise) b) {
    final ua = byId[a.$2.id];
    final ub = byId[b.$2.id];
    if (ua == null || ub == null) {
      if (ua != null) return -1;
      if (ub != null) return 1;
      return a.$1.compareTo(b.$1);
    }
    final c = switch (sort) {
      ExerciseSort.recent => ub.lastUsedAt.compareTo(ua.lastUsedAt),
      ExerciseSort.frequent => ub.sessionCount != ua.sessionCount
          ? ub.sessionCount.compareTo(ua.sessionCount)
          : ub.lastUsedAt.compareTo(ua.lastUsedAt),
      ExerciseSort.name => 0,
    };
    return c != 0 ? c : a.$1.compareTo(b.$1);
  }

  indexed.sort(compare);
  return [for (final (_, e) in indexed) e];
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

  /// Usage over all finished workouts, re-read only when finished workouts change (D14). For the
  /// library's "recently used" and "most used" orders.
  Stream<List<ExerciseUsage>> watchAllTimeUsage();

  // Collections, in the user's order.
  Stream<List<ExerciseCollection>> watchCollections();
  Stream<ExerciseCollection?> watchCollection(String id);

  /// The collection's exercise ids in the user's order.
  Stream<List<String>> watchCollectionExerciseIds(String collectionId);

  /// Ids of the collections [exerciseId] is in.
  Stream<Set<String>> watchCollectionsOf(String exerciseId);
  Future<String> createCollection(String name);
  Future<void> renameCollection(String id, String name);
  Future<void> deleteCollection(String id);
  Future<void> moveCollection(String id, int newIndex);

  /// Adds at the end. Adding an exercise that is already there changes nothing.
  Future<void> addToCollection(String collectionId, String exerciseId);
  Future<void> removeFromCollection(String collectionId, String exerciseId);
  Future<void> moveInCollection(String collectionId, String exerciseId, int newIndex);

  // Tags, alphabetical.
  Stream<List<ExerciseTag>> watchTags();
  Stream<List<ExerciseTag>> watchTagsOf(String exerciseId);

  /// Creates a tag, or returns the existing one with the same name (ignoring case).
  Future<String> createTag(String name);

  /// Throws [DuplicateTagName] when another tag already has [name].
  Future<void> renameTag(String id, String name);
  Future<void> deleteTag(String id);
  Future<void> setTagged(String exerciseId, String tagId, {required bool tagged});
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
  final rest = [
    for (final e in all)
      if (!used.contains(e.id)) e,
  ];

  return [
    if (pinned.isNotEmpty) PickerGroup(PickerSection.pinned, pinned),
    if (favorites.isNotEmpty) PickerGroup(PickerSection.favorites, favorites),
    if (frequent.isNotEmpty) PickerGroup(PickerSection.frequent, frequent),
    if (recent.isNotEmpty) PickerGroup(PickerSection.recent, recent),
    if (rest.isNotEmpty) PickerGroup(PickerSection.all, rest),
  ];
}
