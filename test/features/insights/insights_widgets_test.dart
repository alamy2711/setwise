import 'dart:async';

import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/app/providers.dart';
import 'package:setwise/app/router.dart';
import 'package:setwise/core/design_system/design_system.dart';
import 'package:setwise/core/time/clock.dart';
import 'package:setwise/core/units/load.dart';
import 'package:setwise/features/insights/domain/insight.dart';
import 'package:setwise/features/insights/presentation/insights_section.dart';
import 'package:setwise/features/progress/domain/analytics.dart';
import 'package:setwise/features/progress/domain/e1rm.dart';
import 'package:setwise/features/progress/presentation/exercise_progress_screen.dart';
import 'package:setwise/features/settings/data/drift_settings_repository.dart';
import 'package:setwise/features/settings/domain/settings.dart';
import 'package:setwise/features/workout/data/drift_workout_repository.dart';
import 'package:setwise/features/workout/domain/workout.dart';

import '../library/library_harness.dart';

/// testClock's day: Monday 2 March 2026.
final today = DateTime.utc(2026, 3, 2);
DateTime at(int daysAgo) => today.subtract(Duration(days: daysAgo)).add(const Duration(hours: 18));

/// Serves a fixed snapshot and keeps dismissals in memory, so the widgets can be tested without
/// building months of workouts.
class FakeInsightsRepository implements InsightsRepository {
  FakeInsightsRepository(this.snapshot);

  InsightSnapshot snapshot;
  final dismissed = <String, String>{};
  final _changes = StreamController<Map<String, String>>.broadcast();

  @override
  Future<InsightSnapshot> loadSnapshot({required DateTime today, required E1rmFormula formula}) async => snapshot;

  @override
  Stream<String> watchCheckinsVersion() => Stream.value('0');

  @override
  Stream<Map<String, String>> watchDismissals() async* {
    yield Map.of(dismissed);
    yield* _changes.stream;
  }

  @override
  Future<void> dismiss(Insight insight) async {
    dismissed[insight.key] = insight.fingerprint;
    _changes.add(Map.of(dismissed));
  }

  @override
  Future<void> restore(String key) async {
    dismissed.remove(key);
    _changes.add(Map.of(dismissed));
  }
}

List<E1rmWorkout> plateau(String id, String name, int lastDaysAgo) => [
      for (final (d, e1rm) in [(60, 117.0), (50, 116.0), (30, 115.0), (20, 116.0), (10, 115.0), (lastDaysAgo, 116.5)])
        E1rmWorkout(
          sessionId: '$id-$d',
          exerciseId: id,
          exerciseName: name,
          equipmentId: null,
          equipmentName: null,
          local: at(d),
          e1rmKg: e1rm,
          loadKg: e1rm / (1 + 5 / 30),
          reps: 5,
        ),
    ];

SessionStat workout(int daysAgo, double volumeKg) => SessionStat(
      id: 'w$daysAgo',
      startedAt: at(daysAgo),
      utcOffsetMinutes: 0,
      endedAt: null,
      sets: 10,
      reps: 50,
      volumeKg: volumeKg,
    );

/// Four insights: two plateaus, a volume jump and a push/pull balance, in that order.
InsightSnapshot fourInsights(String benchId) => InsightSnapshot(
      today: today,
      formula: E1rmFormula.epley,
      e1rm: [...plateau(benchId, 'Bench press', 1), ...plateau('squat', 'Squat', 3)],
      workouts: [workout(30, 1000), workout(20, 1000), workout(10, 1000), workout(2, 1500)],
      muscleWeeks: [
        MuscleWeekRow(muscleId: 'chest', weeksAgo: 0, sets: 18, lastLocal: at(1)),
        MuscleWeekRow(muscleId: 'lats', weeksAgo: 0, sets: 6, lastLocal: at(1)),
      ],
      muscles: const [MuscleInfo(id: 'chest', name: 'Chest'), MuscleInfo(id: 'lats', name: 'Lats')],
    );

