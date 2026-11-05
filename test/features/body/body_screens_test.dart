import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/app/providers.dart';
import 'package:setwise/app/router.dart';
import 'package:setwise/core/design_system/design_system.dart';
import 'package:setwise/features/body/application/body_providers.dart';
import 'package:setwise/features/body/data/photo_store.dart';
import 'package:setwise/features/body/domain/body.dart';
import 'package:setwise/features/body/domain/photo_picker.dart';
import 'package:setwise/features/recovery/application/recovery_providers.dart';
import 'package:setwise/features/recovery/domain/recovery.dart';
import 'package:setwise/features/settings/domain/settings.dart';

import '../library/library_harness.dart';

class _FakePicker implements PhotoPicker {
  _FakePicker(this.path);

  final String path;
  final List<PhotoSource> asked = [];

  @override
  Future<String?> pick(PhotoSource source) async {
    asked.add(source);
    return path;
  }
}

/// A key or label inside the topmost sheet (the number pad is a sheet over a sheet).
Finder inSheet(String text) => find.descendant(of: find.byType(BottomSheet).last, matching: find.text(text));

Future<void> typeOnPad(LibraryHarness h, String digits) async {
  for (final d in digits.split('')) {
    await h.tap(inSheet(d));
  }
  await h.tap(inSheet('Done'));
}

/// Lets real file work (copying or deleting a photo) finish, then settles the app.
Future<void> letFilesFinish(LibraryHarness h) async {
  await h.tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
  await h.settle();
  await h.tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
  await h.settle();
}

