import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/app/providers.dart';
import 'package:setwise/app/router.dart';
import 'package:setwise/core/time/clock.dart';
import 'package:setwise/core/units/load.dart';
import 'package:setwise/features/history/presentation/history_screen.dart';
import 'package:setwise/features/train/data/drift_glance_repository.dart';
import 'package:setwise/features/train/domain/glance.dart';
import 'package:setwise/features/workout/domain/workout.dart';

import '../library/library_harness.dart';

void main() {
  group('muscle sets', () {
    test('primary counts each set, secondary half, and muscle-less exercises use their category', () {
      final sets = muscleSets(
        [
          const WorkedExercise(
            exerciseId: 'b',
            categoryId: 'chest',
            sets: 4,
            primary: {'chest'},
            secondary: {'triceps'},
          ),
          const WorkedExercise(exerciseId: 'c', categoryId: 'legs', sets: 3),
          const WorkedExercise(exerciseId: 'd', categoryId: 'chest', sets: 0, primary: {'shoulders'}),
        ],
        fallback: {
          'legs': {'quadriceps', 'glutes'},
        },
      );
      expect(sets, {'chest': 4, 'triceps': 2, 'quadriceps': 3, 'glutes': 3});
      final heat = muscleHeat(sets);
      expect(heat['chest'], closeTo(4 / 6, 1e-9));
      expect(heat['triceps'], closeTo(2 / 6, 1e-9));
      expect(muscleHeat({'x': 20}), {'x': 1.0});
    });

    test('weeks group newest first and are titled relative to now', () {

      SessionSummary at(DateTime d) => SessionSummary(
            id: '$d',
            title: null,
            startedAt: d,
            endedAt: d.add(const Duration(hours: 1)),
            utcOffsetMinutes: d.timeZoneOffset.inMinutes,
            exerciseNames: const [],
            completedSets: 3,
            volumeKg: 0,
          );
      final weeks = groupByWeek([
        at(DateTime(2026, 3, 4, 18)),
        at(DateTime(2026, 3, 2, 18)),
        at(DateTime(2026, 2, 26, 18)),
        at(DateTime(2026, 2, 10, 18)),
      ]);
      expect([for (final w in weeks) w.sessions.length], [2, 1, 1]);
      expect(weeks.first.start, DateTime(2026, 3, 2));
    });
  });

  testWidgets('the glance queries: a workout\'s worked exercises and every template\'s plan', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    final w = h.container.read(workoutRepositoryProvider);
    final t = h.container.read(templateRepositoryProvider);
    final repo = DriftGlanceRepository(h.db);
    final sessionId = await h.run(() async {
      final s = await w.startSession();
      final bench = await w.addExercise(s, 'wger:bench');
      await w.addExercise(s, 'wger:squat');
      final first = (await w.getSession(s))!.exercises.first.sets.single.id;
      await w.completeSet(first, patch: const SetPatch(load: Load(60, LoadUnit.kg), reps: 8));
      final warm = await w.addSet(bench, type: SetType.warmup);
      await w.completeSet(warm, patch: const SetPatch(load: Load(20, LoadUnit.kg), reps: 10));
      final second = await w.addSet(bench);
      await w.completeSet(second, patch: const SetPatch(load: Load(60, LoadUnit.kg), reps: 8));
      return s;
    });
    final worked = await h.run(() => repo.sessionExercises(sessionId));
    expect(worked.single.exerciseId, 'wger:bench', reason: 'no completed sets of squat; warm-ups left out');
    expect(worked.single.sets, 2);
    expect(worked.single.primary, {'chest'});
    expect(worked.single.secondary, {'triceps'});

    final templateId = await h.run(() async {
      final id = await t.createTemplate(name: 'Push');
      await t.addExercise(id, 'wger:bench', sets: 4);
      await t.addExercise(id, 'wger:crepe');
      return id;
    });
    final plans = await h.run(() => repo.watchTemplateExercises().first);
    expect([for (final e in plans[templateId]!) (e.exerciseId, e.sets)], [('wger:bench', 4), ('wger:crepe', 3)]);
    expect(plans[templateId]![1].primary, isEmpty);
    await h.dispose();
  });

  testWidgets('Train shows the week, History the month; a trained day opens its workout', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    final clock = h.container.read(clockProvider) as FakeClock;
    final w = h.container.read(workoutRepositoryProvider);
    final now = clock.now();
    final id = await h.run(() async {
      clock.current = DateTime(2026, 3, 2, 7);
      final s = await w.startSession(title: 'Morning push');
      await w.addExercise(s, 'wger:bench');
      final set = (await w.getSession(s))!.exercises.single.sets.single.id;
      await w.completeSet(set, patch: const SetPatch(load: Load(80, LoadUnit.kg), reps: 5));
      clock.current = DateTime(2026, 3, 2, 7, 45);
      await w.finishSession(s);
      clock.current = now;
      return s;
    });
    await h.settle();
    expect(find.bySemanticsLabel(RegExp(r'^This week, 1 workout')), findsOneWidget);
    expect(find.text('Morning push'), findsOneWidget, reason: 'the recent workouts list');

    h.router.go(Routes.history);
    await h.settle();
    expect(find.text('March 2026'), findsOneWidget);
    expect(find.text('Morning push'), findsOneWidget);
    expect(find.text('45 min'), findsOneWidget);
    await h.tap(find.bySemanticsLabel('Monday 2 March, 1 workout'));
    expect(h.router.routerDelegate.currentConfiguration.last.matchedLocation, Routes.sessionPath(id));
    await h.dispose();
  });

  testWidgets('template targets step with + and −, starting from a usual value', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    final t = h.container.read(templateRepositoryProvider);
    final id = await h.run(() async {
      final id = await t.createTemplate(name: 'Legs');
      await t.addExercise(id, 'wger:pullup', sets: 2);
      return id;
    });
    unawaited(h.router.push(Routes.templatePath(id)));
    await h.settle();
    final plus = find.bySemanticsLabel('Increase');
    expect(plus, findsNWidgets(2), reason: 'bodyweight reps: one stepper per set');
    await h.tap(plus.first);
    await h.tap(plus.first);
    await h.tap(plus.last);
    final sets = (await h.run(() => t.getTemplate(id)))!.exercises.single.sets;
    expect([for (final s in sets) s.targetReps], [9, 9], reason: 'empty targets start from the set above, else 8');
    expect(find.text('9'), findsNWidgets(2));
    await h.dispose();
  });
}
