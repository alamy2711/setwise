import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/app/providers.dart';
import 'package:setwise/app/router.dart';
import 'package:setwise/core/design_system/design_system.dart';
import 'package:setwise/core/time/clock.dart';
import 'package:setwise/features/equipment/domain/equipment.dart';
import 'package:setwise/features/notes/domain/note.dart';
import 'package:setwise/features/notes/presentation/note_widgets.dart';

import '../../helpers/db.dart';
import '../../helpers/pump.dart';
import '../library/library_harness.dart';

void main() {
  List<String> listedNotes(WidgetTester tester) =>
      [for (final r in tester.widgetList<NoteRow>(find.byType(NoteRow))) r.body];

  final pinMark = find.byWidgetPredicate((w) => w is SwIcon && w.semanticLabel == 'Pinned');

  testWidgets('the notebook adds, pins, edits and deletes a note with undo, and filters by kind', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    await h.tap(find.byTooltip('Notebook'));
    expect(find.text('No notes yet'), findsOneWidget);

    await h.tap(find.widgetWithText(SwButton, 'New note'));
    await tester.enterText(fieldLabeled('Note'), 'Deload every 6th week');
    await h.tap(find.widgetWithText(SwButton, 'Save'));
    final row = (await h.run(() => h.db.select(h.db.notes).get())).single;
    expect(row.kind, 'general');
    expect(row.pinned, isFalse);
    expect(find.text('Deload every 6th week'), findsOneWidget);

    final notes = h.container.read(notesRepositoryProvider);
    (h.container.read(clockProvider) as FakeClock).advance(const Duration(minutes: 1));
    await h.run(() => notes.addNote(NoteKind.exercise, refId: 'wger:bench', body: 'Elbows at 45°'));
    await h.settle();
    expect(listedNotes(tester), ['Elbows at 45°', 'Deload every 6th week'], reason: 'newest first');
    expect(find.text('Bench press · today'), findsOneWidget);
    expect(pinMark, findsNothing);

    // Pin and edit in the sheet.
    await h.tap(find.text('Deload every 6th week'));
    await h.tap(find.widgetWithText(SwSwitchRow, 'Pin'));
    await tester.enterText(fieldLabeled('Note'), 'Deload every 5th week');
    await h.tap(find.widgetWithText(SwButton, 'Save'));
    expect(listedNotes(tester), ['Deload every 5th week', 'Elbows at 45°'], reason: 'pinned first');
    expect(pinMark, findsOneWidget);
    expect(
        (await h.run(() => (h.db.select(h.db.notes)..where((t) => t.id.equals(row.id))).getSingle())).pinned, isTrue);

    // Filters.
    await h.tap(find.widgetWithText(SwChip, 'Exercises', skipOffstage: false));
    expect(listedNotes(tester), ['Elbows at 45°']);
    await h.tap(find.widgetWithText(SwChip, 'General', skipOffstage: false));
    expect(listedNotes(tester), ['Deload every 5th week']);
    await h.tap(find.widgetWithText(SwChip, 'Machines', skipOffstage: false));
    expect(find.text('Add notes to a machine from its page in the library.'), findsOneWidget);

    // Workout notes stay on the workout; the notebook lists them under their own filter.
    await h.tap(find.widgetWithText(SwChip, 'Workouts', skipOffstage: false));
    expect(find.text('Notes you write on a finished workout show here.'), findsOneWidget);
    final workouts = h.container.read(workoutRepositoryProvider);
    final sessionId = await h.run(() async {
      final s = await workouts.startSession();
      await workouts.addExercise(s, 'wger:bench');
      final set = (await workouts.getSession(s))!.exercises.single.sets.single;
      await workouts.completeSet(set.id, patch: const SetPatchFixture().patch);
      await workouts.updateSessionInfo(s, notes: 'Shoulder felt fine');
      await workouts.finishSession(s);
      return s;
    });
    await h.settle();
    expect(find.text('Shoulder felt fine'), findsOneWidget);
    expect(find.text('Chest'), findsOneWidget, reason: 'titled the way History titles it');
    await h.tap(find.text('Shoulder felt fine'));
    expect(h.router.routerDelegate.currentConfiguration.last.matchedLocation, Routes.sessionPath(sessionId));
    await h.tap(find.byTooltip('Back'));

    await h.tap(find.widgetWithText(SwChip, 'All', skipOffstage: false));
    expect(find.text('Shoulder felt fine'), findsNothing, reason: 'All lists notes, not workouts');

    // Delete with undo.
    await h.tap(find.text('Deload every 5th week'));
    await h.tap(find.widgetWithText(SwButton, 'Delete note'));
    expect(find.text('Note deleted'), findsOneWidget);
    expect(listedNotes(tester), ['Elbows at 45°']);
    await h.tap(find.text('Undo'));
    expect(listedNotes(tester), ['Deload every 5th week', 'Elbows at 45°']);
    expect(pinMark, findsOneWidget, reason: 'restored as it was');
    await h.dispose();
  });

  testWidgets('an exercise note is added and pinned from the exercise page', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.exercisePath('wger:chestpress'));
    await tester.scrollUntilVisible(find.text('Pinned notes show while you log this exercise.'), 300);
    await h.tap(find.text('Add note'));
    await tester.enterText(fieldLabeled('Note'), 'Seat high, elbows below handles');
    expect(find.text('Pinned notes show while you log it.'), findsOneWidget);
    await h.tap(find.widgetWithText(SwSwitchRow, 'Pin'));
    await h.tap(find.widgetWithText(SwButton, 'Save'));
    expect(find.text('Seat high, elbows below handles'), findsOneWidget);
    expect(pinMark, findsOneWidget);
    final row = (await h.run(() => h.db.select(h.db.notes).get())).single;
    expect((row.kind, row.refId, row.pinned), ('exercise', 'wger:chestpress', true));
    await h.dispose();
  });

  testWidgets('a machine has notes, and its old notes field is its description', (tester) async {
    final h = await LibraryHarness.pump(tester);
    final id = await h.run(() => h.container.read(equipmentRepositoryProvider).createEquipment(
        const EquipmentDraft(name: 'Chest press A', equipmentKindId: 'machine', notes: 'By the window')));
    await h.run(() =>
        h.container.read(notesRepositoryProvider).addNote(NoteKind.equipment, refId: id, body: 'Left handle sticks'));
    unawaited(h.router.push<String>(Routes.equipmentPath(id)));
    await h.settle();
    expect(find.widgetWithText(SwTextField, 'Description'), findsOneWidget);
    expect(find.widgetWithText(SwTextField, 'Notes'), findsNothing);
    // Text fields scroll too: name the page's own scrollable.
    await tester.scrollUntilVisible(find.text('Left handle sticks'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Notes'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('pinned exercise and machine notes show on the workout page', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    final notes = h.container.read(notesRepositoryProvider);
    final workouts = h.container.read(workoutRepositoryProvider);
    await h.run(() async {
      final machine = await h.container
          .read(equipmentRepositoryProvider)
          .createEquipment(const EquipmentDraft(name: 'Chest press A', equipmentKindId: 'machine'));
      await notes.addNote(NoteKind.exercise, refId: 'wger:chestpress', body: 'Seat high', pinned: true);
      await notes.addNote(NoteKind.exercise, refId: 'wger:chestpress', body: 'Not pinned');
      await notes.addNote(NoteKind.equipment, refId: machine, body: 'Left handle sticks', pinned: true);
      await notes.addNote(NoteKind.exercise, refId: 'wger:bench', body: 'Other exercise', pinned: true);
      final s = await workouts.startSession();
      await workouts.addExercise(s, 'wger:chestpress', equipmentId: machine);
    });
    h.router.go(Routes.workout);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    // The workout shows one note chip with the pin and a count; a tap lists them all.
    expect(findSwIcon(SwIcons.pin), findsOneWidget);
    expect(find.text('2'), findsOneWidget, reason: 'two pinned notes');
    await tester.tap(findSwIcon(SwIcons.pin));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Seat high'), findsWidgets);
    expect(find.text('Left handle sticks'), findsWidgets);
    expect(find.text('Not pinned'), findsNothing);
    expect(find.text('Other exercise'), findsNothing);
    expect(findSwIcon(SwIcons.pin), findsNWidgets(3), reason: 'each pinned note carries the pin, beside the chip');
    await h.dispose();
  });
}
