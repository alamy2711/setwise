import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/units/load.dart';
import 'package:setwise/features/workout/domain/ledger.dart';
import 'package:setwise/features/workout/domain/workout.dart';

WorkoutSet _set(String id, {SetType type = SetType.working, double? kg, int? reps, bool done = false}) => WorkoutSet(
      id: id,
      sessionExerciseId: 'se',
      sortKey: id,
      setType: type,
      load: kg == null ? null : Load(kg, LoadUnit.kg),
      reps: reps,
      completedAt: done ? DateTime(2026) : null,
    );

PreviousPerformance _prev(List<WorkoutSet> sets) => PreviousPerformance(
      sessionId: 'p',
      startedAt: DateTime(2026),
      equipmentId: null,
      equipmentName: null,
      sameEquipment: true,
      sets: sets,
    );

void main() {
  test('suggests last time per set, by type, and the set above for extra sets', () {
    final prev = _prev([
      _set('w', type: SetType.warmup, kg: 40, reps: 10, done: true),
      _set('a', kg: 60, reps: 8, done: true),
      _set('b', kg: 60, reps: 7, done: true),
    ]);
    final today = [
      _set('1', type: SetType.warmup),
      _set('2'),
      _set('3', kg: 62.5),
      _set('4'),
    ];
    final rows = buildLedger(today, prev);
    expect(rows.map((r) => r.load?.value), [40, 60, 62.5, 62.5]);
    expect(rows.map((r) => r.reps), [10, 8, 7, 7]);
    expect(rows[3].previous, isNull);
    expect(rows[2].previous!.id, 'b');
  });

  test('with no history, suggestions flow down from what was entered above', () {
    final rows = buildLedger([_set('1', kg: 50, reps: 10), _set('2'), _set('3')], null);
    expect(rows.map((r) => (r.load?.value, r.reps)), [(50, 10), (50, 10), (50, 10)]);
    expect(rows.first.acceptPatch().load, isNull, reason: 'entered values are not re-written');
    expect(rows[1].acceptPatch().load, const Load(50, LoadUnit.kg));
  });

  test('accepting suggestions fills only the empty fields', () {
    final prev = _prev([_set('a', kg: 60, reps: 8, done: true)]);
    final rows = buildLedger([_set('1', reps: 10)], prev);
    final patch = rows.single.acceptPatch();
    expect(patch.load, const Load(60, LoadUnit.kg));
    expect(patch.reps, isNull);
  });

  group('deltas', () {
    test('load in the same unit', () {
      final d = loadDelta(const Load(62.5, LoadUnit.kg), const Load(60, LoadUnit.kg))!;
      expect(d.amount, 2.5);
      expect(d.isBetter, isTrue);
      expect(loadDelta(const Load(60, LoadUnit.kg), const Load(60, LoadUnit.kg)), isNull);
    });

    test('lb against kg converts to today\'s unit', () {
      final d = loadDelta(const Load(100, LoadUnit.lb), const Load(45, LoadUnit.kg))!;
      expect(d.amount, closeTo(0.79, 0.01));
    });

    test('level loads never compare with mass', () {
      expect(loadDelta(const Load(7, LoadUnit.level), const Load(45, LoadUnit.kg)), isNull);
      expect(loadDelta(const Load(7, LoadUnit.level), const Load(6, LoadUnit.level))!.amount, 1);
    });

    test('assisted exercises: less assistance is better', () {
      expect(loadDelta(const Load(20, LoadUnit.kg), const Load(25, LoadUnit.kg), lowerIsBetter: true)!.isBetter, isTrue);
    });

    test('reps', () {
      expect(countDelta(7, 8)!.isBetter, isFalse);
      expect(countDelta(8, 8), isNull);
    });
  });
}
