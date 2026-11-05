import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/app/providers.dart';
import 'package:setwise/app/router.dart';
import 'package:setwise/core/design_system/design_system.dart';
import 'package:setwise/features/equipment/domain/equipment.dart';
import 'package:setwise/features/exercises/domain/exercise.dart';
import 'package:setwise/features/exercises/domain/tracking_type.dart';

import '../../library/library_harness.dart';

void main() {
  group('exercise form', () {
    testWidgets('validates, creates a custom exercise, and the library finds it', (tester) async {
      final h = await LibraryHarness.pump(tester);
      await h.tap(find.byTooltip('New exercise'));
      await h.tap(find.widgetWithText(SwButton, 'Save'));
      expect(find.text('Give the exercise a name.'), findsOneWidget);
      expect(find.text('Choose a category.'), findsOneWidget);

      await tester.enterText(fieldLabeled('Name'), 'Cable row zz');
      await h.tap(find.widgetWithText(SwChip, 'Back').last);
      await h.tap(find.widgetWithText(SwChip, 'Lats').first);
      await tester.enterText(fieldLabeled('Other names'), 'Low row, seated cable row');
      await h.tap(find.widgetWithText(SwButton, 'Save'));

      // Saving opens the new exercise.
      expect(find.text('Cable row zz'), findsOneWidget);
      expect(find.text('Lats'), findsOneWidget);
      expect(find.text('Low row, seated cable row'), findsOneWidget);

      await h.tap(find.byTooltip('Back'));
      await tester.enterText(find.byType(TextField).first, 'low row');
      await h.settle();
      expect(find.text('1 exercise'), findsOneWidget);
      expect(find.text('Cable row zz'), findsOneWidget);
      expect(find.text('Back · Your exercise'), findsOneWidget);
      await h.dispose();
    });

    testWidgets('editing a bundled exercise stores a rename and leaves dataset fields alone', (tester) async {
      final h = await LibraryHarness.pump(tester);
      unawaited(h.router.push(Routes.exerciseEditPath('wger:bench')));
      await h.settle();
      expect(find.textContaining('comes with Setwise'), findsOneWidget);
      expect(find.text('From the library: Flat bench'), findsOneWidget);

      await tester.enterText(fieldLabeled('Name'), 'Bench, rack 3');
      await h.tap(find.widgetWithText(SwButton, 'Save'));

      final e = (await h.run(() => h.container.read(exerciseRepositoryProvider).getExercise('wger:bench')))!;
      expect(e.customName, 'Bench, rack 3');
      expect(e.name, 'Bench press');
      final detail = (await h.run(() => h.container.read(exerciseRepositoryProvider).watchDetail('wger:bench').first))!;
      expect(detail.userAliases, isEmpty, reason: 'dataset aliases are not copied into user aliases');
      await h.dispose();
    });
  });

  group('exercise detail', () {
    testWidgets('favourite and pin toggles persist', (tester) async {
      final h = await LibraryHarness.pump(tester, location: Routes.exercisePath('wger:bench'));
      expect(find.text('Bench press'), findsOneWidget);
      expect(find.text('Chest · Barbell · Weight and reps'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Exercise data: wger.de · CC-BY-SA 4 · wger.de'), 300);
      await tester.scrollUntilVisible(find.widgetWithText(SwChip, 'Favourite'), -300);

      await h.tap(find.widgetWithText(SwChip, 'Favourite'));
      await h.tap(find.widgetWithText(SwChip, 'Pinned'));
      // Read the tables directly: a second watcher of a query the screen already watches can wait
      // forever for its first event under fake async.
      expect((await h.run(() => h.db.select(h.db.exerciseFavorites).get())).map((r) => r.exerciseId), ['wger:bench']);
      expect((await h.run(() => h.db.select(h.db.exercisePins).get())).map((r) => r.exerciseId), ['wger:bench']);

      await h.tap(find.widgetWithText(SwChip, 'Favourite'));
      expect(await h.run(() => h.db.select(h.db.exerciseFavorites).get()), isEmpty);
      await h.dispose();
    });

    testWidgets('shows variations both ways and navigates between them', (tester) async {
      final h = await LibraryHarness.pump(tester, location: Routes.exercisePath('wger:incline'));
      expect(find.text('Variation of'), findsOneWidget);
      await h.tap(find.text('Bench press'));
      expect(find.text('Variations'), findsOneWidget);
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
