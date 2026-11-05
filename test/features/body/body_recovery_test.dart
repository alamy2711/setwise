import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/database/app_database.dart';
import 'package:setwise/core/database/seed/builtin_rows.dart';
import 'package:setwise/core/time/clock.dart';
import 'package:setwise/core/units/load.dart';
import 'package:setwise/features/body/data/drift_body_repository.dart';
import 'package:setwise/features/body/data/photo_store.dart';
import 'package:setwise/features/body/domain/body.dart';
import 'package:setwise/features/recovery/data/drift_recovery_repository.dart';
import 'package:setwise/features/recovery/domain/recovery.dart';
import 'package:setwise/features/workout/data/drift_workout_repository.dart';
import 'package:setwise/features/workout/domain/workout.dart';

import '../../helpers/db.dart';

void main() {
  late AppDatabase db;
  late FakeClock clock;
  late DriftBodyRepository body;

  setUp(() async {
    clock = testClock();
    db = await seededDb(clock: clock);
    body = DriftBodyRepository(db, clock);
  });
  tearDown(() => db.close());

  group('measurements', () {
    test('built-in types come first and in a fixed order', () async {
      final types = await body.watchTypes().first;
      expect(types.map((t) => t.id), builtinMeasurementTypes.map((t) => t.id));
      expect(types.first.kind, MeasurementKind.mass);
      final custom = await body.createType('Calves', MeasurementKind.length);
      expect((await body.watchTypes().first).last.id, custom);
    });

    test('summaries show the latest reading and the change from the one before', () async {
      final day = clock.now();
      await body.addMeasurement('body_weight', value: 82.4, at: day.subtract(const Duration(days: 14)));
      await body.addMeasurement('body_weight', value: 81.0, at: day);
      await body.addMeasurement('body_weight', value: 81.9, at: day.subtract(const Duration(days: 7)));
      final weight = (await body.watchSummaries().first).firstWhere((s) => s.type.id == 'body_weight');
      expect(weight.count, 3);
      expect(weight.latest!.value, 81.0);
      expect(weight.previous!.value, 81.9);
      expect(weight.change, closeTo(-0.9, 1e-9));
      final waist = (await body.watchSummaries().first).firstWhere((s) => s.type.id == 'waist');
      expect(waist.latest, isNull);
      expect((await body.watchMeasurements('body_weight').first).map((m) => m.value), [82.4, 81.9, 81.0]);
    });

    test('edit, delete and undo a reading', () async {
      final id = await body.addMeasurement('waist', value: 84, at: clock.now(), note: ' after lunch ');
      await body.updateMeasurement(id, value: 83.5);
      var m = (await body.watchMeasurements('waist').first).single;
      expect(m.value, 83.5);
      expect(m.note, 'after lunch');
      final deleted = await body.deleteMeasurement(id);
      expect(await body.watchMeasurements('waist').first, isEmpty);
      await body.restoreMeasurement(deleted);
      m = (await body.watchMeasurements('waist').first).single;
      expect(m.id, id);
    });

    test('a type with readings is archived, not deleted; built-ins never are', () async {
      final calves = await body.createType('Calves', MeasurementKind.length);
      await body.addMeasurement(calves, value: 38, at: clock.now());
      expect(await body.deleteTypeIfUnused(calves), isFalse);
      expect(await body.deleteTypeIfUnused('waist'), isFalse);
      await body.setTypeArchived(calves, archived: true);
      expect((await body.watchTypes().first).map((t) => t.id), isNot(contains(calves)));
      expect((await body.watchSummaries().first).map((s) => s.type.id), isNot(contains(calves)));
      final neck = await body.createType('Neck', MeasurementKind.length);
      expect(await body.deleteTypeIfUnused(neck), isTrue);
    });

    test('units convert between what is stored and what is shown', () {
      const metric = MeasurementUnits();
      const imperial = MeasurementUnits(mass: LoadUnit.lb, length: LengthUnit.inch);
      expect(metric.toDisplay(MeasurementKind.mass, 80), 80);
      expect(imperial.toDisplay(MeasurementKind.mass, 80), closeTo(176.37, 0.01));
      expect(imperial.toCanonical(MeasurementKind.mass, 176.37), closeTo(80, 0.01));
      expect(imperial.toDisplay(MeasurementKind.length, 2.54), closeTo(1, 1e-9));
      expect(imperial.toDisplay(MeasurementKind.percent, 15), 15);
      expect(imperial.symbol(MeasurementKind.length), 'in');
      expect(metric.symbol(MeasurementKind.percent), '%');
    });
  });

  group('Health Connect sources (D20)', () {
    test('a new reading is logged in Setwise and not exported yet', () async {
      final id = await body.addMeasurement('body_weight', value: 80, at: clock.now());
      final m = (await body.watchMeasurements('body_weight').first).single;
      expect(m.id, id);
      expect(m.source, MeasurementSource.setwise);
      expect(m.isImported, isFalse);
      final row = await (db.select(db.bodyMeasurements)..where((t) => t.id.equals(id))).getSingle();
      expect(row.exportedVersion, isNull);
    });

    test('deleting an exported reading leaves a tombstone; undo removes it', () async {
      final id = await body.addMeasurement('body_weight', value: 80, at: clock.now());
      await (db.update(db.bodyMeasurements)..where((t) => t.id.equals(id)))
          .write(const BodyMeasurementsCompanion(exportedVersion: Value(1)));
      final deleted = await body.deleteMeasurement(id);
      expect((await db.select(db.healthDeletions).get()).map((r) => r.clientRecordId), [id]);
      await body.restoreMeasurement(deleted);
      expect(await db.select(db.healthDeletions).get(), isEmpty);
      final row = await (db.select(db.bodyMeasurements)..where((t) => t.id.equals(id))).getSingle();
      expect(row.exportedVersion, isNull, reason: 'offered to Health Connect again on the next sync');
    });

    test('deleting a reading that was never exported leaves no tombstone', () async {
      final id = await body.addMeasurement('body_weight', value: 80, at: clock.now());
      await body.deleteMeasurement(id);
      expect(await db.select(db.healthDeletions).get(), isEmpty);
    });

    test('imported readings are read-only, and undo keeps their source', () async {
      await db.into(db.bodyMeasurements).insert(BodyMeasurementsCompanion.insert(
            id: 'hc1',
            typeId: 'body_weight',
            measuredAt: clock.now().millisecondsSinceEpoch,
            utcOffsetMinutes: 0,
            value: 79.5,
            createdAt: 1,
            updatedAt: 1,
            source: const Value('health_connect'),
            externalId: const Value('record-1'),
            externalOrigin: const Value('com.example.scale'),
          ));
      final m = (await body.watchMeasurements('body_weight').first).single;
      expect(m.isImported, isTrue);
      expect(m.externalId, 'record-1');
      expect(m.externalOrigin, 'com.example.scale');
      expect(() => body.updateMeasurement('hc1', value: 70), throwsStateError);
      expect(() => body.deleteMeasurement('hc1'), throwsStateError);
      await (db.delete(db.bodyMeasurements)..where((t) => t.id.equals('hc1'))).go();
      await body.restoreMeasurement(m);
      final back = (await body.watchMeasurements('body_weight').first).single;
      expect([back.source, back.externalId, back.externalOrigin], [MeasurementSource.healthConnect, 'record-1', 'com.example.scale']);
    });
  });

  group('photos', () {
    late Directory dir;
    late PhotoStore store;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('setwise-photos');
      store = PhotoStore(Directory('${dir.path}/photos'));
    });
    tearDown(() => dir.deleteSync(recursive: true));

    test('the store copies files in under safe new names', () async {
      final src = File('${dir.path}/IMG 0001.JPG')..writeAsBytesSync([1, 2, 3]);
      final name = await store.importFile(src.path);
      expect(name, endsWith('.jpg'));
      expect(PhotoStore.isSafeName(name), isTrue);
      expect(store.file(name).readAsBytesSync(), [1, 2, 3]);
      expect(store.list(), [name]);
      await store.delete(name);
      expect(store.list(), isEmpty);
    });

    test('names with folders or dots are refused', () {
      for (final bad in ['../x.jpg', 'a/b.jpg', '.jpg', 'x.jpg.exe', 'x.txt', '']) {
        expect(PhotoStore.isSafeName(bad), isFalse, reason: bad);
      }
      expect(() => store.file('../etc.jpg'), throwsArgumentError);
    });

    test('replaceWith swaps the whole folder', () async {
      final old = await store.importFile((File('${dir.path}/a.jpg')..writeAsBytesSync([1])).path);
      final staged = store.stagingDirectory..createSync(recursive: true);
      File('${staged.path}/new.jpg').writeAsBytesSync([2]);
      store.replaceWith(staged);
      expect(store.list(), ['new.jpg']);
      expect(staged.existsSync(), isFalse);
      expect(store.file(old).existsSync(), isFalse);
    });

    test('rows are listed newest first and can change pose and note', () async {
      final a = await body.addPhoto(fileName: 'a.jpg', takenAt: clock.now(), pose: PhotoPose.front);
      clock.advance(const Duration(days: 30));
      await body.addPhoto(fileName: 'b.jpg', takenAt: clock.now());
      expect((await body.watchPhotos().first).map((p) => p.fileName), ['b.jpg', 'a.jpg']);
      await body.updatePhoto(a, pose: PhotoPose.side, note: 'Morning');
      var photo = (await body.watchPhotos().first).last;
      expect(photo.pose, PhotoPose.side);
      expect(photo.note, 'Morning');
      await body.updatePhoto(a, clearPose: true);
      photo = (await body.watchPhotos().first).last;
      expect(photo.pose, isNull);
      expect((await body.deletePhoto(a)).fileName, 'a.jpg');
      expect(await body.watchPhotos().first, hasLength(1));
    });
  });

  group('check-ins', () {
    late DriftRecoveryRepository recovery;
    setUp(() => recovery = DriftRecoveryRepository(db, clock));

    test('one per day: saving again replaces it, soreness included', () async {
      final today = dayKey(clock.now());
      await recovery.save(DailyCheckin(
        day: today,
        sleep: const Duration(hours: 7, minutes: 30),
        energy: 4,
        soreness: const {'chest': SorenessLevel.sore, 'triceps': SorenessLevel.mild},
      ));
      var c = (await recovery.watchDay(today).first)!;
      expect(c.sleep, const Duration(hours: 7, minutes: 30));
      expect(c.soreness, {'chest': SorenessLevel.sore, 'triceps': SorenessLevel.mild});

      await recovery.save(c.copyWith(energy: 2, soreness: {'quadriceps': SorenessLevel.verySore}, isRestDay: true));
      c = (await recovery.watchDay(today).first)!;
      expect(c.energy, 2);
      expect(c.isRestDay, isTrue);
      expect(c.soreness, {'quadriceps': SorenessLevel.verySore});
      expect(await db.select(db.dailyCheckins).get(), hasLength(1));
    });

    test('an empty check-in is removed rather than stored', () async {
      final today = dayKey(clock.now());
      await recovery.save(DailyCheckin(day: today, energy: 3));
      await recovery.save(DailyCheckin(day: today));
      expect(await recovery.watchDay(today).first, isNull);
    });

    test('ranges list days newest first, inclusive', () async {
      for (final d in ['2026-02-27', '2026-02-28', '2026-03-01', '2026-03-02']) {
        await recovery.save(DailyCheckin(day: d, energy: 3));
      }
      final range = await recovery.watchRange(from: '2026-02-28', to: '2026-03-01').first;
      expect(range.map((c) => c.day), ['2026-03-01', '2026-02-28']);
      expect((await recovery.watchRange().first), hasLength(4));
    });

    test('check-in and workout watchers each follow their own tables', () async {
      // Drift shares streams with the same SQL text; both used to be a bare SELECT 1.
      final workouts = DriftWorkoutRepository(db, clock);
      final active = <WorkoutSession?>[];
      final days = <DailyCheckin?>[];
      final a = workouts.watchActive().listen(active.add);
      final b = recovery.watchDay(dayKey(clock.now())).listen(days.add);
      await pumpEventQueue();
      await recovery.save(DailyCheckin(day: dayKey(clock.now()), energy: 4));
      await pumpEventQueue();
      expect(days.last?.energy, 4);
      await workouts.startSession();
      await pumpEventQueue();
      expect(active.last, isNotNull);
      await a.cancel();
      await b.cancel();
    });

    test('a watched day sees saves while another repository watches other tables', () async {
      // The workout repository's trigger query; Drift would share a stream with identical SQL.
      final other = db.customSelect('SELECT 1', readsFrom: {db.workoutSessions}).watch().listen((_) {});
      addTearDown(other.cancel);
      final today = dayKey(clock.now());
      final seen = <int?>[];
      final sub = recovery.watchDay(today).listen((c) => seen.add(c?.energy));
      addTearDown(sub.cancel);
      await pumpEventQueue();
      await recovery.save(DailyCheckin(day: today, energy: 3));
      await pumpEventQueue();
      await recovery.save(DailyCheckin(day: today, energy: 4, soreness: const {'chest': SorenessLevel.mild}));
      await pumpEventQueue();
      expect(seen, [null, 3, 4]);
    });

    test('day keys follow the local calendar', () {
      expect(dayKey(DateTime(2026, 3, 2, 23, 59)), '2026-03-02');
      expect(dayFromKey('2026-03-02'), DateTime(2026, 3, 2));
    });
  });
}
