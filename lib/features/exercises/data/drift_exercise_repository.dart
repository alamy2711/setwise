import 'dart:async';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/seed/dataset_seeder.dart';
import '../../../core/time/clock.dart';
import '../../../core/utils/ids.dart';
import '../../../core/utils/text_normalize.dart';
import '../domain/exercise.dart';
import '../domain/exercise_repository.dart';
import '../domain/search_ranking.dart';
import 'exercise_mappers.dart';

class DriftExerciseRepository implements ExerciseRepository {
  DriftExerciseRepository(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  @override
  Stream<ExerciseTaxonomy> watchTaxonomy() {
    final muscles = (_db.select(_db.muscleGroups)..orderBy([(t) => OrderingTerm(expression: t.sortKey)])).watch();
    return muscles.asyncMap((m) async {
      final categories =
          await (_db.select(_db.categories)..orderBy([(t) => OrderingTerm(expression: t.sortKey)])).get();
      final kinds = await (_db.select(_db.equipmentKinds)..orderBy([(t) => OrderingTerm(expression: t.name)])).get();
      return ExerciseTaxonomy(
        muscles: [for (final r in m) MuscleGroup(id: r.id, name: r.name, region: r.region)],
        categories: [for (final r in categories) ExerciseCategory(id: r.id, name: r.name, isCustom: r.isCustom)],
        equipmentKinds: [
          for (final r in kinds) EquipmentKind(id: r.id, name: r.name, defaultLoadMode: r.defaultLoadMode),
        ],
      );
    });
  }

  @override
  Stream<List<Exercise>> watchExercises(ExerciseQuery query) {
    final where = <String>[];
    final args = <Variable>[];
    if (!query.includeArchived) where.add('e.archived_at IS NULL');
    for (final token in normalizeForSearch(query.text).split(' ').where((t) => t.isNotEmpty)) {
      where.add("e.search_text LIKE ? ESCAPE '\\'");
      args.add(Variable.withString('%${_escapeLike(token)}%'));
    }
    if (query.categoryIds.isNotEmpty) {
      where.add('e.category_id IN (${_marks(query.categoryIds.length)})');
      args.addAll(query.categoryIds.map(Variable.withString));
    }
    if (query.equipmentKindIds.isNotEmpty) {
      where.add('e.equipment_kind_id IN (${_marks(query.equipmentKindIds.length)})');
      args.addAll(query.equipmentKindIds.map(Variable.withString));
    }
    if (query.muscleIds.isNotEmpty) {
      where.add('EXISTS (SELECT 1 FROM exercise_muscles m WHERE m.exercise_id = e.id '
          'AND m.muscle_id IN (${_marks(query.muscleIds.length)}))');
      args.addAll(query.muscleIds.map(Variable.withString));
    }
    if (query.tagIds.isNotEmpty) {
      where.add('EXISTS (SELECT 1 FROM exercise_tags x WHERE x.exercise_id = e.id '
          'AND x.tag_id IN (${_marks(query.tagIds.length)}))');
      args.addAll(query.tagIds.map(Variable.withString));
    }
    final sql = '''
      SELECT e.*,
        (SELECT group_concat(m.muscle_id) FROM exercise_muscles m
          WHERE m.exercise_id = e.id AND m.role = 'primary') AS primary_muscles
      FROM exercises e
      ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'}
      ORDER BY COALESCE(e.custom_name, e.name) COLLATE NOCASE
    ''';
    return _db
        .customSelect(sql, variables: args, readsFrom: {_db.exercises, _db.exerciseMuscles, _db.exerciseTags})
        .watch()
        .map((rows) {
      final list = [
        for (final row in rows)
          exerciseFromRow(
            _db.exercises.map(row.data),
            primaryMuscleIds: (row.read<String?>('primary_muscles') ?? '').split(',').where((s) => s.isNotEmpty).toList(),
          ),
      ];
      return query.text.trim().isEmpty ? list : rankByRelevance(list, query.text);
    });
  }

  @override
  Future<Exercise?> getExercise(String id) async {
    final row = await (_db.select(_db.exercises)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) return null;
    final muscles = await (_db.select(_db.exerciseMuscles)
          ..where((t) => t.exerciseId.equals(id) & t.role.equals('primary')))
        .get();
    return exerciseFromRow(row, primaryMuscleIds: [for (final m in muscles) m.muscleId]);
  }

  @override
  Stream<ExerciseDetail?> watchDetail(String id) {
    final q = _db.select(_db.exercises)..where((t) => t.id.equals(id));
    return q.watchSingleOrNull().asyncMap((row) async {
      if (row == null) return null;
      final muscles = await (_db.select(_db.exerciseMuscles)..where((t) => t.exerciseId.equals(id))).get();
      final aliases = await (_db.select(_db.exerciseAliases)
            ..where((t) => t.exerciseId.equals(id))
            ..orderBy([(t) => OrderingTerm(expression: t.alias)]))
          .get();
      final parent = row.variationOfId == null ? null : await getExercise(row.variationOfId!);
      final variations = await (_db.select(_db.exercises)
            ..where((t) => t.variationOfId.equals(id) & t.archivedAt.isNull())
            ..orderBy([(t) => OrderingTerm(expression: t.name)]))
          .get();
      return ExerciseDetail(
        exercise: exerciseFromRow(row, primaryMuscleIds: [
          for (final m in muscles)
            if (m.role == 'primary') m.muscleId,
        ]),
        muscles: {
          for (final m in muscles) m.muscleId: m.role == 'primary' ? MuscleRole.primary : MuscleRole.secondary,
        },
        aliases: [for (final a in aliases) a.alias],
        userAliases: [
          for (final a in aliases)
            if (a.isCustom) a.alias,
        ],
        instructions: instructionsFromJson(row.instructions),
        licenseCode: row.licenseCode,
        licenseAuthor: row.licenseAuthor,
        variationOf: parent,
        variations: [for (final v in variations) exerciseFromRow(v)],
      );
    });
  }

  @override
  Future<String> createCustom(ExerciseDraft draft) async {
    final id = newId();
    final now = _clock.now().ms;
    final name = draft.name.trim();
    await _db.transaction(() async {
      await _db.into(_db.exercises).insert(ExercisesCompanion.insert(
            id: id,
            source: 'custom',
            name: name,
            searchText: Value(buildSearchText(name, null, draft.aliases)),
            categoryId: draft.categoryId,
            equipmentKindId: Value(draft.equipmentKindId),
            trackingType: draft.trackingType.dbValue,
            variationOfId: Value(draft.variationOfId),
            defaultRestSeconds: Value(draft.defaultRestSeconds),
            createdAt: now,
            updatedAt: now,
          ));
      await _writeMuscles(id, draft);
      await _writeUserAliases(id, draft.aliases);
    });
    return id;
  }

  @override
  Future<void> update(String id, ExerciseDraft draft) async {
    final row = await (_db.select(_db.exercises)..where((t) => t.id.equals(id))).getSingle();
    final now = _clock.now().ms;
    final name = draft.name.trim();
    await _db.transaction(() async {
      if (row.source == 'custom') {
        await (_db.update(_db.exercises)..where((t) => t.id.equals(id))).write(ExercisesCompanion(
          name: Value(name),
          categoryId: Value(draft.categoryId),
          equipmentKindId: Value(draft.equipmentKindId),
          trackingType: Value(draft.trackingType.dbValue),
          variationOfId: Value(draft.variationOfId),
          defaultRestSeconds: Value(draft.defaultRestSeconds),
          updatedAt: Value(now),
        ));
        await _writeMuscles(id, draft);
      } else {
        // Bundled: the dataset owns everything except a rename and the rest default.
        await (_db.update(_db.exercises)..where((t) => t.id.equals(id))).write(ExercisesCompanion(
          customName: Value(name == row.name ? null : name),
          defaultRestSeconds: Value(draft.defaultRestSeconds),
          updatedAt: Value(now),
        ));
      }
      await _writeUserAliases(id, draft.aliases);
      await _refreshSearchText(id);
    });
  }

  @override
  Future<void> setArchived(String id, {required bool archived}) async {
    final now = _clock.now().ms;
    await (_db.update(_db.exercises)..where((t) => t.id.equals(id))).write(
      ExercisesCompanion(archivedAt: Value(archived ? now : null), updatedAt: Value(now)),
    );
  }

  @override
  Future<bool> deleteIfUnused(String id) async {
    return _db.transaction(() async {
      final row = await (_db.select(_db.exercises)..where((t) => t.id.equals(id))).getSingleOrNull();
      if (row == null || row.source != 'custom') return false;
      final used = await (_db.selectOnly(_db.sessionExercises)
            ..addColumns([_db.sessionExercises.id])
            ..where(_db.sessionExercises.exerciseId.equals(id))
            ..limit(1))
          .getSingleOrNull();
      if (used != null) return false;
      final inTemplate = await (_db.selectOnly(_db.templateExercises)
            ..addColumns([_db.templateExercises.id])
            ..where(_db.templateExercises.exerciseId.equals(id))
            ..limit(1))
          .getSingleOrNull();
      if (inTemplate != null) return false;
      // Its notes have no foreign key (D18), so they go here, in the same transaction.
      await (_db.delete(_db.notes)..where((t) => t.kind.equals('exercise') & t.refId.equals(id))).go();
      // Variations pointing here fall back to standalone exercises (ON DELETE SET NULL).
      await (_db.delete(_db.exercises)..where((t) => t.id.equals(id))).go();
      return true;
    });
  }

  Future<void> _writeMuscles(String id, ExerciseDraft draft) async {
    await (_db.delete(_db.exerciseMuscles)..where((t) => t.exerciseId.equals(id))).go();
    await _db.batch((b) => b.insertAll(_db.exerciseMuscles, [
          for (final m in draft.primaryMuscleIds)
            ExerciseMusclesCompanion.insert(exerciseId: id, muscleId: m, role: 'primary'),
          for (final m in draft.secondaryMuscleIds)
            if (!draft.primaryMuscleIds.contains(m))
              ExerciseMusclesCompanion.insert(exerciseId: id, muscleId: m, role: 'secondary'),
        ]));
  }

  /// Replaces the user's aliases. Dataset aliases are left alone.
  Future<void> _writeUserAliases(String id, List<String> aliases) async {
    await (_db.delete(_db.exerciseAliases)..where((t) => t.exerciseId.equals(id) & t.isCustom.equals(true))).go();
    final cleaned = {for (final a in aliases) a.trim()}..removeWhere((a) => a.isEmpty);
    await _db.batch((b) => b.insertAll(_db.exerciseAliases, [
          for (final a in cleaned)
            ExerciseAliasesCompanion.insert(id: newId(), exerciseId: id, alias: a, isCustom: const Value(true)),
        ]));
  }

  Future<void> _refreshSearchText(String id) async {
    final row = await (_db.select(_db.exercises)..where((t) => t.id.equals(id))).getSingle();
    final aliases = await (_db.select(_db.exerciseAliases)..where((t) => t.exerciseId.equals(id))).get();
    await (_db.update(_db.exercises)..where((t) => t.id.equals(id))).write(ExercisesCompanion(
      searchText: Value(buildSearchText(row.name, row.customName, aliases.map((a) => a.alias))),
    ));
  }
}

String _marks(int n) => List.filled(n, '?').join(', ');

String _escapeLike(String s) => s.replaceAllMapped(RegExp(r'[\\%_]'), (m) => '\\${m[0]}');