void main() {
  Future<void> openBody(LibraryHarness h) async {
    h.router.go(Routes.progress);
    await h.settle();
    await h.tap(find.text('Body'));
  }

  testWidgets('Body works with no workouts; Overview still explains itself', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.progress);
    expect(find.text('Progress starts with your first workout'), findsOneWidget);
    await h.tap(find.text('Body'));
    expect(find.text('Progress starts with your first workout'), findsNothing);
    expect(find.text('Measurements'), findsOneWidget);
    expect(find.text('Body weight'), findsOneWidget);
    expect(find.text('Waist'), findsOneWidget);
    // Untracked types are chips that log a first reading.
    expect(find.widgetWithText(SwChip, 'Body weight'), findsOneWidget);
    expect(find.byType(SwChip), findsNWidgets(7));
    await tester.scrollUntilVisible(find.text('Recovery'), 300);
    expect(find.text('No check-ins in the last two weeks.'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('a reading entered in lb is stored in kg and shown in lb again', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    await h.run(() => h.container.read(settingsRepositoryProvider).set(SettingsKeys.defaultUnit, 'lb'));
    await openBody(h);

    await h.tap(find.text('Log'));
    expect(find.text('Log a measurement'), findsOneWidget);
    await h.tap(inSheet('Value'));
    await typeOnPad(h, '180');
    expect(inSheet('180 lb'), findsOneWidget);
    await h.tap(inSheet('Save'));

    final rows = await h.run(() => h.db.select(h.db.bodyMeasurements).get());
    expect(rows.single.typeId, 'body_weight');
    expect(rows.single.value, closeTo(180 * 0.45359237, 1e-6));
    expect(find.text('180 lb'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('measurement screen: chart, readings, delete with undo', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    final repo = h.container.read(bodyRepositoryProvider);
    // testClock is 2 March 2026, 18:00.
    await h.run(() => repo.addMeasurement('body_weight', value: 82.4, at: DateTime(2026, 2, 20, 8)));
    await h
        .run(() => repo.addMeasurement('body_weight', value: 81, at: DateTime(2026, 3, 1, 8), note: 'After holiday'));
    await openBody(h);
    expect(find.text('81 kg'), findsOneWidget);
    expect(find.text('1.4 kg'), findsOneWidget, reason: 'the change, drawn with a down arrow');
    expect(find.bySemanticsLabel(RegExp('Body weight: 81 kg, −1.4 kg since the reading before')), findsOneWidget);

    await h.tap(find.text('Body weight'));
    expect(find.byType(SwLineChart), findsOneWidget);
    expect(find.text('−1.4 kg since the reading before'), findsOneWidget);
    expect(find.text('After holiday'), findsOneWidget);

    await h.tap(find.bySemanticsLabel('Yesterday, 81 kg, After holiday, edit or delete'));
    await h.tap(find.text('Delete'));
    expect(find.text('Reading deleted'), findsOneWidget);
    expect(await h.run(() => h.db.select(h.db.bodyMeasurements).get()), hasLength(1));
    expect(find.text('After holiday'), findsNothing);

    await h.tap(find.text('Undo'));
    final back = await h.run(() => h.db.select(h.db.bodyMeasurements).get());
    expect(back, hasLength(2));
    expect(find.text('After holiday'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('compare: oldest and newest of a pose, weeks apart, a slider screen readers can move', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    final repo = h.container.read(bodyRepositoryProvider);
    await h.run(() => repo.addPhoto(fileName: 'a.jpg', takenAt: DateTime(2026, 1, 5), pose: PhotoPose.front));
    await h.run(() => repo.addPhoto(fileName: 'b.jpg', takenAt: DateTime(2026, 1, 20), pose: PhotoPose.side));
    await h.run(() => repo.addPhoto(fileName: 'c.jpg', takenAt: DateTime(2026, 2, 16), pose: PhotoPose.front));
    h.router.go(Routes.bodyCompare);
    await h.settle();

    expect(find.text('6 weeks apart'), findsOneWidget);
    expect(find.text('5 Jan · Front'), findsWidgets);
    expect(find.text('16 Feb · Front'), findsWidgets);
    // No photo folder in this test, so both images say their file is missing.
    expect(find.text('The photo file is missing'), findsNWidgets(2));

    await h.tap(find.text('Slider'));
    final divider = find.semantics.byLabel('Comparison divider');
    expect(divider.evaluate().single.getSemanticsData().value, '50% before');
    tester.semantics.performAction(divider, SemanticsAction.increase);
    await tester.pump();
    expect(find.semantics.byLabel('Comparison divider').evaluate().single.getSemanticsData().value, '55% before');
    await h.dispose();
  });

  testWidgets('custom types: add one, then delete it while unused', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    await openBody(h);
    await h.tap(find.text('Measurement types'));
    await h.tap(find.text('Add type'));
    await tester.enterText(fieldLabeled('Name'), 'Calves');
    await h.tap(find.text('Create'));
    expect(find.text('Calves'), findsOneWidget);
    expect(find.text('Length'), findsWidgets);

    // Unused, so it can be deleted.
    await h.tap(find.text('Calves'));
    await h.tap(find.text('Delete'));
    await h.tap(find.text('Delete').last);
    expect(find.text('Calves'), findsNothing);
    await h.dispose();
  });

  testWidgets('length unit setting: waist shown in inches', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.settings);
    await h.tap(find.text('in'));
    final settings = await h.run(() => h.container.read(settingsRepositoryProvider).get());
    expect(settings.lengthUnit, LengthUnit.inch);

    await h.run(
        () => h.container.read(bodyRepositoryProvider).addMeasurement('waist', value: 84, at: DateTime(2026, 3, 2, 8)));
    await openBody(h);
    expect(find.text('33.07 in'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('a photo is added through the picker, posed, then deleted with its file', (tester) async {
    final dir = Directory.systemTemp.createTempSync('setwise-photo-ui');
    addTearDown(() => dir.deleteSync(recursive: true));
    final source = File('${dir.path}/picked.jpg')..writeAsBytesSync(List.filled(64, 7));
    final store = PhotoStore(Directory('${dir.path}/photos'));
    final picker = _FakePicker(source.path);
    final h = await LibraryHarness.pump(
      tester,
      location: Routes.train,
      overrides: [photoStoreProvider.overrideWithValue(store), photoPickerProvider.overrideWithValue(picker)],
    );
    await openBody(h);
    expect(find.text('Progress photos stay on this phone and go into your backups.'), findsOneWidget);

    await h.tap(find.text('Add photo'));
    await h.tap(find.text('Choose from gallery'));
    await letFilesFinish(h);
    expect(picker.asked, [PhotoSource.gallery]);
    expect(store.list(), hasLength(1));
    final row = (await h.run(() => h.db.select(h.db.progressPhotos).get())).single;
    expect(row.fileName, store.list().single);

    // The new photo opens, ready for a pose.
    expect(find.text('Pose'), findsOneWidget);
    await h.tap(find.text('Front'));
    expect((await h.run(() => h.db.select(h.db.progressPhotos).get())).single.pose, 'front');

    await h.tap(find.bySemanticsLabel('Delete photo'));
    await h.tap(find.text('Delete').last);
    await letFilesFinish(h);
    expect(await h.run(() => h.db.select(h.db.progressPhotos).get()), isEmpty);
    expect(store.list(), isEmpty);
    expect(find.text('Photo deleted'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('a check-in is tapped in on the Train card, then finished in its sheet', (tester) async {
    // The figure to tap is parsed from bundled SVGs, which needs real async.
    await tester.runAsync(() => BodyArt.ensureLoaded(rootBundle));
    final h = await LibraryHarness.pump(tester, location: Routes.train);
    final repo = h.container.read(recoveryRepositoryProvider);
    Future<DailyCheckin?> today() => h.run(() => repo.watchDay('2026-03-02').first);

    // Energy and sleep are saved as they are tapped. Sleep starts from a faint 7:00 guess.
    expect(find.text('7:00 h'), findsOneWidget);
    await h.tap(find.bySemanticsLabel('Energy 4 of 5, Good'));
    expect((await today())!.energy, 4);
    await h.tap(find.bySemanticsLabel('More sleep'));
    await h.tap(find.bySemanticsLabel('More sleep'));
    expect(find.text('7:30 h'), findsOneWidget);
    expect((await today())!.sleep, const Duration(hours: 7, minutes: 30));

    // Soreness is tapped on the figure in the sheet: each tap steps a muscle up a level.
    await h.tap(find.bySemanticsLabel('Soreness, rest day and note'));
    await h.tap(find.bySemanticsLabel('Chest').first);
    await h.tap(find.bySemanticsLabel('Chest: a little').first);
    expect(inSheet('Chest: sore'), findsOneWidget, reason: 'sore muscles are listed under the figure too');
    await h.tap(find.bySemanticsLabel('Triceps').first);
    expect(inSheet('Triceps: a little'), findsOneWidget);
    await h.tap(inSheet('Save'));

    final saved = await today();
    expect(saved!.sleep, const Duration(hours: 7, minutes: 30));
    expect(saved.energy, 4);
    expect(saved.soreness, {'chest': SorenessLevel.sore, 'triceps': SorenessLevel.mild});
    expect(find.bySemanticsLabel('Soreness, rest day and note'), findsOneWidget);
    expect(find.text('2'), findsWidgets, reason: 'the card counts the sore muscles');

    // Tapping the card edits the same day; it shows in the Body view's recovery section too.
    await openBody(h);
    await tester.scrollUntilVisible(find.text('Sleep, 7-day average'), 300);
    expect(find.text('7:30'), findsOneWidget);
    expect(find.text('4/5'), findsOneWidget);
    expect(find.byType(SwBarChart), findsOneWidget);
    await h.dispose();
  });

  group('pure helpers', () {
    ProgressPhoto photo(String id, DateTime at, [PhotoPose? pose]) =>
        ProgressPhoto(id: id, takenAt: at, utcOffsetMinutes: 0, fileName: '$id.jpg', pose: pose);

    test('compare starts with the oldest and newest of one pose, else of all', () {
      final jan = DateTime(2026, 1, 1);
      final list = [
        photo('a', jan, PhotoPose.front),
        photo('b', jan.add(const Duration(days: 10)), PhotoPose.side),
        photo('c', jan.add(const Duration(days: 30)), PhotoPose.front),
        photo('d', jan.add(const Duration(days: 40)), PhotoPose.side),
        photo('e', jan.add(const Duration(days: 50))),
      ];
      final pair = defaultComparePair(list)!;
      // The newest photo has no pose, so a pose with two photos is used: both are of one pose.
      expect({pair.$1.pose, pair.$2.pose}.length, 1);
      expect(defaultComparePair([list[0], list[2], list[4]]), (list[0], list[2]));
      expect(defaultComparePair([list[0], list[1]]), (list[0], list[1]));
      expect(defaultComparePair([list[0]]), isNull);
      // When the newest photo's pose has a pair, that pose wins.
      expect(defaultComparePair(list.take(4).toList()), (list[1], list[3]));
    });

    test('recovery averages skip days with nothing logged', () {
      final days = lastDays(DateTime(2026, 3, 2, 18), 7);
      expect(days.first, '2026-02-24');
      expect(days.last, '2026-03-02');
      final avg = recoveryAverages([
        const DailyCheckin(day: '2026-03-02', sleep: Duration(hours: 7), energy: 4),
        const DailyCheckin(day: '2026-03-01', sleep: Duration(hours: 8)),
        const DailyCheckin(day: '2026-02-01', sleep: Duration(hours: 2), energy: 1),
      ], days);
      expect(avg.sleep, const Duration(hours: 7, minutes: 30));
      expect(avg.energy, 4);
      expect(recoveryAverages(const [], days).sleep, isNull);
    });
  });
}
