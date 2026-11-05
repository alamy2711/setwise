import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/database/app_database.dart';
import 'package:setwise/core/time/clock.dart';
import 'package:setwise/features/workout/data/drift_workout_repository.dart';

import '../../helpers/app.dart';
import '../../helpers/db.dart';

void main() {
  late AppDatabase db;
  late FakeClock clock;

  setUp(() async {
    clock = testClock();
    db = await seededDb(clock: clock);
  });
  tearDown(() => db.close());

  Future<void> typeOnPad(WidgetTester tester, String digits) async {
    for (final d in digits.split('')) {
      await tester.tap(find.text(d).last);
      await tester.pump();
    }
    await tester.tap(find.text('Done').last);
    await settle(tester);
  }

  testWidgets('start, add an exercise, log a set, rest, finish, see it in history', (tester) async {
    await pumpApp(tester, db, clock: clock);

    await tester.tap(find.text('Start workout'));
    await settle(tester);
    expect(find.text('Add your first exercise'), findsOneWidget);

    await tester.tap(find.text('Add exercise').last);
    await settle(tester);
    await tester.enterText(find.byType(EditableText).last, 'bench');
    await settle(tester);
    await tester.tap(find.text('Bench press').last);
    await settle(tester);
    expect(find.text('Bench press'), findsOneWidget);
    expect(find.text('No history yet'), findsOneWidget);

    // Load column ("–" until entered), then reps.
    await tester.tap(find.text('–').first);
    await settle(tester);
    await typeOnPad(tester, '60');
    await tester.tap(find.text('–').first);
    await settle(tester);
    await typeOnPad(tester, '8');
    expect(find.text('60'), findsOneWidget);
    expect(find.text('8'), findsWidgets);

    await tester.tap(find.bySemanticsLabel('Complete set'));
    await settle(tester);
    expect(find.text('Rest'), findsOneWidget, reason: 'auto-start rest is on by default');

    // Everything is already on disk before finishing (D7).
    final active = (await DriftWorkoutRepository(db, clock).getActive())!;
    expect(active.completedSets, 1);
    expect(active.restTimerEndsAt, clock.now().add(const Duration(seconds: 90)));

    clock.advance(const Duration(minutes: 40));
    await tester.tap(find.text('Finish'));
    await settle(tester);
    await tester.tap(find.text('Finish').last);
    await settle(tester, 20);

    // Lands on the finished workout, opened from History.
    expect(find.text('Chest'), findsWidgets);
    expect(find.textContaining('1 set'), findsWidgets);
    final history = await DriftWorkoutRepository(db, clock).watchHistory().first;
    expect(history.single.volumeKg, 480);
  });

  testWidgets('a workout in progress is offered for resume after a restart', (tester) async {
    final repo = DriftWorkoutRepository(db, clock);
    final s = await repo.startSession();
    await repo.addExercise(s, 'wger:squat');

    await pumpApp(tester, db, clock: clock);
    expect(find.text('Workout in progress'), findsOneWidget);
    expect(find.text('Legs'), findsOneWidget, reason: 'untitled workouts are named after what was trained');
    await tester.tap(find.text('Resume'));
    await settle(tester);
    expect(find.text('Squat'), findsOneWidget);
  });

  testWidgets('last time shows as ghost values and one tap accepts them', (tester) async {
    final repo = DriftWorkoutRepository(db, clock);
    final old = await repo.startSession();
    await repo.addExercise(old, 'wger:squat');
    final set = (await repo.getSession(old))!.exercises.single.sets.single.id;
    await repo.completeSet(set, patch: const SetPatchFixture().patch);
    await repo.finishSession(old);
    clock.advance(const Duration(days: 3));

    final now = await repo.startSession();
    await repo.addExercise(now, 'wger:squat');
    await pumpApp(tester, db, clock: clock);
    await tester.tap(find.text('Resume'));
    await settle(tester);

    expect(find.text('100 × 5'), findsOneWidget, reason: 'last time column');
    await tester.tap(find.bySemanticsLabel('Complete set'));
    await settle(tester);
    final today = (await repo.getSession(now))!.exercises.single.sets.single;
    expect(today.completed, isTrue);
    expect(today.load!.value, 100);
    expect(today.reps, 5);
  });
}
