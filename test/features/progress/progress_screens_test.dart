import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/app/router.dart';
import 'package:setwise/core/design_system/design_system.dart';
import 'package:setwise/core/time/clock.dart';
import 'package:setwise/core/units/load.dart';
import 'package:setwise/features/settings/data/drift_settings_repository.dart';
import 'package:setwise/features/settings/domain/settings.dart';
import 'package:setwise/features/workout/data/drift_workout_repository.dart';
import 'package:setwise/features/workout/domain/workout.dart';

import '../../helpers/pump.dart';
import '../library/library_harness.dart';

void main() {
  /// Logs a finished bench workout of [sets] (kg, reps) at [at] through the real repository.
  Future<String> logBench(LibraryHarness h, DateTime at, List<(double, int)> sets, {bool finish = true}) => h.run(() async {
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
        if (finish) {
          clock.current = at.add(const Duration(minutes: 50));
          await repo.finishSession(s);
        }
        clock.current = back;
        return s;
      });

  testWidgets('first run: Progress explains itself', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.progress);
    expect(find.text('Progress starts with your first workout'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('overview shows totals, consistency, muscles and records for the month', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    // testClock is 2 March 2026, 18:00.
    await logBench(h, DateTime(2026, 2, 20, 18), [(100, 5), (100, 5)]);
    await logBench(h, DateTime(2026, 3, 1, 18), [(105, 5), (100, 6)]);
    h.router.go(Routes.progress);
    await h.settle();

    expect(find.text('March 2026'), findsOneWidget);
    expect(find.text('Workouts'), findsWidgets);
    // March is in progress (today is 2 March), so it is compared with the same days of February.
    expect(find.text('vs 1 Feb – 2 Feb'), findsOneWidget);
    expect(find.bySemanticsLabel('Workouts: 1, +1 from the previous period'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('2 of 12 weeks'), 300);
    expect(find.text('Consistency'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Muscles'), 300);
    expect(find.bySemanticsLabel(RegExp('Most sets: Chest 2, Triceps 1')), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Records'), 300);
    expect(find.textContaining('Heaviest · 105 kg × 5'), findsOneWidget);

    // Step back a month: February's single workout set the baseline, so no records.
    await tester.scrollUntilVisible(find.text('March 2026'), -300);
    await h.tap(find.bySemanticsLabel('Previous period'));
    expect(find.text('February 2026'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('exercise progress: chart headline, records, best by reps and workouts', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    await logBench(h, DateTime(2026, 2, 20, 18), [(100, 5), (100, 5)]);
    await logBench(h, DateTime(2026, 3, 1, 18), [(105, 3), (90, 10)]);
    h.router.go(Routes.progress);
    await h.settle();
    await h.tap(find.text('Exercises'));
    await h.tap(find.text('Bench press'));

    expect(find.text('Progress'), findsWidgets);
    // Best e1RM: 90 × 10 → 120 (better than 105 × 3 → 115.5, and February's 100 × 5 → 116.7). It is
    // also the latest, so no separate latest line.
    expect(find.text('Best e1RM · yesterday'), findsOneWidget);
    expect(find.text('120 kg'), findsWidgets);
    expect(find.textContaining('Latest'), findsNothing);
    // The formula is one tap away.
    expect(find.textContaining('e1RM by Epley'), findsNothing);
    await h.tap(find.bySemanticsLabel('About this chart'));
    expect(find.textContaining('e1RM by Epley'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await h.settle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await h.settle();
    expect(find.text('Records'), findsOneWidget);
    expect(find.text('Heaviest'), findsOneWidget);
    expect(find.text('Best by reps'), findsOneWidget);
    expect(find.text('105 kg × 3, 90 kg × 10'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 1200));
    await h.settle();

    await h.tap(find.text('Weight'));
    expect(find.text('105 kg'), findsWidgets);
    await h.dispose();
  });

  testWidgets('a set that beats history is marked PR the moment it is ticked', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    await logBench(h, DateTime(2026, 2, 20, 18), [(100, 5)]);
    await logBench(h, DateTime(2026, 2, 27, 18), [(100, 5)]);
    await logBench(h, DateTime(2026, 3, 2, 17), [(102.5, 5), (100, 5)], finish: false);
    h.router.go(Routes.workout);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(findSwIcon(SwIcons.record), findsOneWidget, reason: '102.5 × 5 beats 100 × 5; the second set only ties');
    expect(find.bySemanticsLabel(RegExp('Personal record: Heaviest, Best e1RM')), findsOneWidget);
    await h.dispose();
  });

  testWidgets('ticking a set that beats history flashes a new record', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    await logBench(h, DateTime(2026, 2, 27, 18), [(100, 5)]);
    final id = await logBench(h, DateTime(2026, 3, 2, 17), [], finish: false);
    final repo = DriftWorkoutRepository(h.db, h.container.read(clockProvider));
    await h.run(() async {
      final set = (await repo.getSession(id))!.exercises.single.sets.single;
      await repo.updateSet(set.id, const SetPatch(load: Load(105, LoadUnit.kg), reps: 5));
    });
    h.router.go(Routes.workout);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('New record'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Complete set'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('New record'), findsOneWidget);
    expect(findSwIcon(SwIcons.record), findsNWidgets(2), reason: 'the flash and the set dot');
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 500));
    expect(findSwIcon(SwIcons.record), findsOneWidget, reason: 'the flash goes; the set dot keeps the mark');
    await h.dispose();
  });

  testWidgets('switching to Brzycki changes the e1RM everywhere', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    await logBench(h, DateTime(2026, 3, 1, 18), [(100, 5)]);
    await h.run(() => DriftSettingsRepository(h.db).set(SettingsKeys.e1rmFormula, 'brzycki'));
    final bench = await h.run(() async => (await h.db.select(h.db.exercises).get()).firstWhere((e) => e.sourceKey == 'wger:bench').id);
    unawaited(h.router.push(Routes.exerciseProgressPath(bench)));
    await h.settle();
    expect(find.text('112.5 kg'), findsWidgets);
    await h.tap(find.bySemanticsLabel('About this chart'));
    expect(find.textContaining('e1RM by Brzycki'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('settings: the e1RM formula is chosen in Progress', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.settings);
    await tester.scrollUntilVisible(find.text('e1RM formula'), 300);
    await h.tap(find.text('Brzycki'));
    expect(find.textContaining('e1RM by Brzycki'), findsOneWidget);
    final s = await h.run(() => DriftSettingsRepository(h.db).get());
    expect(s.e1rmFormula.dbValue, 'brzycki');
    await h.dispose();
  });

  testWidgets('overview fits a 320 dp phone without overflow', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    tester.view.physicalSize = const Size(960, 2400); // 320 dp
    await logBench(h, DateTime(2026, 3, 1, 18), [(100, 5)]);
    h.router.go(Routes.progress);
    await h.settle();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Records'), 300);
    expect(tester.takeException(), isNull);
    await h.dispose();
  });
}
