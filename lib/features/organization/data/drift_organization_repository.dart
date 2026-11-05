import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/change_signals.dart';
import '../../../core/time/clock.dart';
import '../../../core/utils/ids.dart';
import '../../../core/utils/sort_key.dart';
import '../domain/organization.dart';

class DriftOrganizationRepository implements OrganizationRepository {
  DriftOrganizationRepository(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  @override
  Stream<Set<String>> watchFavoriteIds() =>
      _db.select(_db.exerciseFavorites).watch().map((rows) => {for (final r in rows) r.exerciseId});

  @override
  Stream<List<String>> watchPinnedIds() =>
      (_db.select(_db.exercisePins)..orderBy([(t) => OrderingTerm(expression: t.sortKey)]))
          .watch()
          .map((rows) => [for (final r in rows) r.exerciseId]);

  @override
  Future<void> setFavorite(String exerciseId, {required bool favorite}) async {
    if (favorite) {
      await _db.into(_db.exerciseFavorites).insert(
            ExerciseFavoritesCompanion.insert(exerciseId: exerciseId, createdAt: _clock.now().ms),
            mode: InsertMode.insertOrIgnore,
          );
    } else {
      await (_db.delete(_db.exerciseFavorites)..where((t) => t.exerciseId.equals(exerciseId))).go();
    }
  }

  @override
  Future<void> setPinned(String exerciseId, {required bool pinned}) async {
    if (!pinned) {
      await (_db.delete(_db.exercisePins)..where((t) => t.exerciseId.equals(exerciseId))).go();
      return;
    }
    await _db.transaction(() async {
      final last = await (_db.select(_db.exercisePins)
            ..orderBy([(t) => OrderingTerm(expression: t.sortKey, mode: OrderingMode.desc)])
            ..limit(1))
          .getSingleOrNull();
      await _db.into(_db.exercisePins).insert(
            ExercisePinsCompanion.insert(exerciseId: exerciseId, sortKey: SortKey.after(last?.sortKey)),
            mode: InsertMode.insertOrIgnore,
          );
    });
  }

  @override
  Future<void> movePin(String exerciseId, int newIndex) async {
    await _db.transaction(() async {
      final rows = await (_db.select(_db.exercisePins)..orderBy([(t) => OrderingTerm(expression: t.sortKey)])).get();
      final others = rows.where((r) => r.exerciseId != exerciseId).toList();
      final i = newIndex.clamp(0, others.length);
      final key = SortKey.between(i == 0 ? null : others[i - 1].sortKey, i == others.length ? null : others[i].sortKey);
      await (_db.update(_db.exercisePins)..where((t) => t.exerciseId.equals(exerciseId)))
          .write(ExercisePinsCompanion(sortKey: Value(key)));
    });
  }

  @override
  Stream<List<ExerciseUsage>> watchUsage({Duration window = const Duration(days: 90)}) {
    final since = _clock.now().subtract(window).ms;
    return _db
        .customSelect(
          '''
          SELECT se.exercise_id AS exercise_id, MAX(s.started_at) AS last_used, COUNT(DISTINCT s.id) AS sessions
          FROM session_exercises se
          JOIN workout_sessions s ON s.id = se.session_id
          WHERE s.deleted_at IS NULL AND s.status = 'finished' AND s.started_at >= ?
          GROUP BY se.exercise_id
          ORDER BY last_used DESC
          ''',
          variables: [Variable.withInt(since)],
          readsFrom: {_db.sessionExercises, _db.workoutSessions},
        )
        .watch()
        .map(_usage);
  }

  static List<ExerciseUsage> _usage(List<QueryRow> rows) => [
        for (final r in rows)
          ExerciseUsage(
            exerciseId: r.read<String>('exercise_id'),
            lastUsedAt: fromMs(r.read<int>('last_used')),
            sessionCount: r.read<int>('sessions'),
          ),
      ];

  @override
  Stream<List<ExerciseUsage>> watchAllTimeUsage() => watchFinishedWorkoutsVersion(_db).asyncMap(
        (_) async => _usage(await _db.customSelect('''
          SELECT se.exercise_id AS exercise_id, MAX(s.started_at) AS last_used, COUNT(DISTINCT s.id) AS sessions
          FROM session_exercises se
          JOIN workout_sessions s ON s.id = se.session_id
          WHERE s.deleted_at IS NULL AND s.status = 'finished'
          GROUP BY se.exercise_id
          ''').get()),
      );

  int get _now => _clock.now().ms;

  /// A key that places a row at [index] among [others] (already sorted).
  static String _keyAt(List<String> others, int index) {
    final i = index.clamp(0, others.length);
    return SortKey.between(i == 0 ? null : others[i - 1], i == others.length ? null : others[i]);
  }

  // ---------------------------------------------------------------------------------------------
  // Collections

  /// Counts leave out archived exercises, which the collection screen doesn't list either.
  static const _collectionSql = '''
    SELECT c.*, (SELECT COUNT(*) FROM collection_items i JOIN exercises e ON e.id = i.exercise_id
                 WHERE i.collection_id = c.id AND e.archived_at IS NULL) AS n
    FROM collections c
  ''';

  ExerciseCollection _collection(QueryRow r) {
    final c = _db.collections.map(r.data);
    return ExerciseCollection(id: c.id, name: c.name, sortKey: c.sortKey, count: r.read<int>('n'));
  }

  @override
  Stream<List<ExerciseCollection>> watchCollections() => _db
      .customSelect('$_collectionSql ORDER BY c.sort_key', readsFrom: {_db.collections, _db.collectionItems, _db.exercises})
      .watch()
      .map((rows) => rows.map(_collection).toList());

  @override
  Stream<ExerciseCollection?> watchCollection(String id) => _db
      .customSelect(
        '$_collectionSql WHERE c.id = ?',
        variables: [Variable.withString(id)],
        readsFrom: {_db.collections, _db.collectionItems, _db.exercises},
      )
      .watch()
      .map((rows) => rows.isEmpty ? null : _collection(rows.single));

  @override
  Stream<List<String>> watchCollectionExerciseIds(String collectionId) => (_db.select(_db.collectionItems)
        ..where((t) => t.collectionId.equals(collectionId))
        ..orderBy([(t) => OrderingTerm(expression: t.sortKey)]))
      .watch()
      .map((rows) => [for (final r in rows) r.exerciseId]);

  @override
  Stream<Set<String>> watchCollectionsOf(String exerciseId) =>
      (_db.select(_db.collectionItems)..where((t) => t.exerciseId.equals(exerciseId)))
          .watch()
          .map((rows) => {for (final r in rows) r.collectionId});

  @override
  Future<String> createCollection(String name) => _db.transaction(() async {
        final last = await (_db.select(_db.collections)
              ..orderBy([(t) => OrderingTerm(expression: t.sortKey, mode: OrderingMode.desc)])
              ..limit(1))
            .getSingleOrNull();
        final id = newId();
        await _db.into(_db.collections).insert(CollectionsCompanion.insert(
              id: id,
              name: name.trim(),
              sortKey: SortKey.after(last?.sortKey),
              createdAt: _now,
              updatedAt: _now,
            ));
        return id;
      });

  @override
  Future<void> renameCollection(String id, String name) => (_db.update(_db.collections)..where((t) => t.id.equals(id)))
      .write(CollectionsCompanion(name: Value(name.trim()), updatedAt: Value(_now)));

  @override
  Future<void> deleteCollection(String id) => (_db.delete(_db.collections)..where((t) => t.id.equals(id))).go();

  @override
  Future<void> moveCollection(String id, int newIndex) => _db.transaction(() async {
        final rows = await (_db.select(_db.collections)..orderBy([(t) => OrderingTerm(expression: t.sortKey)])).get();
        await (_db.update(_db.collections)..where((t) => t.id.equals(id))).write(CollectionsCompanion(
          sortKey: Value(_keyAt([for (final r in rows) if (r.id != id) r.sortKey], newIndex)),
          updatedAt: Value(_now),
        ));
      });

  Future<List<CollectionItemRow>> _items(String collectionId) => (_db.select(_db.collectionItems)
        ..where((t) => t.collectionId.equals(collectionId))
        ..orderBy([(t) => OrderingTerm(expression: t.sortKey)]))
      .get();

  @override
  Future<void> addToCollection(String collectionId, String exerciseId) => _db.transaction(() async {
        final items = await _items(collectionId);
        if (items.any((i) => i.exerciseId == exerciseId)) return;
        await _db.into(_db.collectionItems).insert(CollectionItemsCompanion.insert(
              collectionId: collectionId,
              exerciseId: exerciseId,
              sortKey: SortKey.after(items.lastOrNull?.sortKey),
              createdAt: _now,
            ));
      });

  @override
  Future<void> removeFromCollection(String collectionId, String exerciseId) => (_db.delete(_db.collectionItems)
        ..where((t) => t.collectionId.equals(collectionId) & t.exerciseId.equals(exerciseId)))
      .go();

  @override
  Future<void> moveInCollection(String collectionId, String exerciseId, int newIndex) => _db.transaction(() async {
        final items = await _items(collectionId);
        await (_db.update(_db.collectionItems)
              ..where((t) => t.collectionId.equals(collectionId) & t.exerciseId.equals(exerciseId)))
            .write(CollectionItemsCompanion(
          sortKey: Value(_keyAt([for (final i in items) if (i.exerciseId != exerciseId) i.sortKey], newIndex)),
        ));
      });

  // ---------------------------------------------------------------------------------------------
  // Tags

  @override
  Stream<List<ExerciseTag>> watchTags() => _db
      .customSelect(
        '''
        SELECT t.id AS id, t.name AS name,
          (SELECT COUNT(*) FROM exercise_tags x JOIN exercises e ON e.id = x.exercise_id
           WHERE x.tag_id = t.id AND e.archived_at IS NULL) AS n
        FROM tags t ORDER BY t.name COLLATE NOCASE
        ''',
        readsFrom: {_db.tags, _db.exerciseTags, _db.exercises},
      )
      .watch()
      .map((rows) => [
            for (final r in rows)
              ExerciseTag(id: r.read<String>('id'), name: r.read<String>('name'), count: r.read<int>('n')),
          ]);

  @override
  Stream<List<ExerciseTag>> watchTagsOf(String exerciseId) => _db
      .customSelect(
        'SELECT t.id AS id, t.name AS name FROM tags t JOIN exercise_tags x ON x.tag_id = t.id '
        'WHERE x.exercise_id = ? ORDER BY t.name COLLATE NOCASE',
        variables: [Variable.withString(exerciseId)],
        readsFrom: {_db.tags, _db.exerciseTags},
      )
      .watch()
      .map((rows) => [for (final r in rows) ExerciseTag(id: r.read<String>('id'), name: r.read<String>('name'))]);

  Future<TagRow?> _tagNamed(String name) => _db
      .customSelect('SELECT * FROM tags WHERE name = ? COLLATE NOCASE', variables: [Variable.withString(name.trim())])
      .map((r) => _db.tags.map(r.data))
      .getSingleOrNull();

  @override
  Future<String> createTag(String name) => _db.transaction(() async {
        final existing = await _tagNamed(name);
        if (existing != null) return existing.id;
        final id = newId();
        await _db.into(_db.tags).insert(TagsCompanion.insert(id: id, name: name.trim(), createdAt: _now, updatedAt: _now));
        return id;
      });

  @override
  Future<void> renameTag(String id, String name) => _db.transaction(() async {
        final existing = await _tagNamed(name);
        if (existing != null && existing.id != id) throw DuplicateTagName(existing.id);
        await (_db.update(_db.tags)..where((t) => t.id.equals(id)))
            .write(TagsCompanion(name: Value(name.trim()), updatedAt: Value(_now)));
      });

  @override
  Future<void> deleteTag(String id) => (_db.delete(_db.tags)..where((t) => t.id.equals(id))).go();

  @override
  Future<void> setTagged(String exerciseId, String tagId, {required bool tagged}) async {
    if (tagged) {
      await _db.into(_db.exerciseTags).insert(
            ExerciseTagsCompanion.insert(exerciseId: exerciseId, tagId: tagId),
            mode: InsertMode.insertOrIgnore,
          );
    } else {
      await (_db.delete(_db.exerciseTags)..where((t) => t.exerciseId.equals(exerciseId) & t.tagId.equals(tagId))).go();
    }
  }
}
