import 'dart:async';

import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/app/router.dart';
import 'package:setwise/core/time/clock.dart';
import 'package:setwise/core/units/load.dart';
import 'package:setwise/features/templates/data/drift_template_repository.dart';
import 'package:setwise/features/workout/data/drift_workout_repository.dart';
import 'package:setwise/features/workout/domain/workout.dart';

import '../library/library_harness.dart';

void main() {
  /// Pumps frames without waiting to settle, as the workout screen may have a rest bar ticking.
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

  Future<void> typeName(WidgetTester tester, String name) async {
    await tester.enterText(find.byType(EditableText).last, name);
    await frames(tester);
    await tap(tester, find.text('Save').last);
  }

  ({DriftTemplateRepository templates, DriftWorkoutRepository workouts}) repos(LibraryHarness h) {
    final clock = h.container.read(clockProvider);
    return (templates: DriftTemplateRepository(h.db, clock), workouts: DriftWorkoutRepository(h.db, clock));
  }

  testWidgets('build a template, set a target, start it and see the target in the workout', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.templates);
    expect(find.text('No templates yet'), findsOneWidget);

    await tap(tester, find.text('New template').last);
    await typeName(tester, 'Push');
    expect(find.text('Push'), findsOneWidget);
    expect(find.text('Add the first exercise'), findsOneWidget);

    await tap(tester, find.text('Add exercise'));
    await tester.enterText(find.byType(EditableText).last, 'bench');
    await frames(tester);
    await tap(tester, find.text('Bench press').last);
    expect(find.text('Bench press'), findsOneWidget);
    expect(find.text('–'), findsNWidgets(6), reason: 'three sets, load and reps, no targets yet');

    await tap(tester, find.text('–').first); // load of set 1
    await typeOnPad(tester, '60');
    await tap(tester, find.text('–').first); // reps of set 1
    await typeOnPad(tester, '8');
    expect(find.text('60'), findsOneWidget);
    expect(find.text('–'), findsNWidgets(4));

    final r = repos(h);
    final id = (await h.run(() => h.db.select(h.db.workoutTemplates).get())).single.id;
    final planned = (await h.run(() => r.templates.getTemplate(id)))!.exercises.single.sets;
    expect(planned.first.targetLoad, const Load(60, LoadUnit.kg));
    expect(planned.first.targetReps, 8);

    await tap(tester, find.text('Start workout'));
    expect(find.text('Finish'), findsOneWidget, reason: 'the workout screen is open');
    // Set 1 holds the target, shown as the current set's big values.
    expect(find.text('Set 1'), findsOneWidget);
    expect(find.text('60'), findsOneWidget);
    expect(find.text('8'), findsOneWidget);
    final active = (await h.run(r.workouts.getActive))!;
    expect(active.title, 'Push');
    final sets = active.exercises.single.sets;
    expect(sets.length, 3);
    expect(sets.first.load, const Load(60, LoadUnit.kg));
    expect(sets.first.reps, 8);
    expect(sets.first.completed, isFalse, reason: 'targets are entered, not ticked (D15)');
    expect(sets[1].load, isNull, reason: 'sets without targets start empty');
    await h.dispose();
  });

  testWidgets('save the workout in progress as a template, with its values as targets', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    final r = repos(h);
    await h.run(() async {
      final s = await r.workouts.startSession();
      await r.workouts.addExercise(s, 'wger:bench');
      final set = (await r.workouts.getSession(s))!.exercises.single.sets.first;
      await r.workouts.updateSet(set.id, const SetPatch(load: Load(60, LoadUnit.kg), reps: 8));
    });
    await frames(tester);
    await tap(tester, find.text('Resume'));

    await tap(tester, find.bySemanticsLabel('Workout options'));
    await tap(tester, find.text('Save as template'));
    final field = tester.widget<EditableText>(find.byType(EditableText).last);
    expect(field.controller.text, 'Chest', reason: 'defaults to the generated workout title');
    await tap(tester, find.text("Use today's weights and reps as targets"));
    await tap(tester, find.text('Save').last);
    expect(find.text('Saved as template'), findsOneWidget);

    await tap(tester, find.text('Open'));
    expect(find.text('Chest'), findsOneWidget);
    expect(find.text('Bench press'), findsOneWidget);
    expect(find.text('60'), findsOneWidget);
    expect(find.text('8'), findsOneWidget);
    final rows = await h.run(() => h.db.select(h.db.workoutTemplates).get());
    expect(rows.single.name, 'Chest');
    await h.dispose();
  });

  testWidgets('a finished workout can be saved as a template from its menu', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    final r = repos(h);
    final id = await h.run(() async {
      final s = await r.workouts.startSession(title: 'Leg day');
      await r.workouts.addExercise(s, 'wger:squat');
      final set = (await r.workouts.getSession(s))!.exercises.single.sets.first;
      await r.workouts.completeSet(set.id, patch: const SetPatch(load: Load(100, LoadUnit.kg), reps: 5));
      await r.workouts.finishSession(s);
      return s;
    });
    unawaited(h.router.push(Routes.sessionPath(id)));
    await frames(tester);

    await tap(tester, find.bySemanticsLabel('Workout options'));
    await tap(tester, find.text('Save as template'));
    await tap(tester, find.text('Save').last);
    final templates = await h.run(() => h.db.select(h.db.workoutTemplates).get());
    expect(templates.single.name, 'Leg day');
    final planned = (await h.run(() => r.templates.getTemplate(templates.single.id)))!.exercises.single;
    expect(planned.exerciseName, 'Squat');
    expect(planned.sets.single.hasTargets, isFalse, reason: 'values are copied only on request');
    await h.dispose();
  });

  testWidgets('starting while a workout is in progress offers to resume it and discards nothing', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    final r = repos(h);
    final (templateId, activeId) = await h.run(() async {
      final t = await r.templates.createTemplate(name: 'Push');
      await r.templates.addExercise(t, 'wger:bench');
      final s = await r.workouts.startSession();
      await r.workouts.addExercise(s, 'wger:squat');
      return (t, s);
    });
    unawaited(h.router.push(Routes.templatePath(templateId)));
    await frames(tester);

    await tap(tester, find.text('Start workout'));
    expect(find.text('A workout is in progress'), findsOneWidget);
    await tap(tester, find.text('Resume').last);
    expect(find.text('Squat'), findsOneWidget, reason: 'the workout in progress is open');
    expect(find.text('Bench press'), findsNothing);

    final sessions = await h.run(() => h.db.select(h.db.workoutSessions).get());
    expect(sessions.single.id, activeId);
    expect(sessions.single.templateId, isNull);
    await h.dispose();
  });

  testWidgets('duplicate a template, then delete both; logged workouts are kept', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    final r = repos(h);
    final (templateId, sessionId) = await h.run(() async {
      final t = await r.templates.createTemplate(name: 'Push');
      await r.templates.addExercise(t, 'wger:bench', sets: 2);
      final s = await r.templates.startWorkout(t);
      final set = (await r.workouts.getSession(s))!.exercises.single.sets.first;
      await r.workouts.completeSet(set.id, patch: const SetPatch(load: Load(60, LoadUnit.kg), reps: 8));
      await r.workouts.finishSession(s);
      return (t, s);
    });
    unawaited(h.router.push(Routes.templatePath(templateId)));
    await frames(tester);

    await tap(tester, find.bySemanticsLabel('Template options'));
    await tap(tester, find.text('Duplicate'));
    expect(find.text('Push copy'), findsOneWidget);
    var names = (await h.run(() => h.db.select(h.db.workoutTemplates).get())).map((t) => t.name);
    expect(names, unorderedEquals(['Push', 'Push copy']));

    await tap(tester, find.bySemanticsLabel('Template options'));
    await tap(tester, find.text('Delete template'));
    expect(find.text('Delete Push copy?'), findsOneWidget);
    expect(find.text('Workouts you logged from it are kept as they are.'), findsOneWidget);
    await tap(tester, find.text('Delete').last);
    names = (await h.run(() => h.db.select(h.db.workoutTemplates).get())).map((t) => t.name);
    expect(names, ['Push']);

    unawaited(h.router.push(Routes.templatePath(templateId)));
    await frames(tester);
    await tap(tester, find.bySemanticsLabel('Template options'));
    await tap(tester, find.text('Delete template'));
    await tap(tester, find.text('Delete').last);
    expect(await h.run(() => h.db.select(h.db.workoutTemplates).get()), isEmpty);
    final session = (await h.run(() => r.workouts.getSession(sessionId)))!;
    expect(session.status, SessionStatus.finished);
    expect(session.completedSets, 1);
    await h.dispose();
  });

  testWidgets('the Train tab lists templates and starts one with its play button', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    expect(find.text('Save a workout as a template, or build one'), findsOneWidget);
    await h.tap(find.text('Save a workout as a template, or build one'));
    expect(find.text('No templates yet'), findsOneWidget);
    h.router.pop();
    await h.settle();

    final r = repos(h);
    await h.run(() async {
      final t = await r.templates.createTemplate(name: 'Push');
      await r.templates.addExercise(t, 'wger:bench');
    });
    await frames(tester);
    expect(find.text('Push'), findsOneWidget);
    expect(find.text('1 exercise'), findsOneWidget);

    await tap(tester, find.bySemanticsLabel('Start Push'));
    expect(find.text('Finish'), findsOneWidget);
    expect(find.text('Bench press'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('folders: create, move a template in, reorder, delete and keep its templates', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    final r = repos(h);
    await h.run(() async {
      await r.templates.createTemplate(name: 'Push');
      await r.templates.createTemplate(name: 'Pull');
    });
    unawaited(h.router.push(Routes.templates));
    await frames(tester);

    // Reorder: Pull above Push.
    await tap(tester, find.bySemanticsLabel('Options for Pull'));
    await tap(tester, find.text('Move up'));
    Future<List<String>> order() async => [
          for (final t in await h.run(
              () => (h.db.select(h.db.workoutTemplates)..orderBy([(t) => OrderingTerm(expression: t.sortKey)])).get()))
            t.name,
        ];
    expect(await order(), ['Pull', 'Push']);

    await tap(tester, find.bySemanticsLabel('New folder'));
    await typeName(tester, 'Upper');
    expect(find.text('Upper'), findsOneWidget);
    expect(find.text('No templates in this folder yet.'), findsOneWidget);

    await tap(tester, find.bySemanticsLabel('Options for Push'));
    await tap(tester, find.text('Move to folder'));
    await tap(tester, find.text('Upper').last);
    expect(find.text('No templates in this folder yet.'), findsNothing);
    expect(find.text('No folder'), findsOneWidget, reason: 'Pull is still outside any folder');

    await tap(tester, find.bySemanticsLabel('Options for folder Upper'));
    await tap(tester, find.text('Delete folder'));
    expect(find.text('Its templates are kept. They move out of the folder.'), findsOneWidget);
    await tap(tester, find.text('Delete').last);
    expect(find.text('Upper'), findsNothing);
    final rows = await h.run(() => h.db.select(h.db.workoutTemplates).get());
    expect(rows.map((t) => t.name), unorderedEquals(['Push', 'Pull']));
    expect(rows.every((t) => t.folderId == null), isTrue);
    await h.dispose();
  });
}
