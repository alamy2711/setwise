import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/design_system/design_system.dart';

import 'library_harness.dart';

void main() {
  testWidgets('lists the library and narrows it by category chip and by muscle filter', (tester) async {
    final h = await LibraryHarness.pump(tester);
    expect(find.text('8 exercises'), findsOneWidget);
    expect(find.text('Bench press'), findsOneWidget);

    await h.tap(find.widgetWithText(SwChip, 'Back'));
    expect(find.text('2 exercises'), findsOneWidget);
    expect(find.text('Lat pulldown'), findsOneWidget);
    expect(find.text('Bench press'), findsNothing);
    await h.tap(find.widgetWithText(SwChip, 'Back'));

    await h.tap(find.text('Filters'));
    await h.tap(find.widgetWithText(SwChip, 'Triceps'));
    await h.tap(find.text('Done'));
    expect(find.text('Filters, 1 on'), findsOneWidget);
    expect(find.text('2 exercises'), findsOneWidget);
    expect(find.text('Chest press'), findsOneWidget);

    await h.tap(find.text('Filters, 1 on'));
    await h.tap(find.text('Clear filters'));
    await h.tap(find.text('Done'));
    expect(find.text('8 exercises'), findsOneWidget);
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
