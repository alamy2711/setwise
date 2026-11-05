import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/app/router.dart';
import 'package:setwise/core/time/clock.dart';
import 'package:setwise/features/workout/data/drift_workout_repository.dart';

import '../../helpers/db.dart';
import '../library/library_harness.dart';

void main() {
  /// Pumps frames without waiting to settle: the rest bar ticks for as long as rest runs.
  Future<void> frames(WidgetTester tester, [int n = 12]) async {
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.tap(f);
    await frames(tester);
  }

  Future<void> typeOnPad(WidgetTester tester, String digits) async {
    for (final d in digits.split('')) {
      await tester.tap(find.text(d).last);
      await tester.pump();
    }
    await tap(tester, find.text('Done').last);
  }

  testWidgets('start, add an exercise, log a set, rest, finish, see it in history', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    final clock = h.container.read(clockProvider) as FakeClock;
    final repo = DriftWorkoutRepository(h.db, clock);

    await tap(tester, find.text('Start workout'));
    expect(find.text('Add your first exercise'), findsOneWidget);

    await tap(tester, find.text('Add exercise').last);
    await tester.enterText(find.byType(EditableText).last, 'bench');
    await frames(tester);
    await tap(tester, find.text('Bench press').last);
    expect(find.text('Bench press'), findsOneWidget);
    expect(find.text('No history yet'), findsOneWidget);

    await tap(tester, find.text('–').first); // load
    await typeOnPad(tester, '60');
    await tap(tester, find.text('–').first); // reps
    await typeOnPad(tester, '8');
    expect(find.text('60'), findsOneWidget);

    await tap(tester, find.bySemanticsLabel('Complete set'));
    expect(find.text('Rest'), findsOneWidget, reason: 'auto-start rest is on by default');

    // Everything is on disk before finishing (D7).
    final active = (await h.run(repo.getActive))!;
    expect(active.completedSets, 1);
    expect(active.restTimerEndsAt, clock.now().add(const Duration(seconds: 90)));

    clock.advance(const Duration(minutes: 40));
    await tap(tester, find.text('Finish'));
    expect(find.text('1 set ticked.'), findsOneWidget, reason: 'no note about unticked sets when there are none');
    await tap(tester, find.text('Finish').last);
    await frames(tester, 20);

    expect(find.text('Chest'), findsWidgets, reason: 'lands on the finished workout');
    final rows = await h.run(() => h.db.select(h.db.workoutSessions).get());
    expect(rows.single.status, 'finished');
    expect(rows.single.restTimerEndsAt, isNull);

    // Unmount and let toasts and stream timers run out before the test ends.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a workout in progress is offered for resume after a restart', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    final repo = DriftWorkoutRepository(h.db, testClock());
    await h.run(() async {
      final s = await repo.startSession();
      await repo.addExercise(s, 'wger:squat');
    });
    await frames(tester);

    expect(find.bySemanticsLabel(RegExp('^Resume, ')), findsOneWidget, reason: 'Start became Resume');
    expect(find.text('Legs'), findsOneWidget, reason: 'untitled workouts are named after what was trained');
    await tap(tester, find.text('Resume'));
    expect(find.text('Squat'), findsOneWidget);
  });

  testWidgets('last time shows as ghost values and one tap accepts them', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    final clock = h.container.read(clockProvider) as FakeClock;
    final repo = DriftWorkoutRepository(h.db, clock);
    final now = await h.run(() async {
      final old = await repo.startSession();
      await repo.addExercise(old, 'wger:squat');
      final set = (await repo.getSession(old))!.exercises.single.sets.single.id;
      await repo.completeSet(set, patch: const SetPatchFixture().patch);
      await repo.finishSession(old);
      clock.advance(const Duration(days: 3));
      final s = await repo.startSession();
      await repo.addExercise(s, 'wger:squat');
      return s;
    });
    await frames(tester);
    await tap(tester, find.text('Resume'));

    expect(find.text('100 × 5'), findsOneWidget, reason: 'last time column');
    await tap(tester, find.bySemanticsLabel('Complete set'));
    final today = (await h.run(() => repo.getSession(now)))!.exercises.single.sets.single;
    expect(today.completed, isTrue);
    expect(today.load!.value, 100);
    expect(today.reps, 5);
  });
}
