// Insights over a 5-year synthetic history (ARCHITECTURE §6: under 100 ms on a mid-range phone).
// Each query covers a window ending today, so its cost follows the window, not the history. This
// runs on the development machine's VM; the test fails at the budget and prints each timing.
@Tags(['performance'])
library;

import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/database/app_database.dart';
import 'package:setwise/core/time/clock.dart';
import 'package:setwise/core/utils/ids.dart';
import 'package:setwise/features/dev_catalog/data/synthetic_history.dart';
import 'package:setwise/features/insights/data/drift_insights_repository.dart';
import 'package:setwise/features/insights/domain/insight_rules.dart';
import 'package:setwise/features/progress/data/drift_analytics_repository.dart';
import 'package:setwise/features/progress/domain/e1rm.dart';
import 'package:setwise/features/progress/domain/period.dart';

import '../helpers/db.dart';

const budgetMs = 100;

void main() {
  late AppDatabase db;
  late DriftAnalyticsRepository analytics;
  late DriftInsightsRepository repo;
  final today = DateTime(2026, 3, 2);

  setUpAll(() async {
    db = await seededDb();
    await generateSyntheticHistory(db, end: today);
    // Five years of daily check-ins with sleep, as a diligent user would have.
    final ms = DateTime.now().millisecondsSinceEpoch;
    await db.batch((b) => b.insertAll(db.dailyCheckins, [
          for (var d = 0; d < 5 * 365; d++)
            DailyCheckinsCompanion.insert(
              id: newId(),
              day: dayKey(DateTime(today.year, today.month, today.day - d)),
              sleepMinutes: Value(380 + (d * 37) % 120),
              createdAt: ms,
              updatedAt: ms,
            ),
        ]));
    analytics = DriftAnalyticsRepository(db);
    repo = DriftInsightsRepository(db, analytics, FakeClock(today));
    // Warm SQLite's page cache and statement cache, as a running app would be.
    await analytics.sessionStats();
    computeInsights(await repo.loadSnapshot(today: today, formula: E1rmFormula.epley));
  });
  tearDownAll(() => db.close());

  Future<T> timed<T>(String name, Future<T> Function() body, {int budget = budgetMs}) async {
    final sw = Stopwatch()..start();
    final result = await body();
    sw.stop();
    // ignore: avoid_print
    print('${name.padRight(44)} ${sw.elapsedMilliseconds.toString().padLeft(4)} ms');
    expect(sw.elapsedMilliseconds, lessThan(budget), reason: name);
    return result;
  }

  test('loading the snapshot and running every rule stays under budget', () async {
    final day = wallDay(today);
    final end = day.add(const Duration(days: 1));
    final week = Period.containing(PeriodKind.week, day).start!;

    // The parts that reuse the analytics repository, one by one.
    final sessions = await timed('records: this week\'s sets', () => analytics.scopeSessions(fromLocal: week, toLocal: end));
    await timed(
      'records: bests from before this week',
      () => analytics.priorBests(E1rmFormula.epley, beforeLocal: week, exerciseIds: {for (final s in sessions) s.exerciseId}),
    );
    await timed('workouts, last 35 days', () => analytics.sessionStats(from: end.subtract(const Duration(days: 35)), to: end));

    // The whole snapshot (every query above plus e1RM per workout, muscle weeks, muscles, sleep).
    final snapshot = await timed('snapshot, all queries', () => repo.loadSnapshot(today: today, formula: E1rmFormula.epley));
    final insights = await timed('all six rules', () async => computeInsights(snapshot), budget: 20);
    // ignore: avoid_print
    print('Snapshot: ${snapshot.e1rm.length} e1RM workouts, ${snapshot.weekSessions.length} scope workouts this week, '
        '${snapshot.workouts.length} workouts, ${snapshot.muscleWeeks.length} muscle weeks, ${snapshot.sleep.length} nights; '
        '${insights.length} insights: ${insights.map((i) => i.key).join(', ')}');
    expect(snapshot.sleep, hasLength(35));
  });

  test('mid-week, with records to check against everything before the week', () async {
    // Thursday 26 February: this week already has four days of workouts.
    final thursday = DateTime(2026, 2, 26);
    // A fresh repository: the bests from before the week aren't in memory yet. That is the
    // overview's seeded record query (D13), the one part whose cost follows the history; its own
    // budget is checked by analytics_perf_test ("prior bests, exercises in the window"). Here it
    // only has to stay within a few times the budget, once a week.
    final cold = DriftInsightsRepository(db, analytics, FakeClock(thursday));
    await timed(
      'snapshot, Thursday, first of the week',
      () => cold.loadSnapshot(today: thursday, formula: E1rmFormula.epley),
      budget: 4 * budgetMs,
    );
    // Afterwards, while nothing before the week changes, only the windows are read.
    final snapshot = await timed('snapshot, Thursday', () => cold.loadSnapshot(today: thursday, formula: E1rmFormula.epley));
    final insights = await timed('all six rules, Thursday', () async => computeInsights(snapshot), budget: 20);
    // ignore: avoid_print
    print('Thursday: ${snapshot.weekSessions.length} scope workouts this week; '
        '${insights.length} insights: ${insights.map((i) => i.key).join(', ')}');
    expect(snapshot.weekSessions, isNotEmpty);
  });
}
