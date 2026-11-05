import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/time/clock.dart';
import '../../../core/units/load.dart';
import '../../../core/utils/ids.dart';
import '../../../core/utils/sort_key.dart';
import '../../exercises/domain/tracking_type.dart';
import '../../workout/domain/workout.dart';
import '../domain/template.dart';

TemplateSet _setFromRow(TemplateSetRow r) => TemplateSet(
      id: r.id,
      templateExerciseId: r.templateExerciseId,
      sortKey: r.sortKey,
      setType: SetType.fromDb(r.setType),
      targetLoad: r.targetLoadValue == null || r.targetLoadUnit == null
          ? null
          : Load(r.targetLoadValue!, LoadUnit.fromDb(r.targetLoadUnit!)),
      targetReps: r.targetReps,
      targetDuration: r.targetDurationMs == null ? null : Duration(milliseconds: r.targetDurationMs!),
      targetDistanceM: r.targetDistanceM,
    );

String? _clean(String? s) => s == null || s.trim().isEmpty ? null : s.trim();

class DriftTemplateRepository implements TemplateRepository {
  DriftTemplateRepository(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  int get _now => _clock.now().ms;

  // ---------------------------------------------------------------------------------------------
  // Folders

  @override
  Stream<List<TemplateFolder>> watchFolders() =>
      (_db.select(_db.templateFolders)..orderBy([(t) => OrderingTerm(expression: t.sortKey)])).watch().map(
            (rows) => [for (final r in rows) TemplateFolder(id: r.id, name: r.name, sortKey: r.sortKey)],
          );

  @override
  Future<String> createFolder(String name) => _db.transaction(() async {
        final last = await (_db.select(_db.templateFolders)
              ..orderBy([(t) => OrderingTerm(expression: t.sortKey, mode: OrderingMode.desc)])
              ..limit(1))
            .getSingleOrNull();
        final id = newId();
        await _db.into(_db.templateFolders).insert(TemplateFoldersCompanion.insert(
              id: id,
              name: name.trim(),
              sortKey: SortKey.after(last?.sortKey),
              createdAt: _now,
              updatedAt: _now,
            ));
        return id;
      });

  @override
  Future<void> renameFolder(String id, String name) => (_db.update(_db.templateFolders)..where((t) => t.id.equals(id)))
      .write(TemplateFoldersCompanion(name: Value(name.trim()), updatedAt: Value(_now)));

  @override
  Future<void> deleteFolder(String id) => _db.transaction(() async {
        // Its templates go to the end of "no folder", keeping their relative order.
        final templates = await (_db.select(_db.workoutTemplates)
              ..where((t) => t.folderId.equals(id))
              ..orderBy([(t) => OrderingTerm(expression: t.sortKey)]))
            .get();
        var last = await _lastKeyIn(null);
        for (final t in templates) {
          last = SortKey.after(last);
          await (_db.update(_db.workoutTemplates)..where((x) => x.id.equals(t.id))).write(
            WorkoutTemplatesCompanion(folderId: const Value(null), sortKey: Value(last), updatedAt: Value(_now)),
          );
        }
        await (_db.delete(_db.templateFolders)..where((t) => t.id.equals(id))).go();
      });

  @override
  Future<void> moveFolder(String id, int newIndex) => _db.transaction(() async {
        final rows = await (_db.select(_db.templateFolders)..orderBy([(t) => OrderingTerm(expression: t.sortKey)])).get();
        final key = _keyAt([for (final r in rows) if (r.id != id) r.sortKey], newIndex);
        await (_db.update(_db.templateFolders)..where((t) => t.id.equals(id)))
            .write(TemplateFoldersCompanion(sortKey: Value(key), updatedAt: Value(_now)));
      });

  /// A key that places a row at [index] among [others] (already sorted).
  static String _keyAt(List<String> others, int index) {
    final i = index.clamp(0, others.length);
    return SortKey.between(i == 0 ? null : others[i - 1], i == others.length ? null : others[i]);
  }

  // ---------------------------------------------------------------------------------------------
  // Templates

  Future<String?> _lastKeyIn(String? folderId) async {
    final row = await (_db.select(_db.workoutTemplates)
          ..where((t) => folderId == null ? t.folderId.isNull() : t.folderId.equals(folderId))
          ..orderBy([(t) => OrderingTerm(expression: t.sortKey, mode: OrderingMode.desc)])
          ..limit(1))
        .getSingleOrNull();
    return row?.sortKey;
  }

  static const _summarySql = '''
    SELECT t.*,
      (SELECT group_concat(COALESCE(e.custom_name, e.name), char(31) ORDER BY te.sort_key)
         FROM template_exercises te JOIN exercises e ON e.id = te.exercise_id
         WHERE te.template_id = t.id) AS names,
      (SELECT COUNT(*) FROM template_sets ts JOIN template_exercises te ON te.id = ts.template_exercise_id
         WHERE te.template_id = t.id) AS set_count,
      (SELECT COUNT(*) FROM workout_sessions s WHERE s.template_id = t.id AND s.deleted_at IS NULL) AS times_used,
      (SELECT MAX(s.started_at) FROM workout_sessions s WHERE s.template_id = t.id AND s.deleted_at IS NULL) AS last_used
    FROM workout_templates t
    LEFT JOIN template_folders f ON f.id = t.folder_id
  ''';

  @override
  Stream<List<TemplateSummary>> watchTemplates({bool includeArchived = false}) => _db
      .customSelect(
        '$_summarySql ${includeArchived ? '' : 'WHERE t.archived_at IS NULL'} '
        'ORDER BY f.id IS NOT NULL, f.sort_key, t.sort_key',
        readsFrom: {
          _db.workoutTemplates,
          _db.templateFolders,
          _db.templateExercises,
          _db.templateSets,
          _db.exercises,
          _db.workoutSessions,
        },
      )
      .watch()
      .map((rows) => [
            for (final r in rows)
              () {
                final t = _db.workoutTemplates.map(r.data);
                final names = r.read<String?>('names');
                final lastUsed = r.read<int?>('last_used');
                return TemplateSummary(
                  id: t.id,
                  folderId: t.folderId,
                  name: t.name,
                  notes: t.notes,
                  sortKey: t.sortKey,
                  archived: t.archivedAt != null,
                  exerciseNames: names == null || names.isEmpty ? const [] : names.split(String.fromCharCode(31)),
                  setCount: r.read<int>('set_count'),
                  timesUsed: r.read<int>('times_used'),
                  lastUsedAt: lastUsed == null ? null : fromMs(lastUsed),
                );
              }(),
          ]);

  @override
  Future<WorkoutTemplate?> getTemplate(String id) async {
    final t = await (_db.select(_db.workoutTemplates)..where((x) => x.id.equals(id))).getSingleOrNull();
    if (t == null) return null;
    final rows = await _db.customSelect(
      '''
      SELECT te.*, COALESCE(e.custom_name, e.name) AS exercise_name, e.tracking_type AS tracking_type,
             e.archived_at AS exercise_archived, q.name AS equipment_name
      FROM template_exercises te
      JOIN exercises e ON e.id = te.exercise_id
      LEFT JOIN equipment q ON q.id = te.equipment_id
      WHERE te.template_id = ?
      ORDER BY te.sort_key
      ''',
      variables: [Variable.withString(id)],
    ).get();
    final ids = [for (final r in rows) r.read<String>('id')];
    final sets = ids.isEmpty
        ? <TemplateSetRow>[]
        : await (_db.select(_db.templateSets)
              ..where((s) => s.templateExerciseId.isIn(ids))
              ..orderBy([(s) => OrderingTerm(expression: s.sortKey)]))
            .get();
    final byExercise = <String, List<TemplateSet>>{};
    for (final s in sets) {
      byExercise.putIfAbsent(s.templateExerciseId, () => []).add(_setFromRow(s));
    }
    return WorkoutTemplate(
      id: t.id,
      folderId: t.folderId,
      name: t.name,
      notes: t.notes,
      sortKey: t.sortKey,
      archivedAt: t.archivedAt == null ? null : fromMs(t.archivedAt!),
      exercises: [
        for (final r in rows)
          () {
            final te = _db.templateExercises.map(r.data);
            return TemplateExercise(
              id: te.id,
              templateId: te.templateId,
              exerciseId: te.exerciseId,
              exerciseName: r.read<String>('exercise_name'),
              trackingType: TrackingType.fromDb(r.read<String>('tracking_type')),
              exerciseArchived: r.read<int?>('exercise_archived') != null,
              equipmentId: te.equipmentId,
              equipmentName: r.read<String?>('equipment_name'),
              sortKey: te.sortKey,
              supersetKey: te.supersetKey,
              restSeconds: te.restSeconds,
              notes: te.notes,
              sets: byExercise[te.id] ?? const [],
            );
          }(),
      ],
    );
  }

  /// Drift shares one stream per SQL text and variables, whatever `readsFrom` says. A bare
  /// `SELECT 1` would join the workout repository's stream and fire only on workout writes, so
  /// the query carries its own text and the template's id.
  @override
  Stream<WorkoutTemplate?> watchTemplate(String id) => _db
      .customSelect(
        'SELECT ? AS watched_template_id',
        variables: [Variable.withString(id)],
        readsFrom: {_db.workoutTemplates, _db.templateExercises, _db.templateSets, _db.exercises, _db.equipment},
      )
      .watch()
      .asyncMap((_) => getTemplate(id));

  @override
  Future<String> createTemplate({required String name, String? folderId}) => _db.transaction(() async {
        final id = newId();
        await _db.into(_db.workoutTemplates).insert(WorkoutTemplatesCompanion.insert(
              id: id,
              folderId: Value(folderId),
              name: name.trim(),
              sortKey: SortKey.after(await _lastKeyIn(folderId)),
              createdAt: _now,
              updatedAt: _now,
            ));
        return id;
      });

  @override
  Future<void> updateTemplateInfo(String id, {String? name, String? notes}) =>
      (_db.update(_db.workoutTemplates)..where((t) => t.id.equals(id))).write(WorkoutTemplatesCompanion(
        name: name == null || name.trim().isEmpty ? const Value.absent() : Value(name.trim()),
        notes: notes == null ? const Value.absent() : Value(_clean(notes)),
        updatedAt: Value(_now),
      ));

  @override
  Future<void> setFolder(String id, String? folderId) => _db.transaction(() async {
        final row = await (_db.select(_db.workoutTemplates)..where((t) => t.id.equals(id))).getSingle();
        if (row.folderId == folderId) return;
        await (_db.update(_db.workoutTemplates)..where((t) => t.id.equals(id))).write(WorkoutTemplatesCompanion(
          folderId: Value(folderId),
          sortKey: Value(SortKey.after(await _lastKeyIn(folderId))),
          updatedAt: Value(_now),
        ));
      });

  @override
  Future<void> moveTemplate(String id, int newIndex) => _db.transaction(() async {
        final row = await (_db.select(_db.workoutTemplates)..where((t) => t.id.equals(id))).getSingle();
        final siblings = await (_db.select(_db.workoutTemplates)
              ..where((t) => (row.folderId == null ? t.folderId.isNull() : t.folderId.equals(row.folderId!)) &
                  t.id.equals(id).not())
              ..orderBy([(t) => OrderingTerm(expression: t.sortKey)]))
            .get();
        await (_db.update(_db.workoutTemplates)..where((t) => t.id.equals(id))).write(WorkoutTemplatesCompanion(
          sortKey: Value(_keyAt([for (final s in siblings) s.sortKey], newIndex)),
          updatedAt: Value(_now),
        ));
      });

  @override
  Future<String> duplicate(String id, {required String name}) => _db.transaction(() async {
        final src = await getTemplate(id);
        if (src == null) throw StateError('No template $id');
        final newTemplateId = newId();
        final now = _now;
        // Right after the original, in the same folder.
        final next = await (_db.select(_db.workoutTemplates)
              ..where((t) =>
                  (src.folderId == null ? t.folderId.isNull() : t.folderId.equals(src.folderId!)) &
                  t.sortKey.isBiggerThanValue(src.sortKey))
              ..orderBy([(t) => OrderingTerm(expression: t.sortKey)])
              ..limit(1))
            .getSingleOrNull();
        await _db.into(_db.workoutTemplates).insert(WorkoutTemplatesCompanion.insert(
              id: newTemplateId,
              folderId: Value(src.folderId),
              name: name.trim(),
              notes: Value(src.notes),
              sortKey: SortKey.between(src.sortKey, next?.sortKey),
              createdAt: now,
              updatedAt: now,
            ));
        final supersets = <String, String>{};
        for (final e in src.exercises) {
          final teId = newId();
          await _db.into(_db.templateExercises).insert(TemplateExercisesCompanion.insert(
                id: teId,
                templateId: newTemplateId,
                exerciseId: e.exerciseId,
                equipmentId: Value(e.equipmentId),
                sortKey: e.sortKey,
                supersetKey: Value(e.supersetKey == null ? null : supersets.putIfAbsent(e.supersetKey!, newId)),
                restSeconds: Value(e.restSeconds),
                notes: Value(e.notes),
                createdAt: now,
                updatedAt: now,
              ));
          await _db.batch((b) => b.insertAll(_db.templateSets, [
                for (final s in e.sets)
                  _setCompanion(
                    teId,
                    s.sortKey,
                    s.setType,
                    load: s.targetLoad,
                    reps: s.targetReps,
                    duration: s.targetDuration,
                    distanceM: s.targetDistanceM,
                    now: now,
                  ),
              ]));
        }
        return newTemplateId;
      });

  TemplateSetsCompanion _setCompanion(
    String templateExerciseId,
    String sortKey,
    SetType type, {
    Load? load,
    int? reps,
    Duration? duration,
    double? distanceM,
    required int now,
  }) =>
      TemplateSetsCompanion.insert(
        id: newId(),
        templateExerciseId: templateExerciseId,
        sortKey: sortKey,
        setType: type.dbValue,
        targetLoadValue: Value(load?.value),
        targetLoadUnit: Value(load?.unit.dbValue),
        targetReps: Value(reps),
        targetDurationMs: Value(duration?.inMilliseconds),
        targetDistanceM: Value(distanceM),
        createdAt: now,
        updatedAt: now,
      );

  @override
  Future<void> setArchived(String id, {required bool archived}) =>
      (_db.update(_db.workoutTemplates)..where((t) => t.id.equals(id))).write(WorkoutTemplatesCompanion(
        archivedAt: Value(archived ? _now : null),
        updatedAt: Value(_now),
      ));

  @override
  Future<void> deleteTemplate(String id) => _db.transaction(() async {
        // Provenance only (D15): the workouts stay exactly as logged. Their updated_at is left
        // alone, because nothing a workout shows has changed.
        await _db.customUpdate(
          'UPDATE workout_sessions SET template_id = NULL WHERE template_id = ?',
          variables: [Variable.withString(id)],
          updates: {_db.workoutSessions},
        );
        await (_db.delete(_db.workoutTemplates)..where((t) => t.id.equals(id))).go();
      });

  // ---------------------------------------------------------------------------------------------
  // Exercises in a template

  Future<TemplateExerciseRow> _teRow(String id) =>
      (_db.select(_db.templateExercises)..where((t) => t.id.equals(id))).getSingle();

  Future<List<TemplateExerciseRow>> _teRows(String templateId) => (_db.select(_db.templateExercises)
        ..where((t) => t.templateId.equals(templateId))
        ..orderBy([(t) => OrderingTerm(expression: t.sortKey)]))
      .get();

  /// Child changes bump the template, so "recently edited" and watchers see them.
  Future<void> _touch(String templateId) => (_db.update(_db.workoutTemplates)..where((t) => t.id.equals(templateId)))
      .write(WorkoutTemplatesCompanion(updatedAt: Value(_now)));

  Future<void> _touchByExercise(String templateExerciseId) => _db.customUpdate(
        'UPDATE workout_templates SET updated_at = ? '
        'WHERE id = (SELECT template_id FROM template_exercises WHERE id = ?)',
        variables: [Variable.withInt(_now), Variable.withString(templateExerciseId)],
        updates: {_db.workoutTemplates},
      );

  Future<void> _touchBySet(String setId) => _db.customUpdate(
        'UPDATE workout_templates SET updated_at = ? WHERE id = (SELECT te.template_id FROM template_exercises te '
        'JOIN template_sets s ON s.template_exercise_id = te.id WHERE s.id = ?)',
        variables: [Variable.withInt(_now), Variable.withString(setId)],
        updates: {_db.workoutTemplates},
      );

  @override
  Future<String> addExercise(String templateId, String exerciseId, {String? equipmentId, int sets = 3}) =>
      _db.transaction(() async {
        final existing = await _teRows(templateId);
        final id = newId();
        final now = _now;
        await _db.into(_db.templateExercises).insert(TemplateExercisesCompanion.insert(
              id: id,
              templateId: templateId,
              exerciseId: exerciseId,
              equipmentId: Value(equipmentId),
              sortKey: SortKey.after(existing.lastOrNull?.sortKey),
              createdAt: now,
              updatedAt: now,
            ));
        final keys = SortKey.spread(sets.clamp(1, 20));
        await _db.batch((b) => b.insertAll(_db.templateSets, [
              for (final k in keys) _setCompanion(id, k, SetType.working, now: now),
            ]));
        await _touch(templateId);
        return id;
      });

  @override
  Future<void> removeExercise(String templateExerciseId) => _db.transaction(() async {
        final row = await _teRow(templateExerciseId);
        await (_db.delete(_db.templateExercises)..where((t) => t.id.equals(templateExerciseId))).go();
        await _cleanSupersetOf(row.templateId, row.supersetKey);
        await _touch(row.templateId);
      });

  @override
  Future<void> moveExercise(String templateExerciseId, int newIndex) => _db.transaction(() async {
        final row = await _teRow(templateExerciseId);
        final others = [for (final r in await _teRows(row.templateId)) if (r.id != templateExerciseId) r.sortKey];
        await (_db.update(_db.templateExercises)..where((t) => t.id.equals(templateExerciseId))).write(
          TemplateExercisesCompanion(sortKey: Value(_keyAt(others, newIndex)), updatedAt: Value(_now)),
        );
        await _touch(row.templateId);
      });

  Future<void> _writeExercise(String id, TemplateExercisesCompanion c) => _db.transaction(() async {
        await (_db.update(_db.templateExercises)..where((t) => t.id.equals(id))).write(c.copyWith(updatedAt: Value(_now)));
        await _touchByExercise(id);
      });

  @override
  Future<void> changeEquipment(String templateExerciseId, String? equipmentId) =>
      _writeExercise(templateExerciseId, TemplateExercisesCompanion(equipmentId: Value(equipmentId)));

  @override
  Future<void> setExerciseRest(String templateExerciseId, int? seconds) =>
      _writeExercise(templateExerciseId, TemplateExercisesCompanion(restSeconds: Value(seconds)));

  @override
  Future<void> setExerciseNotes(String templateExerciseId, String? notes) =>
      _writeExercise(templateExerciseId, TemplateExercisesCompanion(notes: Value(_clean(notes))));

  /// A superset of one is no superset.
  Future<void> _cleanSupersetOf(String templateId, String? key) async {
    if (key == null) return;
    final members = await (_db.select(_db.templateExercises)
          ..where((t) => t.templateId.equals(templateId) & t.supersetKey.equals(key)))
        .get();
    if (members.length < 2) {
      await (_db.update(_db.templateExercises)..where((t) => t.supersetKey.equals(key)))
          .write(const TemplateExercisesCompanion(supersetKey: Value(null)));
    }
  }

  @override
  Future<void> supersetWithNext(String templateExerciseId) => _db.transaction(() async {
        final row = await _teRow(templateExerciseId);
        final all = await _teRows(row.templateId);
        final i = all.indexWhere((r) => r.id == templateExerciseId);
        if (i < 0 || i == all.length - 1) return;
        final next = all[i + 1];
        final key = row.supersetKey ?? next.supersetKey ?? newId();
        final ids = <String>{row.id, next.id};
        for (final r in all) {
          if ((row.supersetKey != null && r.supersetKey == row.supersetKey) ||
              (next.supersetKey != null && r.supersetKey == next.supersetKey)) {
            ids.add(r.id);
          }
        }
        await (_db.update(_db.templateExercises)..where((t) => t.id.isIn(ids)))
            .write(TemplateExercisesCompanion(supersetKey: Value(key), updatedAt: Value(_now)));
        await _touch(row.templateId);
      });

  @override
  Future<void> leaveSuperset(String templateExerciseId) => _db.transaction(() async {
        final row = await _teRow(templateExerciseId);
        await (_db.update(_db.templateExercises)..where((t) => t.id.equals(templateExerciseId)))
            .write(TemplateExercisesCompanion(supersetKey: const Value(null), updatedAt: Value(_now)));
        await _cleanSupersetOf(row.templateId, row.supersetKey);
        await _touch(row.templateId);
      });

  // ---------------------------------------------------------------------------------------------
  // Sets

  @override
  Future<String> addSet(String templateExerciseId, {SetType type = SetType.working}) => _db.transaction(() async {
        final last = await (_db.select(_db.templateSets)
              ..where((t) => t.templateExerciseId.equals(templateExerciseId))
              ..orderBy([(t) => OrderingTerm(expression: t.sortKey, mode: OrderingMode.desc)])
              ..limit(1))
            .getSingleOrNull();
        // A new set repeats the targets of the one above, as a set added while logging would.
        final companion = _setCompanion(
          templateExerciseId,
          SortKey.after(last?.sortKey),
          type,
          load: last?.targetLoadValue == null || last?.targetLoadUnit == null
              ? null
              : Load(last!.targetLoadValue!, LoadUnit.fromDb(last.targetLoadUnit!)),
          reps: last?.targetReps,
          duration: last?.targetDurationMs == null ? null : Duration(milliseconds: last!.targetDurationMs!),
          distanceM: last?.targetDistanceM,
          now: _now,
        );
        await _db.into(_db.templateSets).insert(companion);
        await _touchByExercise(templateExerciseId);
        return companion.id.value;
      });

  @override
  Future<void> updateSet(String setId, TemplateSetPatch p) => _db.transaction(() async {
        Value<T?> v<T extends Object>(T? value, bool clear) =>
            clear ? Value<T?>(null) : (value == null ? const Value.absent() : Value<T?>(value));
        await (_db.update(_db.templateSets)..where((t) => t.id.equals(setId))).write(TemplateSetsCompanion(
          setType: p.setType == null ? const Value.absent() : Value(p.setType!.dbValue),
          targetLoadValue: v(p.targetLoad?.value, p.clearLoad),
          targetLoadUnit: v(p.targetLoad?.unit.dbValue, p.clearLoad),
          targetReps: v(p.targetReps, p.clearReps),
          targetDurationMs: v(p.targetDuration?.inMilliseconds, p.clearDuration),
          targetDistanceM: v(p.targetDistanceM, p.clearDistance),
          updatedAt: Value(_now),
        ));
        await _touchBySet(setId);
      });

  @override
  Future<void> removeSet(String setId) => _db.transaction(() async {
        await _touchBySet(setId);
        await (_db.delete(_db.templateSets)..where((t) => t.id.equals(setId))).go();
      });

  // ---------------------------------------------------------------------------------------------
  // Between templates and workouts

  @override
  Future<String> saveSessionAsTemplate(
    String sessionId, {
    required String name,
    String? folderId,
    bool includeValues = false,
  }) =>
      _db.transaction(() async {
        final entries = await (_db.select(_db.sessionExercises)
              ..where((t) => t.sessionId.equals(sessionId))
              ..orderBy([(t) => OrderingTerm(expression: t.sortKey)]))
            .get();
        final templateId = await createTemplate(name: name, folderId: folderId);
        final now = _now;
        final supersets = <String, String>{};
        for (final e in entries) {
          final sets = await (_db.select(_db.workoutSets)
                ..where((t) => t.sessionExerciseId.equals(e.id))
                ..orderBy([(t) => OrderingTerm(expression: t.sortKey)]))
              .get();
          final teId = newId();
          await _db.into(_db.templateExercises).insert(TemplateExercisesCompanion.insert(
                id: teId,
                templateId: templateId,
                exerciseId: e.exerciseId,
                equipmentId: Value(e.equipmentId),
                sortKey: e.sortKey,
                supersetKey: Value(e.supersetKey == null ? null : supersets.putIfAbsent(e.supersetKey!, newId)),
                restSeconds: Value(e.restSeconds),
                createdAt: now,
                updatedAt: now,
              ));
          final types = sets.isEmpty ? [null] : sets;
          final keys = SortKey.spread(types.length);
          await _db.batch((b) => b.insertAll(_db.templateSets, [
                for (var i = 0; i < types.length; i++)
                  () {
                    final s = types[i];
                    final keep = includeValues && s != null;
                    return _setCompanion(
                      teId,
                      keys[i],
                      s == null ? SetType.working : SetType.fromDb(s.setType),
                      load: keep && s.loadValue != null && s.loadUnit != null
                          ? Load(s.loadValue!, LoadUnit.fromDb(s.loadUnit!))
                          : null,
                      reps: keep ? s.reps : null,
                      duration: keep && s.durationMs != null ? Duration(milliseconds: s.durationMs!) : null,
                      distanceM: keep ? s.distanceM : null,
                      now: now,
                    );
                  }(),
              ]));
        }
        return templateId;
      });

  @override
  Future<String> startWorkout(String templateId) => _db.transaction(() async {
        final active = await (_db.select(_db.workoutSessions)
              ..where((t) => t.status.equals('active') & t.deletedAt.isNull())
              ..limit(1))
            .getSingleOrNull();
        if (active != null) throw ActiveSessionExists(active.id);
        final template = await getTemplate(templateId);
        if (template == null) throw StateError('No template $templateId');

        final sessionId = newId();
        final start = _clock.now();
        final now = start.ms;
        await _db.into(_db.workoutSessions).insert(WorkoutSessionsCompanion.insert(
              id: sessionId,
              title: Value(template.name),
              status: 'active',
              startedAt: now,
              utcOffsetMinutes: start.timeZoneOffset.inMinutes,
              templateId: Value(templateId),
              createdAt: now,
              updatedAt: now,
            ));
        final supersets = <String, String>{};
        for (final e in template.exercises) {
          final seId = newId();
          await _db.into(_db.sessionExercises).insert(SessionExercisesCompanion.insert(
                id: seId,
                sessionId: sessionId,
                exerciseId: e.exerciseId,
                equipmentId: Value(e.equipmentId),
                sortKey: e.sortKey,
                // Snapshots, as when an exercise is added by hand (D5).
                exerciseNameSnapshot: e.exerciseName,
                equipmentNameSnapshot: Value(e.equipmentName),
                trackingTypeSnapshot: e.trackingType.dbValue,
                supersetKey: Value(e.supersetKey == null ? null : supersets.putIfAbsent(e.supersetKey!, newId)),
                restSeconds: Value(e.restSeconds),
                notes: Value(e.notes),
                createdAt: now,
                updatedAt: now,
              ));
          final sets = e.sets.isEmpty ? [null] : e.sets;
          final keys = SortKey.spread(sets.length);
          await _db.batch((b) => b.insertAll(_db.workoutSets, [
                for (var i = 0; i < sets.length; i++)
                  WorkoutSetsCompanion.insert(
                    id: newId(),
                    sessionExerciseId: seId,
                    sortKey: keys[i],
                    setType: (sets[i]?.setType ?? SetType.working).dbValue,
                    loadValue: Value(sets[i]?.targetLoad?.value),
                    loadUnit: Value(sets[i]?.targetLoad?.unit.dbValue),
                    reps: Value(sets[i]?.targetReps),
                    durationMs: Value(sets[i]?.targetDuration?.inMilliseconds),
                    distanceM: Value(sets[i]?.targetDistanceM),
                    createdAt: now,
                    updatedAt: now,
                  ),
              ]));
        }
        return sessionId;
      });
}
