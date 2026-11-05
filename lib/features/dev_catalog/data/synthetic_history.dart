import 'dart:math';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/time/clock.dart';
import '../../../core/utils/ids.dart';
import '../../../core/utils/sort_key.dart';

/// What [generateSyntheticHistory] wrote.
class SyntheticHistoryStats {
  const SyntheticHistoryStats({required this.sessions, required this.exercises, required this.sets});

  final int sessions;
  final int exercises;
  final int sets;

  @override
  String toString() => '$sessions workouts, $exercises exercise entries, $sets sets';
}

/// Fills [db] with [years] of plausible finished workouts ending the day before [end]: about six
/// a week, five or six exercises each, a warm-up and three or four working sets per exercise,
/// with loads that slowly climb. Deterministic for a given [seed].
///
/// For performance tests (ARCHITECTURE §6: analytics under 100 ms on a 5-year, ~1,500-workout
/// history) and for looking at the Progress screens with realistic data in debug builds. It
/// writes rows directly, in one transaction, and never touches existing data.
Future<SyntheticHistoryStats> generateSyntheticHistory(
  AppDatabase db, {
  required DateTime end,
  int years = 5,
  int seed = 42,
  double trainingDayChance = 0.82,
}) async {
  final rng = Random(seed);

  // Weight × reps exercises, preferring the classic barbell and machine lifts if they exist.
  final candidates = await db.customSelect(
    '''
    SELECT id, COALESCE(custom_name, name) AS name FROM exercises
    WHERE tracking_type = 'weight_reps' AND archived_at IS NULL
    ORDER BY CASE equipment_kind_id WHEN 'barbell' THEN 0 WHEN 'machine' THEN 1 WHEN 'cable' THEN 2
      WHEN 'dumbbell' THEN 3 ELSE 4 END, name
    LIMIT 18
    ''',
  ).get();
  if (candidates.isEmpty) return const SyntheticHistoryStats(sessions: 0, exercises: 0, sets: 0);
  final exercises = [for (final r in candidates) (id: r.read<String>('id'), name: r.read<String>('name'))];

  // Three splits rotate through the list (wrapping when there are few exercises); each exercise
  // has its own starting load.
  final per = max(1, (exercises.length / 3).ceil());
  final splits = [
    for (var k = 0; k < 3; k++) [for (var i = 0; i < 6; i++) exercises[(k * per + i) % exercises.length]],
  ];
  final baseKg = {for (final e in exercises) e.id: 20.0 + rng.nextInt(16) * 5};

  final nowMs = DateTime.now().ms;
  final machines = <String>[];
  await db.transaction(() async {
    for (final name in ['Plate-loaded press A', 'Selectorised press B']) {
      final id = newId();
      machines.add(id);
      await db.into(db.equipment).insert(EquipmentCompanion.insert(
            id: id,
            name: name,
            equipmentKindId: 'machine',
            loadUnit: const Value('kg'),
            createdAt: nowMs,
            updatedAt: nowMs,
          ));
    }
  });
  final machineExercise = exercises.length > 1 ? exercises[1].id : null;

  final last = DateTime(end.year, end.month, end.day);
  final first = DateTime(last.year - years, last.month, last.day);
  final totalDays = last.difference(first).inDays;

  var sessions = 0, entries = 0, sets = 0, split = 0;
  final sessionRows = <WorkoutSessionsCompanion>[];
  final entryRows = <SessionExercisesCompanion>[];
  final setRows = <WorkoutSetsCompanion>[];

  for (var day = 0; day < totalDays; day++) {
    if (rng.nextDouble() > trainingDayChance) continue;
    final date = first.add(Duration(days: day));
    final progress = day / totalDays;
    final start = DateTime(date.year, date.month, date.day, 6 + rng.nextInt(14), rng.nextInt(60));
    final minutes = 40 + rng.nextInt(45);
    final sessionId = newId();
    sessionRows.add(WorkoutSessionsCompanion.insert(
      id: sessionId,
      status: 'finished',
      startedAt: start.ms,
      endedAt: Value(start.add(Duration(minutes: minutes)).ms),
      utcOffsetMinutes: start.timeZoneOffset.inMinutes,
      createdAt: start.ms,
      updatedAt: start.ms,
    ));
    sessions++;

    final plan = {for (final e in splits[split++ % splits.length]) e.id: e}.values.toList();
    final count = min(plan.length, 5 + rng.nextInt(2));
    var seKey = SortKey.first;
    var minute = 0;
    for (var i = 0; i < count; i++) {
      final ex = plan[i];
      final equipmentId = ex.id == machineExercise ? machines[rng.nextInt(machines.length)] : null;
      final seId = newId();
      entryRows.add(SessionExercisesCompanion.insert(
        id: seId,
        sessionId: sessionId,
        exerciseId: ex.id,
        equipmentId: Value(equipmentId),
        sortKey: seKey,
        exerciseNameSnapshot: ex.name,
        equipmentNameSnapshot: Value(equipmentId == null ? null : (equipmentId == machines[0] ? 'Plate-loaded press A' : 'Selectorised press B')),
        trackingTypeSnapshot: 'weight_reps',
        createdAt: start.ms,
        updatedAt: start.ms,
      ));
      seKey = SortKey.after(seKey);
      entries++;

      // Slow climb, a deload every few months, and day-to-day noise; snapped to 2.5 kg.
      final cycle = sin(progress * pi * 14) * 0.04;
      final target = baseKg[ex.id]! * (1 + 0.45 * progress + cycle) + (rng.nextDouble() - 0.5) * 5;
      final working = max(2.5, (target / 2.5).round() * 2.5);
      final setCount = 4 + rng.nextInt(2); // warm-up + 3–4 working
      var wKey = SortKey.first;
      for (var j = 0; j < setCount; j++) {
        final warmup = j == 0;
        final reps = warmup ? 10 : 5 + rng.nextInt(6);
        minute += 2 + rng.nextInt(2);
        final done = start.add(Duration(minutes: minute)).ms;
        setRows.add(WorkoutSetsCompanion.insert(
          id: newId(),
          sessionExerciseId: seId,
          sortKey: wKey,
          setType: warmup ? 'warmup' : 'working',
          loadValue: Value(warmup ? max(2.5, (working * 0.5 / 2.5).round() * 2.5) : working),
          loadUnit: const Value('kg'),
          reps: Value(reps),
          completedAt: Value(done),
          createdAt: done,
          updatedAt: done,
        ));
        wKey = SortKey.after(wKey);
        sets++;
      }
    }
  }

  await db.batch((b) {
    b.insertAll(db.workoutSessions, sessionRows);
    b.insertAll(db.sessionExercises, entryRows);
    b.insertAll(db.workoutSets, setRows);
  });
  return SyntheticHistoryStats(sessions: sessions, exercises: entries, sets: sets);
}
