import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/app/providers.dart';
import 'package:setwise/app/router.dart';
import 'package:setwise/core/database/app_database.dart' show ExerciseRow;
import 'package:setwise/core/design_system/components/library_tiles.dart';
import 'package:setwise/core/design_system/design_system.dart';
import 'package:setwise/features/equipment/domain/equipment.dart';
import 'package:setwise/features/exercises/domain/exercise.dart';
import 'package:setwise/features/exercises/domain/tracking_type.dart';
import 'package:setwise/core/units/load.dart';
import 'package:setwise/features/workout/domain/workout.dart';

import '../../library/library_harness.dart';

void main() {
  /// The custom exercise named [name] and its muscles by role, read from the tables.
  Future<(ExerciseRow, Map<String, String>)> customNamed(LibraryHarness h, String name) async {
    final e = (await h.run(() => h.db.select(h.db.exercises).get())).where((e) => e.name == name).single;
    final muscles = await h.run(() => h.db.select(h.db.exerciseMuscles).get());
    return (e, {for (final m in muscles) if (m.exerciseId == e.id) m.muscleId: m.role});
  }

  /// The exercise page's own scrollable (the variations scroll sideways inside it).
  final page = find.byType(Scrollable).first;

  group('exercise form', () {
    testWidgets('validates, creates a custom exercise by tapping, and the library finds it', (tester) async {
      final h = await LibraryHarness.pump(tester);
      await h.tap(find.byTooltip('New exercise'));
      await h.tap(find.widgetWithText(SwButton, 'Save'));
      expect(find.text('Give the exercise a name.'), findsOneWidget);
      expect(find.text('Choose a category.'), findsOneWidget);

      await tester.enterText(fieldLabeled('Name'), 'Cable row zz');
      // Main muscle, then switch the figure to "also works" for a secondary one.
      await h.tapMuscle('Lats');
      await h.tap(find.text('Also works'));
      await h.tapMuscle('Triceps');
      await h.tap(find.widgetWithText(SwIconTile, 'Cable'));
      await h.tap(find.widgetWithText(SwVisualChip, 'Back').last);
      await h.tap(find.widgetWithText(SwPressable, 'Reps only'));
      await h.tap(find.text('More details'));
      await tester.enterText(fieldLabeled('Other names'), 'Low row, seated cable row');
      await h.tap(find.widgetWithText(SwButton, 'Save'));

      final (created, muscles) = await customNamed(h, 'Cable row zz');
      expect(created.categoryId, 'back');
      expect(created.equipmentKindId, 'cable');
      expect(created.trackingType, 'reps_only');
      expect(muscles, {'lats': 'primary', 'triceps': 'secondary'});

      // Saving opens the new exercise.
      expect(find.text('Cable row zz'), findsOneWidget);
      expect(find.text('Lats'), findsOneWidget);
      expect(find.text('Triceps'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Low row, seated cable row'), 300, scrollable: page);

      await tester.scrollUntilVisible(find.byTooltip('Back'), -300, scrollable: page);
      await h.tap(find.byTooltip('Back'));
      await tester.enterText(find.byType(TextField).first, 'low row');
      await h.settle();
      expect(find.text('1 exercise'), findsOneWidget);
      expect(find.text('Cable row zz'), findsOneWidget);
      expect(find.text('Your exercise'), findsOneWidget);
      await h.dispose();
    });

    testWidgets('a muscle is either main or also worked, never both', (tester) async {
      final h = await LibraryHarness.pump(tester);
      unawaited(h.router.push(Routes.exerciseNew));
      await h.settle();
      await h.tapMuscle('Chest');
      await h.tap(find.text('Also works'));
      await h.tapMuscle('Chest');
      await tester.enterText(fieldLabeled('Name'), 'Squeeze press');
      await h.tap(find.widgetWithText(SwVisualChip, 'Chest').last);
      await h.tap(find.widgetWithText(SwButton, 'Save'));
      final (_, muscles) = await customNamed(h, 'Squeeze press');
      expect(muscles, {'chest': 'secondary'});
      await h.dispose();
    });

    testWidgets('editing a bundled exercise stores a rename and leaves dataset fields alone', (tester) async {
      final h = await LibraryHarness.pump(tester);
      unawaited(h.router.push(Routes.exerciseEditPath('wger:bench')));
      await h.settle();
      expect(find.textContaining('comes with Setwise'), findsOneWidget);
      expect(find.text('From the library: Flat bench'), findsOneWidget);

      // Dataset fields can't be changed: tapping the figure or another type does nothing.
      await h.tapMuscle('Lats');
      await h.tap(find.widgetWithText(SwIconTile, 'Cable'));

      await tester.enterText(fieldLabeled('Name'), 'Bench, rack 3');
      await h.tap(find.widgetWithText(SwButton, 'Save'));

      final e = (await h.run(() => h.container.read(exerciseRepositoryProvider).getExercise('wger:bench')))!;
      expect(e.customName, 'Bench, rack 3');
      expect(e.name, 'Bench press');
      expect(e.equipmentKindId, 'barbell');
      final detail = (await h.run(() => h.container.read(exerciseRepositoryProvider).watchDetail('wger:bench').first))!;
      expect(detail.userAliases, isEmpty, reason: 'dataset aliases are not copied into user aliases');
      expect(detail.muscles, {'chest': MuscleRole.primary, 'triceps': MuscleRole.secondary});
      await h.dispose();
    });
  });

  group('exercise detail', () {
    testWidgets('shows what it works and needs, and favourite and pin toggles persist', (tester) async {
      final h = await LibraryHarness.pump(tester, location: Routes.exercisePath('wger:bench'));
      expect(find.text('Bench press'), findsOneWidget);
      expect(find.text('Barbell'), findsOneWidget);
      expect(find.text('Chest'), findsOneWidget);
      expect(find.text('Triceps'), findsOneWidget);
      expect(find.byType(SwBodyMap), findsWidgets);
      expect(find.text('Step one.'), findsNothing, reason: 'instructions start folded');
      final attribution = find.text('Exercise data: wger.de · CC-BY-SA 4 · wger.de');
      await tester.scrollUntilVisible(attribution, 300, scrollable: page);
      await h.tap(find.text('How to do it'));
      expect(find.text('Step one.'), findsOneWidget);
      await tester.scrollUntilVisible(find.byTooltip('Favourite'), -300, scrollable: page);

      await h.tap(find.byTooltip('Favourite'));
      await h.tap(find.byTooltip('Pin'));
      // Read the tables directly: a second watcher of a query the screen already watches can wait
      // forever for its first event under fake async.
      expect((await h.run(() => h.db.select(h.db.exerciseFavorites).get())).map((r) => r.exerciseId), ['wger:bench']);
      expect((await h.run(() => h.db.select(h.db.exercisePins).get())).map((r) => r.exerciseId), ['wger:bench']);

      await h.tap(find.byTooltip('Favourite'));
      expect(await h.run(() => h.db.select(h.db.exerciseFavorites).get()), isEmpty);
      await h.dispose();
    });

    testWidgets('starts a workout with the exercise, then adds to the one in progress', (tester) async {
      final h = await LibraryHarness.pump(tester, location: Routes.exercisePath('wger:squat'));
      await h.tap(find.widgetWithText(SwButton, 'Start workout'));
      expect(h.router.state.uri.path, Routes.workout);
      final sessions = await h.run(() => h.db.select(h.db.workoutSessions).get());
      expect(sessions.single.status, 'active');
      expect((await h.run(() => h.db.select(h.db.sessionExercises).get())).map((e) => e.exerciseId), ['wger:squat']);

      unawaited(h.router.push(Routes.exercisePath('wger:bench')));
      await h.settle();
      await h.tap(find.widgetWithText(SwButton, 'Add to workout'));
      expect(find.text('Added to your workout'), findsOneWidget);
      expect((await h.run(() => h.db.select(h.db.workoutSessions).get())).length, 1, reason: 'never two at once');
      expect(
        (await h.run(() => h.db.select(h.db.sessionExercises).get())).map((e) => e.exerciseId),
        ['wger:squat', 'wger:bench'],
      );
      await h.dispose();
    });

    testWidgets('shows last time and the best set as figures once it has history', (tester) async {
      final h = await LibraryHarness.pump(tester, location: Routes.exercisePath('wger:bench'));
      expect(find.text('Best'), findsNothing);
      final workouts = h.container.read(workoutRepositoryProvider);
      for (final (kg, reps) in [(100.0, 5), (90.0, 8)]) {
        await h.run(() async {
          final s = await workouts.startSession();
          await workouts.addExercise(s, 'wger:bench');
          final set = (await workouts.getSession(s))!.exercises.single.sets.single;
          await workouts.completeSet(set.id, patch: SetPatch(load: Load(kg, LoadUnit.kg), reps: reps));
          await workouts.finishSession(s);
        });
      }
      await h.settle();
      expect(find.text('Last'), findsOneWidget);
      expect(find.text('90 kg × 8'), findsOneWidget);
      expect(find.text('Best'), findsOneWidget);
      expect(find.text('100 kg × 5'), findsOneWidget);
      await h.tap(find.text('100 kg × 5'));
      expect(h.router.state.uri.path, Routes.exerciseProgressPath('wger:bench'));
      await h.dispose();
    });

    testWidgets('shows variations both ways and navigates between them', (tester) async {
      final h = await LibraryHarness.pump(tester, location: Routes.exercisePath('wger:incline'));
      await tester.scrollUntilVisible(find.text('Variation of'), 300, scrollable: page);
      await h.tap(find.text('Bench press'));
      await tester.scrollUntilVisible(find.text('Variations'), 300, scrollable: page);
      expect(find.text('Incline bench press'), findsOneWidget);
      await h.dispose();
    });

    testWidgets('creating a machine from an exercise links it with its setup note', (tester) async {
      final h = await LibraryHarness.pump(tester, location: Routes.exercisePath('wger:chestpress'));
      await h.tap(find.widgetWithText(SwButton, 'New machine'));
      expect(find.text('New equipment'), findsOneWidget);

      await tester.enterText(fieldLabeled('Name'), 'Chest press A');
      await tester.enterText(fieldLabeled('Setup note for Chest press'), 'Seat 4, handles 2nd notch');
      await h.tap(find.widgetWithText(SwButton, 'Save'));

      expect(find.text('Chest press A'), findsOneWidget);
      expect(find.text('Seat 4, handles 2nd notch'), findsOneWidget);
      final link = (await h.run(() => h.db.select(h.db.exerciseEquipment).get())).single;
      expect(link.exerciseId, 'wger:chestpress');
      expect(link.setupNotes, 'Seat 4, handles 2nd notch');
      final machine = (await h.run(() => h.db.select(h.db.equipment).get())).single;
      expect(machine.equipmentKindId, 'machine', reason: "prefilled from the exercise's equipment type");
      await h.dispose();
    });

    testWidgets('links an existing machine, edits its note, and unlinks with undo', (tester) async {
      final h = await LibraryHarness.pump(tester, location: Routes.exercisePath('wger:fly'));
      final repo = h.container.read(equipmentRepositoryProvider);
      await h.run(() => repo.createEquipment(const EquipmentDraft(name: 'Pec deck B', equipmentKindId: 'machine')));
      await h.settle();

      await h.tap(find.text('Link a machine'));
      await h.tap(find.widgetWithText(SwListRow, 'Pec deck B'));
      expect(find.widgetWithText(SwListRow, 'Pec deck B'), findsOneWidget);

      await h.tap(find.widgetWithText(SwListRow, 'Pec deck B'));
      await tester.enterText(fieldLabeled('Setup note'), 'Arms at chest height');
      await h.tap(find.widgetWithText(SwButton, 'Save'));
      expect(find.text('Arms at chest height'), findsOneWidget);

      await h.tap(find.widgetWithText(SwListRow, 'Pec deck B'));
      await h.tap(find.widgetWithText(SwButton, 'Unlink'));
      expect(find.text('Machine unlinked'), findsOneWidget);
      expect(find.text('Arms at chest height'), findsNothing);
      await h.tap(find.text('Undo'));
      expect(find.text('Arms at chest height'), findsOneWidget);
      await h.dispose();
    });

    testWidgets('a custom exercise with workout history offers archive instead of delete', (tester) async {
      final h = await LibraryHarness.pump(tester);
      final exercises = h.container.read(exerciseRepositoryProvider);
      final workouts = h.container.read(workoutRepositoryProvider);
      final id = await h.run(() => exercises.createCustom(const ExerciseDraft(
            name: 'Landmine press',
            categoryId: 'chest',
            equipmentKindId: 'barbell',
            trackingType: TrackingType.weightReps,
          )));
      await h.run(() async {
        final s = await workouts.startSession();
        await workouts.addExercise(s, id);
      });
      unawaited(h.router.push(Routes.exercisePath(id)));
      await h.settle();

      await h.tap(find.byTooltip('More options'));
      await h.tap(find.widgetWithText(SwListRow, 'Delete'));
      await h.tap(find.widgetWithText(SwButton, 'Delete'));
      expect(find.text('This exercise has workout history'), findsOneWidget);
      await h.tap(find.widgetWithText(SwButton, 'Archive'));

      expect((await h.run(() => exercises.getExercise(id)))!.archived, isTrue);
      expect(find.textContaining('Archived. It'), findsOneWidget);
      await h.dispose();
    });

    testWidgets('an unused custom exercise is deleted and the screen closes', (tester) async {
      final h = await LibraryHarness.pump(tester);
      final exercises = h.container.read(exerciseRepositoryProvider);
      final id = await h.run(() => exercises.createCustom(const ExerciseDraft(
            name: 'Typo exercise',
            categoryId: 'legs',
            equipmentKindId: null,
            trackingType: TrackingType.repsOnly,
          )));
      unawaited(h.router.push(Routes.exercisePath(id)));
      await h.settle();
      await h.tap(find.byTooltip('More options'));
      await h.tap(find.widgetWithText(SwListRow, 'Delete'));
      await h.tap(find.widgetWithText(SwButton, 'Delete'));
      expect(await h.run(() => exercises.getExercise(id)), isNull);
      expect(find.text('Library'), findsWidgets);
      await h.dispose();
    });
  });
}
