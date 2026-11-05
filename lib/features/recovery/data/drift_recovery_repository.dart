import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/time/clock.dart';
import '../../../core/utils/ids.dart';
import '../domain/recovery.dart';

class DriftRecoveryRepository implements RecoveryRepository {
  DriftRecoveryRepository(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  Future<List<DailyCheckin>> _read(String where, List<Variable> args) async {
    final rows = await _db
        .customSelect('SELECT * FROM daily_checkins $where ORDER BY day DESC', variables: args)
        .map((r) => _db.dailyCheckins.map(r.data))
        .get();
    if (rows.isEmpty) return const [];
    final soreness = await (_db.select(_db.sorenessEntries)..where((s) => s.checkinId.isIn(rows.map((r) => r.id)))).get();
    final byCheckin = <String, Map<String, SorenessLevel>>{};
    for (final s in soreness) {
      byCheckin.putIfAbsent(s.checkinId, () => {})[s.muscleId] = SorenessLevel.fromDb(s.level);
    }
    return [
      for (final r in rows)
        DailyCheckin(
          id: r.id,
          day: r.day,
          sleep: r.sleepMinutes == null ? null : Duration(minutes: r.sleepMinutes!),
          energy: r.energy,
          isRestDay: r.isRestDay,
          note: r.note,
          soreness: byCheckin[r.id] ?? const {},
        ),
    ];
  }

  /// Re-reads on any change to the two tables. The trigger query has SQL of its own: Drift shares
  /// stream queries by SQL text and variables, not by `readsFrom`, so a bare `SELECT 1` would
  /// join another repository's stream and only fire on that one's tables.
  Stream<List<DailyCheckin>> _watch(String where, List<Variable> args) => _db
      // Its own SQL text: Drift shares streams by SQL and variables, ignoring readsFrom.
      .customSelect('SELECT 1 AS recovery_tables', readsFrom: {_db.dailyCheckins, _db.sorenessEntries})
      .watch()
      .asyncMap((_) => _read(where, args));

  @override
  Stream<DailyCheckin?> watchDay(String day) =>
      _watch('WHERE day = ?', [Variable.withString(day)]).map((l) => l.isEmpty ? null : l.single);

  @override
  Stream<List<DailyCheckin>> watchRange({String? from, String? to}) {
    final where = <String>[];
    final args = <Variable>[];
    if (from != null) {
      where.add('day >= ?');
      args.add(Variable.withString(from));
    }
    if (to != null) {
      where.add('day <= ?');
      args.add(Variable.withString(to));
    }
    return _watch(where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}', args);
  }

  @override
  Future<void> save(DailyCheckin c) => _db.transaction(() async {
        if (c.isEmpty) return delete(c.day);
        final now = _clock.now().ms;
        final existing = await (_db.select(_db.dailyCheckins)..where((t) => t.day.equals(c.day))).getSingleOrNull();
        final id = existing?.id ?? newId();
        final note = c.note == null || c.note!.trim().isEmpty ? null : c.note!.trim();
        final values = DailyCheckinsCompanion(
          sleepMinutes: Value(c.sleep?.inMinutes),
          energy: Value(c.energy),
          isRestDay: Value(c.isRestDay),
          note: Value(note),
          updatedAt: Value(now),
        );
        if (existing == null) {
          await _db.into(_db.dailyCheckins).insert(
                values.copyWith(id: Value(id), day: Value(c.day), createdAt: Value(now)),
              );
        } else {
          await (_db.update(_db.dailyCheckins)..where((t) => t.id.equals(id))).write(values);
        }
        await (_db.delete(_db.sorenessEntries)..where((s) => s.checkinId.equals(id))).go();
        await _db.batch((b) => b.insertAll(_db.sorenessEntries, [
              for (final MapEntry(:key, :value) in c.soreness.entries)
                SorenessEntriesCompanion.insert(checkinId: id, muscleId: key, level: value.dbValue),
            ]));
      });

  @override
  Future<void> delete(String day) => (_db.delete(_db.dailyCheckins)..where((t) => t.day.equals(day))).go();
}
