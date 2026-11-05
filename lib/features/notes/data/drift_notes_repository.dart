import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/change_signals.dart';
import '../../../core/time/clock.dart';
import '../../../core/utils/ids.dart';
import '../domain/note.dart';

class DriftNotesRepository implements NotesRepository {
  DriftNotesRepository(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  int get _now => _clock.now().ms;

  static const _noteSql = '''
    SELECT n.*,
      CASE n.kind
        WHEN 'exercise' THEN (SELECT COALESCE(e.custom_name, e.name) FROM exercises e WHERE e.id = n.ref_id)
        WHEN 'equipment' THEN (SELECT q.name FROM equipment q WHERE q.id = n.ref_id)
      END AS ref_name
    FROM notes n
  ''';

  Note _note(QueryRow r) {
    final n = _db.notes.map(r.data);
    return Note(
      id: n.id,
      kind: NoteKind.fromDb(n.kind),
      refId: n.refId,
      refName: r.read<String?>('ref_name'),
      body: n.body,
      pinned: n.pinned,
      createdAt: fromMs(n.createdAt),
      updatedAt: fromMs(n.updatedAt),
    );
  }

  Stream<List<Note>> _watch(String where, List<Variable> args) => _db
      .customSelect(
        '$_noteSql $where ORDER BY n.pinned DESC, n.created_at DESC',
        variables: args,
        readsFrom: {_db.notes, _db.exercises, _db.equipment},
      )
      .watch()
      .map((rows) => rows.map(_note).toList());

  @override
  Stream<List<Note>> watchNotes({NoteKind? kind, String? refId}) {
    final where = <String>[];
    final args = <Variable>[];
    if (kind != null) {
      where.add('n.kind = ?');
      args.add(Variable.withString(kind.dbValue));
    }
    if (refId != null) {
      where.add('n.ref_id = ?');
      args.add(Variable.withString(refId));
    }
    return _watch(where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}', args);
  }

  @override
  Stream<List<Note>> watchPinnedForLogging(String exerciseId, String? equipmentId) => _watch(
        "WHERE n.pinned = 1 AND ((n.kind = 'exercise' AND n.ref_id = ?) OR (n.kind = 'equipment' AND n.ref_id IS ?))",
        [Variable.withString(exerciseId), Variable<String>(equipmentId)],
      );

  @override
  Stream<List<SessionNote>> watchSessionNotes() => watchFinishedWorkoutsVersion(_db).asyncMap((_) async {
        final rows = await _db.customSelect('''
          SELECT s.id AS id, s.title AS title, s.started_at AS started_at,
                 s.utc_offset_minutes AS utc_offset_minutes, s.notes AS notes,
                 (SELECT group_concat(cat, ',' ORDER BY n DESC, first_key) FROM (
                    SELECT e.category_id AS cat, COUNT(w.id) AS n, MIN(se.sort_key) AS first_key
                    FROM session_exercises se
                    JOIN exercises e ON e.id = se.exercise_id
                    LEFT JOIN workout_sets w ON w.session_exercise_id = se.id AND w.completed_at IS NOT NULL
                    WHERE se.session_id = s.id
                    GROUP BY e.category_id)) AS categories
          FROM workout_sessions s
          WHERE s.status = 'finished' AND s.deleted_at IS NULL AND s.notes IS NOT NULL AND s.notes != ''
          ORDER BY s.started_at DESC
          ''').get();
        return [
          for (final r in rows)
            SessionNote(
              sessionId: r.read<String>('id'),
              title: r.read<String?>('title'),
              startedAt: fromMs(r.read<int>('started_at')),
              utcOffsetMinutes: r.read<int>('utc_offset_minutes'),
              notes: r.read<String>('notes'),
              categoryIds: (r.read<String?>('categories') ?? '').split(',').where((c) => c.isNotEmpty).toList(),
            ),
        ];
      });

  @override
  Future<String> addNote(NoteKind kind, {String? refId, required String body, bool pinned = false}) async {
    if ((kind == NoteKind.general) != (refId == null)) {
      throw ArgumentError('General notes have no reference; exercise and machine notes need one');
    }
    final id = newId();
    await _db.into(_db.notes).insert(NotesCompanion.insert(
          id: id,
          kind: kind.dbValue,
          refId: Value(refId),
          body: body.trim(),
          pinned: Value(pinned),
          createdAt: _now,
          updatedAt: _now,
        ));
    return id;
  }

  @override
  Future<void> updateNote(String id, {String? body, bool? pinned}) =>
      (_db.update(_db.notes)..where((t) => t.id.equals(id))).write(NotesCompanion(
        body: body == null ? const Value.absent() : Value(body.trim()),
        pinned: pinned == null ? const Value.absent() : Value(pinned),
        updatedAt: Value(_now),
      ));

  @override
  Future<Note> deleteNote(String id) => _db.transaction(() async {
        final row = await _db.customSelect('$_noteSql WHERE n.id = ?', variables: [Variable.withString(id)]).getSingle();
        await (_db.delete(_db.notes)..where((t) => t.id.equals(id))).go();
        return _note(row);
      });

  @override
  Future<void> restoreNote(Note note) => _db.into(_db.notes).insert(NotesCompanion.insert(
        id: note.id,
        kind: note.kind.dbValue,
        refId: Value(note.refId),
        body: note.body,
        pinned: Value(note.pinned),
        createdAt: note.createdAt.ms,
        updatedAt: _now,
      ));
}
