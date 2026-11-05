import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/app/router.dart';
import 'package:setwise/core/design_system/design_system.dart';
import 'package:setwise/core/time/clock.dart';
import 'package:setwise/core/units/load.dart';
import 'package:setwise/features/workout/data/drift_workout_repository.dart';
import 'package:setwise/features/workout/domain/workout.dart';

import '../../helpers/db.dart';
import '../../helpers/pump.dart';
import '../library/library_harness.dart';

void main() {
  /// Pumps frames without waiting to settle: the rest panel and the clock tick.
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

  Finder rest() => find.bySemanticsLabel(RegExp(r'^Rest \d'));

  testWidgets('start, add an exercise, log a set, rest, finish, see it in history', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    final clock = h.container.read(clockProvider) as FakeClock;
    final repo = DriftWorkoutRepository(h.db, clock);

    await tap(tester, find.text('Start workout'));
    expect(find.text('Add exercise'), findsOneWidget, reason: 'an empty workout offers one big action');

    await tap(tester, find.text('Add exercise'));
    await tester.enterText(find.byType(EditableText).last, 'bench');
    await frames(tester);
    await tap(tester, find.text('Bench press').last);
    expect(find.text('Bench press'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Use last time')), findsNothing, reason: 'no history yet');

    await tap(tester, find.text('–').first); // load
    await typeOnPad(tester, '60');
    await tap(tester, find.text('–').first); // reps
    await typeOnPad(tester, '8');
    expect(find.text('60'), findsOneWidget);
    expect(find.text('8'), findsOneWidget);

    await tap(tester, find.bySemanticsLabel('Complete set'));
    expect(rest(), findsOneWidget, reason: 'auto-start rest is on by default');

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

    expect(find.text('100 × 5'), findsOneWidget, reason: "last time's set, beside the set label");
    expect(find.text('100'), findsOneWidget, reason: 'suggested as the big value');
    await tap(tester, find.bySemanticsLabel('Complete set'));
    final today = (await h.run(() => repo.getSession(now)))!.exercises.single.sets.single;
    expect(today.completed, isTrue);
    expect(today.load!.value, 100);
    expect(today.reps, 5);
  });

  testWidgets('the ghost chip copies last time without ticking; steppers use the increment', (tester) async {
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
    h.router.go(Routes.workout);
    await frames(tester);

    Future<WorkoutSet> set() async => (await h.run(() => repo.getSession(now)))!.exercises.single.sets.single;

    await tap(tester, find.bySemanticsLabel(RegExp('^Use last time')));
    expect((await set()).load, const Load(100, LoadUnit.kg));
    expect((await set()).completed, isFalse);

    // Weight first, then reps: each + is one machine step, written at once (D7).
    await tap(tester, findSwIcon(SwIcons.plus).first);
    await tap(tester, findSwIcon(SwIcons.minus).at(1));
    final s = await set();
    expect(s.load, const Load(102.5, LoadUnit.kg));
    expect(s.reps, 4);
    expect(find.text('102.5'), findsOneWidget);
    expect(find.text('+2.5'), findsOneWidget, reason: 'the change from last time');
    await h.dispose();
  });

  testWidgets('sets tick in turn, rest moves by 15 s and skips', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    final clock = h.container.read(clockProvider) as FakeClock;
    final repo = DriftWorkoutRepository(h.db, clock);
    final id = await h.run(() async {
      final s = await repo.startSession();
      final e = await repo.addExercise(s, 'wger:bench');
      await repo.addSet(e);
      final sets = (await repo.getSession(s))!.exercises.single.sets;
      for (final x in sets) {
        await repo.updateSet(x.id, const SetPatch(load: Load(60, LoadUnit.kg), reps: 8));
      }
      return s;
    });
    h.router.go(Routes.workout);
    await frames(tester);

    await tap(tester, find.bySemanticsLabel('Complete set'));
    expect(find.text('Set 2'), findsOneWidget, reason: 'moves on to the next set');
    expect(rest(), findsOneWidget);

    var session = (await h.run(() => repo.getSession(id)))!;
    final ends = session.restTimerEndsAt!;
    await tap(tester, find.bySemanticsLabel('15 seconds more'));
    session = (await h.run(() => repo.getSession(id)))!;
    expect(session.restTimerEndsAt, ends.add(const Duration(seconds: 15)));
    await tap(tester, find.bySemanticsLabel('Skip'));
    session = (await h.run(() => repo.getSession(id)))!;
    expect(session.restTimerEndsAt, isNull);
    await frames(tester);
    expect(rest(), findsNothing);

    await tap(tester, find.bySemanticsLabel('Complete set'));
    expect(find.text('Finish workout'), findsOneWidget, reason: 'the last exercise is done');
    await h.dispose();
  });

  testWidgets('a deleted set comes back with Undo', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    final repo = DriftWorkoutRepository(h.db, testClock());
    final id = await h.run(() async {
      final s = await repo.startSession();
      final e = await repo.addExercise(s, 'wger:bench');
      await repo.addSet(e);
      return s;
    });
    h.router.go(Routes.workout);
    await frames(tester);

    await tap(tester, find.text('Set 1'));
    await tap(tester, find.text('Delete set'));
    expect((await h.run(() => repo.getSession(id)))!.exercises.single.sets, hasLength(1));
    await tap(tester, find.text('Undo'));
    expect((await h.run(() => repo.getSession(id)))!.exercises.single.sets, hasLength(2));
    await h.dispose();
  });

  testWidgets('one exercise at a time: arrows, the list sheet, and the right fields per type', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    final repo = DriftWorkoutRepository(h.db, testClock());
    await h.run(() async {
      final s = await repo.startSession();
      await repo.addExercise(s, 'wger:bench');
      await repo.addExercise(s, 'wger:pullup');
      await repo.addExercise(s, 'wger:squat');
    });
    h.router.go(Routes.workout);
    await frames(tester);

    expect(find.text('Bench press'), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);
    expect(find.bySemanticsLabel('Weight'), findsOneWidget);

    await tap(tester, find.bySemanticsLabel('Next exercise'));
    expect(find.text('Pull-up'), findsOneWidget);
    expect(find.bySemanticsLabel('Weight'), findsNothing, reason: 'bodyweight reps: reps only');
    expect(find.bySemanticsLabel('Reps'), findsOneWidget);

    await tap(tester, find.bySemanticsLabel(RegExp(r'^Pull-up\. Exercise 2 of 3')));
    expect(find.text('Exercises'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Squat\. 0 of 1 sets done')), findsOneWidget);
    await tap(tester, find.bySemanticsLabel(RegExp(r'^Squat\. 0 of 1')));
    expect(find.text('3 / 3'), findsOneWidget);
    expect(find.text('Squat'), findsOneWidget);
    await h.dispose();
  });
}