void main() {
  /// Logs one finished bench workout, so Progress shows its overview.
  Future<String> logBench(LibraryHarness h, DateTime at, List<(double, int)> sets) => h.run(() async {
        final clock = h.container.read(clockProvider) as FakeClock;
        final repo = DriftWorkoutRepository(h.db, clock);
        final back = clock.current;
        clock.current = at;
        final s = await repo.startSession();
        final bench = (await h.db.select(h.db.exercises).get()).firstWhere((e) => e.sourceKey == 'wger:bench').id;
        final se = await repo.addExercise(s, bench);
        var ids = (await repo.getSession(s))!.exercises.single.sets.map((x) => x.id).toList();
        while (ids.length < sets.length) {
          ids = [...ids, await repo.addSet(se)];
        }
        for (var i = 0; i < sets.length; i++) {
          await repo.completeSet(ids[i], patch: SetPatch(load: Load(sets[i].$1, LoadUnit.kg), reps: sets[i].$2));
        }
        clock.current = at.add(const Duration(minutes: 50));
        await repo.finishSession(s);
        clock.current = back;
        return bench;
      });

  Future<(LibraryHarness, FakeInsightsRepository)> pumpWithFake(WidgetTester tester, {bool empty = false}) async {
    final fake = FakeInsightsRepository(InsightSnapshot(today: today, formula: E1rmFormula.epley));
    final h = await LibraryHarness.pump(
      tester,
      location: Routes.train,
      overrides: [insightsRepositoryProvider.overrideWithValue(fake)],
    );
    final bench = await logBench(h, DateTime(2026, 3, 1, 18), [(100, 5)]);
    if (!empty) fake.snapshot = fourInsights(bench);
    h.router.go(Routes.progress);
    await h.settle();
    return (h, fake);
  }

  /// An icon button by its name.
  Finder button(String label) => find.byWidgetPredicate((w) => w is SwIconButton && w.semanticLabel == label);

  /// The "Why am I seeing this?" button of each card on Progress.
  Finder cards() => find.descendant(of: find.byType(InsightsSection), matching: button('Why am I seeing this?'));

  testWidgets('Progress shows the first 3 insights and links to all of them', (tester) async {
    final (h, _) = await pumpWithFake(tester);
    expect(find.text('Insights'), findsOneWidget);
    expect(cards(), findsNWidgets(3));
    expect(find.text('Bench press has levelled off'), findsOneWidget);
    expect(find.text('Squat has levelled off'), findsOneWidget);
    expect(find.text('Volume up 100%'), findsOneWidget);
    expect(find.text('More push than pull'), findsNothing, reason: 'the fourth is on the Insights screen');

    await h.tap(find.text('All insights'));
    expect(find.text('More push than pull'), findsOneWidget);
    expect(find.text('18 push and 6 pull sets in 28 days'), findsOneWidget);
    expect(button('Why am I seeing this?'), findsNWidgets(4));
    await h.dispose();
  });

  testWidgets('nothing at all on Progress when there are no insights, or when they are off', (tester) async {
    final (h, fake) = await pumpWithFake(tester, empty: true);
    expect(find.text('Insights'), findsNothing);
    expect(find.text('Nothing to point out right now'), findsNothing, reason: 'no empty state on Progress');

    fake.snapshot = fourInsights('bench');
    await h.run(() => DriftSettingsRepository(h.db).set(SettingsKeys.insightsEnabled, false));
    await h.settle();
    expect(find.text('Insights'), findsNothing);
    expect(cards(), findsNothing);

    await h.run(() => DriftSettingsRepository(h.db).set(SettingsKeys.insightsEnabled, true));
    await h.settle();
    expect(cards(), findsNWidgets(3));
    await h.dispose();
  });

  testWidgets('"Why am I seeing this?" shows the rule with its thresholds and the rows', (tester) async {
    final (h, _) = await pumpWithFake(tester);
    await h.tap(cards().first);
    expect(find.text('The rule'), findsOneWidget);
    expect(
      find.textContaining('at least 4 workouts in the last 6 weeks and at least 6 counting the 12 weeks before'),
      findsOneWidget,
    );
    expect(find.text('Last 6 weeks'), findsOneWidget);
    expect(find.text('Best in the 12 weeks before'), findsOneWidget);
    // The earlier best (117 kg, 60 days ago) and the recent workouts' e1RM with their sets.
    expect(find.text('117 kg'), findsOneWidget);
    expect(find.text('116.5 kg'), findsOneWidget);
    expect(find.textContaining(' × 5'), findsNWidgets(5), reason: 'four recent workouts and the earlier best');
    expect(find.textContaining('e1RM by Epley'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('dismiss with Undo; dismissed insights stay on the Insights screen', (tester) async {
    final (h, fake) = await pumpWithFake(tester);
    final dismiss = find.descendant(of: find.byType(InsightsSection), matching: button('Dismiss'));
    await h.tap(dismiss.first);
    expect(find.text('Bench press has levelled off'), findsNothing);
    expect(find.text('More push than pull'), findsOneWidget, reason: 'the next one moves up');
    expect(find.text('Insight dismissed'), findsOneWidget);
    await h.tap(find.text('Undo'));
    expect(find.text('Bench press has levelled off'), findsOneWidget);
    expect(fake.dismissed, isEmpty);

    await h.tap(dismiss.first);
    await h.tap(find.text('All insights'));
    expect(find.text('Bench press has levelled off'), findsNothing);
    await h.tap(find.text('Show 1 dismissed'));
    expect(find.text('Bench press has levelled off'), findsOneWidget);
    await h.tap(button('Show again'));
    expect(fake.dismissed, isEmpty);
    expect(find.text('Show 1 dismissed'), findsNothing);
    await h.dispose();
  });

  testWidgets('cards and the why sheet fit a 320 dp phone', (tester) async {
    final (h, _) = await pumpWithFake(tester);
    tester.view.physicalSize = const Size(960, 2400);
    await h.settle();
    expect(tester.takeException(), isNull);
    await h.tap(cards().first);
    expect(tester.takeException(), isNull);
    await h.dispose();
  });

  testWidgets('with the real database: a bench plateau appears on Progress and opens its progress', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    for (final (d, kg) in [(60, 100.0), (50, 97.5), (30, 97.5), (20, 100.0), (10, 97.5), (2, 97.5)]) {
      await logBench(h, DateTime(2026, 3, 2 - d, 18), [(kg, 5)]);
    }
    h.router.go(Routes.progress);
    await h.settle();
    expect(find.text('Bench press has levelled off'), findsOneWidget);
    expect(find.text('Best e1RM 116.7 kg for 6 weeks'), findsOneWidget);
    await h.tap(find.text('Bench press has levelled off'));
    expect(find.byType(ExerciseProgressScreen), findsOneWidget);
    expect(find.textContaining('Best e1RM · '), findsOneWidget);
    await h.dispose();
  });
}
