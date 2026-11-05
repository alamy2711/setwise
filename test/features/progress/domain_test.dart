import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/units/load.dart';
import 'package:setwise/features/exercises/domain/tracking_type.dart';
import 'package:setwise/features/progress/domain/analytics.dart';
import 'package:setwise/features/progress/domain/e1rm.dart';
import 'package:setwise/features/progress/domain/period.dart';
import 'package:setwise/features/progress/domain/records.dart';
import 'package:setwise/features/workout/domain/workout.dart';

var _n = 0;

WorkoutSet _set(double? kg, int? reps, {SetType type = SetType.working, LoadUnit unit = LoadUnit.kg, Duration? duration}) =>
    WorkoutSet(
      id: 'set${_n++}',
      sessionExerciseId: 'se',
      sortKey: 'a$_n',
      setType: type,
      load: kg == null ? null : Load(kg, unit),
      reps: reps,
      duration: duration,
      completedAt: DateTime(2026),
    );

ScopeSession _session(int day, List<WorkoutSet> sets, {TrackingType type = TrackingType.weightReps, String? equipment = 'm1'}) =>
    ScopeSession(
      sessionId: 's$day',
      startedAt: DateTime.utc(2026, 1, day, 17),
      utcOffsetMinutes: 60,
      exerciseId: 'bench',
      exerciseName: 'Bench press',
      equipmentId: equipment,
      equipmentName: equipment,
      trackingType: type,
      sets: sets,
    );

