import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/design_system/components/library_body_picker.dart';
import 'package:setwise/core/design_system/components/library_tiles.dart';
import 'package:setwise/core/design_system/design_system.dart';
import 'package:setwise/features/exercises/presentation/exercise_row.dart';

import 'library_harness.dart';

void main() {
  List<String> listedNames(WidgetTester tester) =>
      [for (final r in tester.widgetList<ExerciseRow>(find.byType(ExerciseRow))) r.exercise.displayName];

  testWidgets('lists the library and narrows it by category chip and by muscles on the figure', (tester) async {
    final h = await LibraryHarness.pump(tester);
    expect(find.text('8 exercises'), findsOneWidget);
    expect(find.text('Bench press'), findsOneWidget);

    await h.tap(find.widgetWithText(SwVisualChip, 'Back'));
    expect(find.text('2 exercises'), findsOneWidget);
    expect(find.text('Lat pulldown'), findsOneWidget);
    expect(find.text('Bench press'), findsNothing);
    await h.tap(find.widgetWithText(SwVisualChip, 'Back'));

    await h.tap(find.byTooltip('Filters'));
    expect(find.byType(SwBodyPicker), findsOneWidget);
    expect(find.text('Tap muscles to filter'), findsOneWidget);
    await h.tapMuscle('Triceps');
    expect(find.text('Triceps'), findsOneWidget, reason: 'the chosen muscles are named under the figure');
    await h.tap(find.text('Show 2 exercises'));
    expect(find.byTooltip('Filters, 1 on'), findsOneWidget);
    expect(find.text('2 exercises'), findsOneWidget);
    expect(listedNames(tester), ['Bench press', 'Chest press']);

    // A second tap on the same muscle takes it off again.
    await h.tap(find.byTooltip('Filters, 1 on'));
    await h.tapMuscle('Triceps');
    await h.tapMuscle('Lats');
    await h.tap(find.text('Show 2 exercises'));
    expect(listedNames(tester), ['Lat pulldown', 'Pull-up']);

    await h.tap(find.byTooltip('Filters, 1 on'));
    await h.tap(find.text('Clear filters'));
    await h.tap(find.text('Show 8 exercises'));
    expect(find.text('8 exercises'), findsOneWidget);
    expect(find.byTooltip('Filters'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('equipment icons narrow the library, several at once', (tester) async {
    final h = await LibraryHarness.pump(tester);
    await h.tap(find.byTooltip('Machine'));
    expect(listedNames(tester), ['Chest press', 'Pec deck']);
    await h.tap(find.byTooltip('Cable'));
    expect(listedNames(tester), ['Chest press', 'Lat pulldown', 'Pec deck']);
    SwIconChip chip(String name) =>
        tester.widget<SwIconChip>(find.ancestor(of: find.byTooltip(name), matching: find.byType(SwIconChip)));
    expect(chip('Machine').selected, isTrue);
    expect(chip('Barbell').selected, isFalse);
    await h.tap(find.byTooltip('Machine'));
    await h.tap(find.byTooltip('Cable'));
    expect(find.text('8 exercises'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('rows lead with a body map whose label says what it shows', (tester) async {
    final h = await LibraryHarness.pump(tester);
    // The row reads as one button: the picture's label, then the name.
    String rowLabel(String name) => tester
        .getSemantics(find.ancestor(of: find.text(name), matching: find.byType(MergeSemantics)).first)
        .getSemanticsData()
        .label;
    expect(rowLabel('Bench press'), 'Chest · Barbell\nBench press');
    expect(rowLabel('Pull-up'), 'Lats · Bodyweight\nPull-up');
    expect(find.text('Chest · Barbell'), findsNothing, reason: 'no meta line repeats what the picture shows');
    // No muscles in the dataset: the category's usual ones, and no equipment.
    await tester.enterText(find.byType(TextField).first, 'crepe');
    await h.settle();
    expect(rowLabel('Élévation crêpe'), 'Quadriceps\nÉlévation crêpe');
    await h.dispose();
  });

  testWidgets('search matches aliases', (tester) async {
    final h = await LibraryHarness.pump(tester);
    await tester.enterText(find.byType(TextField).first, 'butterfly');
    await h.settle();
    expect(find.text('1 exercise'), findsOneWidget);
    expect(find.text('Pec deck'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('a search with no match offers to create the exercise', (tester) async {
    final h = await LibraryHarness.pump(tester);
    await tester.enterText(find.byType(TextField).first, 'Zercher squat');
    await h.settle();
    expect(find.text('No matching exercises'), findsOneWidget);
    await h.tap(find.text('Create “Zercher squat”'));
    expect(find.text('New exercise'), findsWidgets);
    expect(find.widgetWithText(TextField, 'Zercher squat'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('the equipment segment has an honest empty state', (tester) async {
    final h = await LibraryHarness.pump(tester);
    await h.tap(find.text('Equipment'));
    expect(find.text('No equipment yet'), findsOneWidget);
    await h.tap(find.widgetWithText(SwButton, 'New equipment'));
    expect(find.widgetWithText(SwTextField, 'Name'), findsOneWidget);
    await h.dispose();
  });
}
