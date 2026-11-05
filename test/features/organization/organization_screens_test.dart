import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/app/providers.dart';
import 'package:setwise/app/router.dart';
import 'package:setwise/core/design_system/design_system.dart';
import 'package:setwise/core/time/clock.dart';
import 'package:setwise/features/exercises/presentation/exercise_row.dart';

import '../../helpers/db.dart';
import '../library/library_harness.dart';

void main() {
  /// The collection's exercise ids in order, read from the table: a second watcher of a query the
  /// screen already watches can wait forever for its first event under fake async.
  Future<List<String>> items(LibraryHarness h) async {
    final rows = await h
        .run(() => (h.db.select(h.db.collectionItems)..orderBy([(t) => OrderingTerm(expression: t.sortKey)])).get());
    return [for (final r in rows) r.exerciseId];
  }

  /// Closes the sheet on top by tapping its barrier.
  Future<void> closeSheet(LibraryHarness h) async {
    await h.tester.tapAt(const Offset(200, 40));
    await h.settle();
  }

  List<String> listedNames(WidgetTester tester) =>
      [for (final r in tester.widgetList<ExerciseRow>(find.byType(ExerciseRow))) r.exercise.displayName];

  /// The exercise page's own scrollable (its variations scroll sideways inside it).
  final page = find.byType(Scrollable).first;

  testWidgets('the collection picker adds several exercises in the order they were ticked', (tester) async {
    final h = await LibraryHarness.pump(tester);
    final id = await h.run(() => h.container.read(organizationRepositoryProvider).createCollection('Pull day'));
    h.router.go(Routes.collectionPath(id));
    await h.settle();
    await h.tap(find.widgetWithText(SwButton, 'Add exercise'));
    await h.tap(find.text('Pull-up').last);
    await h.tap(find.text('Lat pulldown').last);
    await h.tap(find.text('Squat').last);
    await h.tap(find.text('Add 3 exercises'));
    expect(await items(h), ['wger:pullup', 'wger:pulldown', 'wger:squat']);
    expect(listedNames(tester), ['Pull-up', 'Lat pulldown', 'Squat']);

    // Exercises already in the collection aren't offered again.
    await h.tap(find.byTooltip('Add exercise'));
    expect(find.widgetWithText(ExerciseRow, 'Pull-up'), findsOneWidget, reason: 'only the collection row behind');
    await h.dispose();
  });

  testWidgets('create a collection, add, reorder and remove exercises, rename and delete it', (tester) async {
    final h = await LibraryHarness.pump(tester);
    await h.tap(find.text('Collections'));
    expect(find.text('No collections yet'), findsOneWidget);

    await h.tap(find.widgetWithText(SwButton, 'New collection'));
    await tester.enterText(fieldLabeled('Name'), 'City gym machines');
    await h.tap(find.widgetWithText(SwButton, 'Create'));
    expect(find.text('City gym machines'), findsOneWidget, reason: 'creating opens the collection');
    expect(find.text('Nothing in this collection yet'), findsOneWidget);

    await h.tap(find.widgetWithText(SwButton, 'Add exercise'));
    await h.tap(find.text('Bench press').last);
    await h.tap(find.text('Add 1 exercise'));
    await h.tap(find.byTooltip('Add exercise'));
    // A second tap unticks.
    await h.tap(find.text('Pull-up').last);
    await h.tap(find.text('Squat').last);
    expect(find.text('Add 2 exercises'), findsOneWidget);
    await h.tap(find.text('Pull-up').last);
    await h.tap(find.text('Add 1 exercise'));
    expect(await items(h), ['wger:bench', 'wger:squat']);
    expect(find.text('2 exercises'), findsOneWidget);
    expect(listedNames(tester), ['Bench press', 'Squat']);

    await h.tap(find.byTooltip('Options for Squat'));
    expect(find.text('Move down'), findsNothing, reason: 'the last row cannot move down');
    await h.tap(find.text('Move up'));
    expect(await items(h), ['wger:squat', 'wger:bench']);
    expect(listedNames(tester), ['Squat', 'Bench press']);

    // Removing keeps the place for Undo.
    await h.tap(find.byTooltip('Options for Squat'));
    await h.tap(find.text('Remove from collection'));
    expect(find.text('Removed from the collection'), findsOneWidget);
    expect(await items(h), ['wger:bench']);
    await h.tap(find.text('Undo'));
    expect(await items(h), ['wger:squat', 'wger:bench']);

    // Archived exercises stay in the collection but are not listed or counted.
    await h.run(() => h.container.read(exerciseRepositoryProvider).setArchived('wger:squat', archived: true));
    await h.settle();
    expect(listedNames(tester), ['Bench press']);
    expect(find.text('1 exercise'), findsOneWidget);

    await h.tap(find.byTooltip('More options'));
    await h.tap(find.text('Rename collection'));
    await tester.enterText(fieldLabeled('Name'), 'Home gym');
    await h.tap(find.widgetWithText(SwButton, 'Save'));
    expect(find.text('Home gym'), findsOneWidget);

    await h.tap(find.byTooltip('More options'));
    await h.tap(find.text('Delete collection'));
    await h.tap(find.widgetWithText(SwButton, 'Delete'));
    expect(await h.run(() => h.db.select(h.db.collections).get()), isEmpty);
    expect(find.text('No collections yet'), findsOneWidget, reason: 'back on the library');
    await h.dispose();
  });

  testWidgets('the exercise page puts the exercise in collections', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.exercisePath('wger:bench'));
    await h.run(() => h.container.read(organizationRepositoryProvider).createCollection('Push day'));
    await h.settle();
    await tester.scrollUntilVisible(find.text('Add to collection'), 300, scrollable: page);

    await h.tap(find.text('Add to collection'));
    await h.tap(find.widgetWithText(SwSwitchRow, 'Push day'));
    await closeSheet(h);
    expect(find.widgetWithText(SwChip, 'Push day'), findsOneWidget);

    await h.tap(find.text('Add to collection'));
    await h.tap(find.widgetWithText(SwButton, 'New collection'));
    await tester.enterText(fieldLabeled('Name'), 'Chest');
    await h.tap(find.widgetWithText(SwButton, 'Create'));
    expect(find.widgetWithText(SwChip, 'Chest'), findsOneWidget, reason: 'a new collection starts with the exercise');
    expect((await h.run(() => h.db.select(h.db.collectionItems).get())).length, 2);

    await h.tap(find.widgetWithText(SwChip, 'Chest'));
    expect(listedNames(tester), ['Bench press']);
    await h.dispose();
  });

  testWidgets('tag an exercise, filter the library by it, and manage tags', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.exercisePath('wger:bench'));
    await tester.scrollUntilVisible(find.widgetWithText(SwChip, 'Add tag'), 300, scrollable: page);
    await h.tap(find.widgetWithText(SwChip, 'Add tag'));
    expect(find.text('No tags yet. Type the first one below.'), findsOneWidget);
    await tester.enterText(fieldLabeled('New tag'), 'Home gym');
    await h.tap(find.widgetWithText(SwButton, 'Add'));
    expect(tester.widget<SwChip>(find.widgetWithText(SwChip, 'Home gym').last).selected, isTrue);

    // A name that matches an existing tag reuses it.
    await tester.enterText(fieldLabeled('New tag'), 'home GYM');
    await h.tap(find.widgetWithText(SwButton, 'Add'));
    expect((await h.run(() => h.db.select(h.db.tags).get())).length, 1);
    await closeSheet(h);
    expect(find.widgetWithText(SwChip, 'Home gym'), findsOneWidget);

    await h.run(() async {
      final org = h.container.read(organizationRepositoryProvider);
      final rehab = await org.createTag('Rehab');
      await org.setTagged('wger:squat', rehab, tagged: true);
    });
    h.router.go(Routes.library);
    await h.settle();
    await h.tap(find.byTooltip('Filters'));
    await h.tap(find.widgetWithText(SwChip, 'Home gym'));
    await h.tap(find.text('Show 1 exercise'));
    expect(find.byTooltip('Filters, 1 on'), findsOneWidget);
    expect(find.text('1 exercise'), findsOneWidget);
    expect(listedNames(tester), ['Bench press']);

    await h.tap(find.byTooltip('Filters, 1 on'));
    await h.tap(find.text('Manage tags'));
    expect(find.text('Tags'), findsOneWidget);
    expect(find.text('1 exercise'), findsNWidgets(2));

    await h.tap(find.text('Home gym'));
    await h.tap(find.text('Rename tag'));
    await tester.enterText(fieldLabeled('Name'), 'rehab');
    await h.tap(find.widgetWithText(SwButton, 'Save'));
    expect(find.text('Another tag already has this name.'), findsOneWidget);
    await tester.enterText(fieldLabeled('Name'), 'City gym');
    await h.tap(find.widgetWithText(SwButton, 'Save'));
    expect(find.widgetWithText(SwListRow, 'City gym'), findsOneWidget);

    await h.tap(find.text('Rehab'));
    await h.tap(find.text('Delete tag'));
    expect(find.text('Delete “Rehab”?'), findsOneWidget);
    await h.tap(find.widgetWithText(SwButton, 'Delete'));
    expect(find.widgetWithText(SwListRow, 'Rehab'), findsNothing);
    expect((await h.run(() => h.db.select(h.db.tags).get())).map((t) => t.name), ['City gym']);

    // Deleting a tag the library filters by drops it from the filter.
    await h.run(() async {
      final org = h.container.read(organizationRepositoryProvider);
      await org.deleteTag((await h.db.select(h.db.tags).getSingle()).id);
    });
    await h.tap(find.byTooltip('Back'));
    expect(find.byTooltip('Filters'), findsOneWidget);
    expect(find.text('8 exercises'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('the library sort is stored and applies only without search text', (tester) async {
    final h = await LibraryHarness.pump(tester);
    final workouts = h.container.read(workoutRepositoryProvider);
    final clock = h.container.read(clockProvider) as FakeClock;
    Future<void> workout(List<String> exerciseIds) => h.run(() async {
          final s = await workouts.startSession();
          for (final id in exerciseIds) {
            await workouts.addExercise(s, id);
          }
          // Finishing drops entries without a ticked set.
          for (final e in (await workouts.getSession(s))!.exercises) {
            await workouts.completeSet(e.sets.single.id, patch: const SetPatchFixture().patch);
          }
          await workouts.finishSession(s);
          clock.advance(const Duration(days: 1));
        });
    await workout(['wger:squat', 'wger:pullup']);
    await workout(['wger:squat']);
    await workout(['wger:pullup']);
    await h.settle();
    expect(listedNames(tester).take(2), ['Bench press', 'Chest press']);

    await h.tap(find.text('Name'));
    await h.tap(find.text('Recently used'));
    final stored = await h.run(() => h.container.read(settingsRepositoryProvider).get());
    expect(stored.librarySort.dbValue, 'recent');
    expect(find.text('Recent'), findsOneWidget, reason: 'the button shows the order');
    expect(listedNames(tester).take(3), ['Pull-up', 'Squat', 'Bench press']);

    await h.tap(find.text('Recent'));
    await h.tap(find.text('Most used'));
    // Both twice; the tie goes to the more recent one.
    expect(listedNames(tester).take(3), ['Pull-up', 'Squat', 'Bench press']);
    await workout(['wger:squat']);
    await h.settle();
    expect(listedNames(tester).take(3), ['Squat', 'Pull-up', 'Bench press']);

    // A search ranks by relevance: the most used exercise doesn't jump ahead of a better match.
    await tester.enterText(find.byType(TextField).first, 'pull');
    await h.settle();
    expect(listedNames(tester), ['Pull-up', 'Lat pulldown']);
    await h.dispose();
  });
}