void main() {
  group('e1RM', () {
    test('Epley and Brzycki, a single is itself, high reps are not estimated', () {
      expect(E1rmFormula.epley.estimate(100, 5), closeTo(116.667, 0.001));
      expect(E1rmFormula.brzycki.estimate(100, 5), closeTo(112.5, 0.001));
      expect(E1rmFormula.epley.estimate(140, 1), 140);
      expect(E1rmFormula.brzycki.estimate(140, 1), 140);
      expect(E1rmFormula.epley.estimate(60, 13), isNull);
      expect(E1rmFormula.epley.estimate(0, 5), isNull);
      expect(E1rmFormula.epley.estimate(100, 0), isNull);
    });

    test('unknown stored values fall back to Epley', () {
      expect(E1rmFormula.fromDb('brzycki'), E1rmFormula.brzycki);
      expect(E1rmFormula.fromDb(null), E1rmFormula.epley);
      expect(E1rmFormula.fromDb('nonsense'), E1rmFormula.epley);
    });
  });

  group('records', () {
    test('the first workout is the baseline: nothing in it is flagged', () {
      final t = RecordTracker();
      final r = t.add(_session(1, [_set(60, 8), _set(80, 5), _set(100, 3)]));
      expect(r.isEmpty, isTrue);
      expect(t.best(RecordKind.heaviest)!.value, 100);
    });

    test('heavier, better e1RM, more reps at a load and volume are flagged against what came before', () {
      final t = RecordTracker()..add(_session(1, [_set(100, 5), _set(100, 5)]));
      final heavier = _set(102.5, 3);
      final r = t.add(_session(2, [heavier, _set(100, 6), _set(100, 6)]));
      expect(r.bySet[heavier.id], {RecordKind.heaviest});
      // 100 × 6 beats 100 × 5 on reps and on e1RM (120 > 116.7, and > 102.5 × 3 = 112.75).
      final second = r.session.sets[1];
      expect(r.bySet[second.id], {RecordKind.repsAtLoad, RecordKind.e1rm});
      // The third set only equals the second: not a record.
      expect(r.bySet.containsKey(r.session.sets[2].id), isFalse);
      expect(r.volume, isTrue);
      expect(r.kinds, {RecordKind.heaviest, RecordKind.e1rm, RecordKind.repsAtLoad, RecordKind.sessionVolume});
    });

    test('reps at a load only count when no heavier set had as many reps', () {
      final t = RecordTracker()..add(_session(1, [_set(100, 8)]));
      final lighter = _set(90, 8);
      final r = t.add(_session(2, [lighter]));
      expect(r.bySet[lighter.id], isNull, reason: '8 reps at 100 already beats 8 at 90');
      final r2 = t.add(_session(3, [_set(90, 9)]));
      expect(r2.bySet.values.single, contains(RecordKind.repsAtLoad));
    });

    test('warm-ups never count', () {
      final t = RecordTracker()..add(_session(1, [_set(100, 5)]));
      final r = t.add(_session(2, [_set(120, 5, type: SetType.warmup), _set(90, 5)]));
      expect(r.isEmpty, isTrue);
    });

    test('lb and kg compare by mass; level loads are kept apart and have no e1RM', () {
      final t = RecordTracker()..add(_session(1, [_set(100, 5)]));
      final lb = _set(225, 5, unit: LoadUnit.lb); // 102.06 kg
      expect(t.add(_session(2, [lb])).bySet[lb.id], contains(RecordKind.heaviest));
      final level = _set(14, 10, unit: LoadUnit.level);
      t.add(_session(3, [level]));
      expect(t.best(RecordKind.heaviest, level: true)!.value, 14);
      expect(t.best(RecordKind.heaviest)!.set!.id, lb.id);
    });

    test('bodyweight exercises track most reps; assisted loads are not volume', () {
      final t = RecordTracker()..add(_session(1, [_set(null, 8)], type: TrackingType.bodyweightReps));
      final r = t.add(_session(2, [_set(null, 10)], type: TrackingType.bodyweightReps));
      expect(r.kinds, {RecordKind.mostReps});

      final a = RecordTracker()..add(_session(1, [_set(30, 8)], type: TrackingType.assistedBodyweight));
      expect(a.add(_session(2, [_set(40, 8)], type: TrackingType.assistedBodyweight)).isEmpty, isTrue);
    });

    test('a copy checks today against history without changing it', () {
      final history = RecordTracker()..add(_session(1, [_set(100, 5)]));
      final today = history.copy().add(_session(2, [_set(110, 5)]));
      expect(today.kinds, contains(RecordKind.heaviest));
      expect(history.best(RecordKind.heaviest)!.value, 100);
    });

    test('rep maxes keep the heaviest load per rep count, up to 12 reps, without dominated rows', () {
      final t = RecordTracker()
        ..add(_session(1, [_set(100, 5), _set(80, 10), _set(40, 20), _set(80, 8)]))
        ..add(_session(2, [_set(105, 5)]));
      expect(t.repMaxes.keys, [5, 10], reason: '80 × 8 says nothing next to 80 × 10');
      expect(t.repMaxes[5]!.value, 105);
    });

    test('record history scopes by machine and lists newest first', () {
      final out = recordHistory([
        _session(1, [_set(100, 5)]),
        _session(2, [_set(80, 5)], equipment: 'm2'), // baseline on m2
        _session(3, [_set(90, 5)], equipment: 'm2'),
        _session(4, [_set(95, 5)]), // below m1's 100
      ]);
      expect(out.map((r) => r.session.sessionId), ['s3']);
    });
  });

  group('periods', () {
    test('week, month and year contain the day and step back and forth', () {
      final wed = DateTime(2026, 3, 4, 18);
      final week = Period.containing(PeriodKind.week, wed);
      expect(week.start, DateTime.utc(2026, 3, 2));
      expect(week.end, DateTime.utc(2026, 3, 9));
      expect(week.previous!.start, DateTime.utc(2026, 2, 23));
      final sundayWeek = Period.containing(PeriodKind.week, wed, weekStart: DateTime.sunday);
      expect(sundayWeek.start, DateTime.utc(2026, 3, 1));

      final month = Period.containing(PeriodKind.month, DateTime(2026, 1, 31));
      expect(month.previous!.start, DateTime.utc(2025, 12));
      expect(month.next!.end, DateTime.utc(2026, 3));
      expect(Period.containing(PeriodKind.year, wed).days, 365);
      expect(Period.allTime().previous, isNull);
    });

    test('a custom range includes both days and compares with the same length before it', () {
      final p = Period.custom(DateTime(2026, 3, 10), DateTime(2026, 3, 1));
      expect(p.start, DateTime.utc(2026, 3, 1));
      expect(p.days, 10);
      expect(p.previous!.start, DateTime.utc(2026, 2, 19));
      expect(p.contains(DateTime.utc(2026, 3, 10, 23)), isTrue);
      expect(p.contains(DateTime.utc(2026, 3, 11)), isFalse);
    });

    test('buckets: days for a month, months for a year, nothing for a day', () {
      final today = DateTime.utc(2026, 3, 4);
      expect(Period.containing(PeriodKind.month, today).bucketSizeFor(today: today), BucketSize.day);
      expect(Period.containing(PeriodKind.year, today).bucketSizeFor(today: today), BucketSize.month);
      expect(Period.containing(PeriodKind.day, today).bucketSizeFor(today: today), isNull);
      expect(Period.allTime().bucketSizeFor(firstWorkout: DateTime.utc(2022, 1, 1), today: today), BucketSize.month);
      expect(Period.allTime().bucketSizeFor(firstWorkout: DateTime.utc(2015, 1, 1), today: today), BucketSize.year);
    });
  });

  group('overview maths', () {
    SessionStat stat(DateTime local, {int sets = 10, double volume = 1000, int minutes = 60}) => SessionStat(
          id: '$local',
          startedAt: local,
          utcOffsetMinutes: 0,
          endedAt: local.add(Duration(minutes: minutes)),
          sets: sets,
          reps: sets * 8,
          volumeKg: volume,
        );

    test('totals, average duration and workouts per week', () {
      final t = summarize([stat(DateTime.utc(2026, 3, 2), minutes: 50), stat(DateTime.utc(2026, 3, 4), minutes: 70)], days: 14);
      expect(t.workouts, 2);
      expect(t.sets, 20);
      expect(t.reps, 160);
      expect(t.volumeKg, 2000);
      expect(t.averageDuration, const Duration(minutes: 60));
      expect(t.perWeek, 1);
      expect(summarize(const [], days: 1).perWeek, isNull);
    });

    test('buckets include empty days so gaps show', () {
      final p = Period.containing(PeriodKind.week, DateTime(2026, 3, 4));
      final b = bucketize([stat(DateTime.utc(2026, 3, 2, 7)), stat(DateTime.utc(2026, 3, 2, 18))], p, BucketSize.day,
          from: p.start!, to: p.end!);
      expect(b.length, 7);
      expect(b.first.workouts, 2);
      expect(b.skip(1).every((x) => x.workouts == 0), isTrue);
    });

    test('streak counts consecutive weeks; the current week does not break it before it is over', () {
      final today = DateTime.utc(2026, 3, 4); // Wednesday, nothing logged this week yet
      final stats = [
        stat(DateTime.utc(2026, 2, 24)),
        stat(DateTime.utc(2026, 2, 17)),
        stat(DateTime.utc(2026, 2, 3)), // gap on the week of 9 Feb
      ];
      final c = consistency(stats, lastDay: today, today: today);
      expect(c.weeks.length, 12);
      expect(c.streak, 2);
      expect(c.trainedWeeks, 3);
    });

    test('most improved compares first and last workout on the same machine', () {
      E1rmSample s(String ex, String? eq, int day, double kg) => E1rmSample(
            exerciseId: ex,
            exerciseName: ex,
            equipmentId: eq,
            equipmentName: eq,
            localStart: DateTime.utc(2026, 3, day),
            e1rmKg: kg,
          );
      final out = mostImproved([
        s('bench', 'm1', 1, 100),
        s('bench', 'm1', 20, 110),
        s('squat', null, 2, 140),
        s('squat', null, 21, 147),
        s('row', 'm2', 3, 80), // single workout: left out
        s('curl', null, 4, 40),
        s('curl', null, 25, 38), // went down: left out
      ]);
      expect(out.map((i) => i.first.exerciseId), ['bench', 'squat']);
      expect(out.first.ratio, closeTo(0.1, 1e-9));
    });

    test('nice axis ceilings', () {
      expect(niceCeil(87), 100);
      expect(niceCeil(120), 200);
      expect(niceCeil(2.2), 2.5);
    });
  });
}
