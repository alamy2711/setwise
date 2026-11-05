// Analytics over a 5-year synthetic history (ARCHITECTURE §6: under 100 ms per query on a
// mid-range phone). This runs on the development machine's VM, which is faster than a phone, so
// the test fails at the budget and prints each timing; the device check is in the Phase 3 report.
@Tags(['performance'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/database/app_database.dart';
import 'package:setwise/core/time/clock.dart';
import 'package:setwise/features/dev_catalog/data/synthetic_history.dart';
import 'package:setwise/features/progress/data/drift_analytics_repository.dart';
import 'package:setwise/features/progress/domain/analytics.dart';
import 'package:setwise/features/progress/domain/e1rm.dart';
import 'package:setwise/features/progress/domain/period.dart';
import 'package:setwise/features/progress/domain/records.dart';
import 'package:setwise/features/workout/data/drift_workout_repository.dart';

import '../helpers/db.dart';

const budgetMs = 100;

void main() {
  late AppDatabase db;
  late DriftAnalyticsRepository repo;
  late SyntheticHistoryStats stats;
  final today = DateTime(2026, 3, 2);

  setUpAll(() async {
    db = await seededDb();
    stats = await generateSyntheticHistory(db, end: today);
    repo = DriftAnalyticsRepository(db);
    // Warm SQLite's page cache and statement cache, as a running app would be.
    await repo.sessionStats();
    await repo.scopeSessions();
  });
  tearDownAll(() => db.close());

  Future<T> timed<T>(String name, Future<T> Function() body) async {
    final sw = Stopwatch()..start();
    final result = await body();
    sw.stop();
    // ignore: avoid_print
    print('${name.padRight(40)} ${sw.elapsedMilliseconds.toString().padLeft(4)} ms');
    expect(sw.elapsedMilliseconds, lessThan(budgetMs), reason: name);
    return result;
  }

  test('the generator writes about 1,500 workouts over 5 years', () {
    // ignore: avoid_print
    print('Synthetic history: $stats');
    expect(stats.sessions, inInclusiveRange(1400, 1650));
    expect(stats.sets, greaterThan(30000));
  });

  test('every analytics query stays under budget', () async {
    final month = Period.containing(PeriodKind.month, today.subtract(const Duration(days: 10)));
    final year = Period.containing(PeriodKind.year, today.subtract(const Duration(days: 100)));

    await timed('change signal (on every write)', () => repo.watchVersion().first);
    await timed('first workout', repo.firstWorkoutLocal);
    await timed('session stats, month', () => repo.sessionStats(from: month.start, to: month.end));
    final all = await timed('session stats, all time', repo.sessionStats);
    expect(all, hasLength(stats.sessions));
    await timed('muscle sets, year', () => repo.muscleSets(from: year.start, to: year.end));
    await timed('muscle sets, all time', repo.muscleSets);
    await timed('most trained, all time', repo.exerciseCounts);
    await timed('e1RM samples, year', () => repo.e1rmSamples(E1rmFormula.epley, from: year.start, to: year.end));
    await timed('e1RM samples, all time', () => repo.e1rmSamples(E1rmFormula.epley));
    await timed('trained exercises', repo.trainedExercises);

    final exerciseId = (await repo.trainedExercises()).first.exerciseId;
    final one = await timed('one exercise, all machines', () => repo.scopeSessions(exerciseId: exerciseId));
    await timed('one exercise: progress points', () async => [for (final s in one) ProgressPoint.of(s, E1rmFormula.epley)]);
    await timed('one exercise: records', () async => recordHistory(one));
    await timed('prior bests for one scope (ledger)', () => repo.priorBests(E1rmFormula.epley, exerciseId: exerciseId, matchEquipment: true, before: today));
    await timed('history list (Phase 2 query)', () => DriftWorkoutRepository(db, FakeClock(today)).watchHistory().first);
  });

  test("records for an overview window: prior bests + the window's sets", () async {
    final from = DateTime.utc(2026, 3, 2).subtract(const Duration(days: 90));
    final window = await timed('sets in the last 90 days', () => repo.scopeSessions(fromLocal: from));
    final prior = await timed('prior bests, exercises in the window', () => repo.priorBests(E1rmFormula.epley, beforeLocal: from, exerciseIds: {for (final s in window) s.exerciseId}));
    await timed('records in the window', () async => recordHistory(window, prior: prior));
    final year = Period.containing(PeriodKind.year, DateTime(2025, 6, 1));
    final ySets = await timed('sets in a year', () => repo.scopeSessions(fromLocal: year.start, toLocal: year.end));
    final yPrior = await timed('prior bests before that year', () => repo.priorBests(E1rmFormula.epley, beforeLocal: year.start, exerciseIds: {for (final s in ySets) s.exerciseId}));
    await timed('records in a year', () async => recordHistory(ySets, prior: yPrior));
  });
}
