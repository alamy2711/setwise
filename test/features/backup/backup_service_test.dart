import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:setwise/core/database/app_database.dart';
import 'package:setwise/core/database/connection.dart';
import 'package:setwise/core/database/seed/dataset_seeder.dart';
import 'package:setwise/core/time/clock.dart';
import 'package:setwise/core/units/load.dart';
import 'package:archive/archive.dart';
import 'package:setwise/core/database/seed/builtin_rows.dart';
import 'package:setwise/features/backup/application/backup_providers.dart';
import 'package:setwise/features/backup/data/backup_archive.dart';
import 'package:setwise/features/body/data/photo_store.dart';
import 'package:setwise/features/backup/data/backup_service.dart';
import 'package:setwise/features/backup/domain/backup.dart';
import 'package:setwise/features/body/data/drift_body_repository.dart';
import 'package:setwise/features/body/domain/body.dart';
import 'package:setwise/features/equipment/data/drift_equipment_repository.dart';
import 'package:setwise/features/equipment/domain/equipment.dart';
import 'package:setwise/features/exercises/data/drift_exercise_repository.dart';
import 'package:setwise/features/exercises/domain/exercise.dart';
import 'package:setwise/features/exercises/domain/tracking_type.dart';
import 'package:setwise/features/notes/data/drift_notes_repository.dart';
import 'package:setwise/features/notes/domain/note.dart';
import 'package:setwise/features/organization/data/drift_organization_repository.dart';
import 'package:setwise/features/recovery/data/drift_recovery_repository.dart';
import 'package:setwise/features/recovery/domain/recovery.dart';
import 'package:setwise/features/settings/data/drift_settings_repository.dart';
import 'package:setwise/features/settings/domain/settings.dart';
import 'package:setwise/features/templates/data/drift_template_repository.dart';
import 'package:setwise/features/templates/domain/template.dart';
import 'package:setwise/features/workout/data/drift_workout_repository.dart';
import 'package:setwise/features/workout/domain/workout.dart';

import '../../helpers/db.dart';

/// Fills [db] with a bit of everything a real user would have.
Future<void> logRealisticData(AppDatabase db, FakeClock clock) async {
  final exercises = DriftExerciseRepository(db, clock);
  final organization = DriftOrganizationRepository(db, clock);
  final equipment = DriftEquipmentRepository(db, clock);
  final workouts = DriftWorkoutRepository(db, clock);
  final settings = DriftSettingsRepository(db);

  final custom = await exercises.createCustom(const ExerciseDraft(
    name: 'Hammer strength row',
    categoryId: 'back',
    equipmentKindId: 'machine',
    trackingType: TrackingType.weightReps,
    primaryMuscleIds: ['lats'],
    secondaryMuscleIds: ['triceps'],
    aliases: ['HS row', 'Iso row'],
    variationOfId: 'wger:pulldown',
    defaultRestSeconds: 120,
  ));
  await exercises.update(
    'wger:bench',
    const ExerciseDraft(
      name: 'Flat bench',
      categoryId: 'chest',
      equipmentKindId: 'barbell',
      trackingType: TrackingType.weightReps,
      aliases: ['BP'],
    ),
  );
  await exercises.setArchived('wger:crepe', archived: true);
  await organization.setFavorite('wger:bench', favorite: true);
  await organization.setFavorite(custom, favorite: true);
  await organization.setPinned('wger:squat', pinned: true);
  await organization.setPinned('wger:bench', pinned: true);

  final gym = await equipment.createGym('Basic-Fit Centre', notes: 'Card in the blue wallet');
  final machine = await equipment.createEquipment(EquipmentDraft(
    name: 'Chest press — Machine A',
    equipmentKindId: 'machine',
    gymId: gym,
    loadUnit: LoadUnit.lb,
    baseLoad: 10,
    increment: 5,
    brand: 'Technogym',
  ));
  final stack = await equipment.createEquipment(
    EquipmentDraft(name: 'Leg extension', equipmentKindId: 'machine', gymId: gym, loadUnit: LoadUnit.level),
  );
  await equipment.link('wger:chestpress', machine, setupNotes: 'Seat 4, back pad 2');
  await equipment.link('wger:squat', stack);

  Future<void> set(String id, SetPatch patch) async {
    clock.advance(const Duration(minutes: 2));
    await workouts.completeSet(id, patch: patch);
  }

  // A finished workout with lb and level loads, RPE, RIR, notes and a superset.
  final s1 = await workouts.startSession(title: 'Push', gymId: gym);
  final a = await workouts.addExercise(s1, 'wger:chestpress', equipmentId: machine);
  final b = await workouts.addExercise(s1, 'wger:squat', equipmentId: stack);
  final c = await workouts.addExercise(s1, custom);
  await workouts.supersetWithNext(a);
  final sets = (await workouts.getSession(s1))!.exercises;
  await set(sets[0].sets.single.id,
      const SetPatch(setType: SetType.warmup, load: Load(45, LoadUnit.lb), reps: 12, rpe: 6.5, rir: 4));
  final second = await workouts.addSet(a);
  await set(second, const SetPatch(load: Load(97.5, LoadUnit.lb), reps: 8, notes: 'Slow negatives'));
  await set(sets[1].sets.single.id, const SetPatch(load: Load(7, LoadUnit.level), reps: 15));
  await set(sets[2].sets.single.id, const SetPatch(load: Load(62.5, LoadUnit.kg), reps: 10, rpe: 9));
  await workouts.setExerciseNotes(c, 'Chest on the pad');
  await workouts.setExerciseRest(b, 60);
  clock.advance(const Duration(minutes: 10));
  await workouts.finishSession(s1);

  // A workout that went to the trash.
  clock.advance(const Duration(days: 1));
  final s2 = await workouts.startSession();
  await workouts.addExercise(s2, 'wger:bench');
  final s2set = (await workouts.getSession(s2))!.exercises.single.sets.single.id;
  await set(s2set, const SetPatch(load: Load(60, LoadUnit.kg), reps: 5));
  await workouts.finishSession(s2);
  await workouts.moveToTrash(s2);

  // Phase 4: a template in a folder (one saved from the workout above), collections, tags,
  // body measurements, a photo, a check-in with soreness, and notes of every kind.
  final templates = DriftTemplateRepository(db, clock);
  final folder = await templates.createFolder('Upper');
  final saved = await templates.saveSessionAsTemplate(s1, name: 'Push', folderId: folder, includeValues: true);
  final template = (await templates.getTemplate(saved))!;
  await templates.setExerciseNotes(template.exercises.first.id, 'Seat 4');
  await templates.updateSet(template.exercises.first.sets.first.id, const TemplateSetPatch(targetReps: 10));
  final collection = await organization.createCollection('Machines I use');
  await organization.addToCollection(collection, 'wger:chestpress');
  await organization.addToCollection(collection, custom);
  final tag = await organization.createTag('Home');
  await organization.setTagged('wger:pullup', tag, tagged: true);
  final body = DriftBodyRepository(db, clock);
  await body.addMeasurement('body_weight', value: 81.4, at: clock.now(), note: 'Morning');
  final calves = await body.createType('Calves', MeasurementKind.length);
  await body.addMeasurement(calves, value: 38.5, at: clock.now());
  // Phase 5: a reading imported from Health Connect, a dismissed insight, and sync state that
  // stays on this phone (an exported reading's version and a tombstone).
  await db.into(db.bodyMeasurements).insert(BodyMeasurementsCompanion.insert(
        id: 'hc-reading',
        typeId: 'body_weight',
        measuredAt: clock.now().subtract(const Duration(days: 1)).ms,
        utcOffsetMinutes: 60,
        value: 81.9,
        createdAt: clock.now().ms,
        updatedAt: clock.now().ms,
        source: const Value('health_connect'),
        externalId: const Value('hc-record-1'),
        externalOrigin: const Value('com.example.scale'),
      ));
  await db.customStatement("UPDATE body_measurements SET exported_version = updated_at WHERE type_id = 'body_weight' AND source = 'setwise'");
  await db.into(db.healthDeletions).insert(HealthDeletionsCompanion.insert(clientRecordId: 'gone', deletedAt: 1));
  await db.into(db.insightDismissals).insert(
        InsightDismissalsCompanion.insert(key: 'plateau:wger:bench:-', fingerprint: 's2', dismissedAt: clock.now().ms),
      );
  await body.addPhoto(fileName: 'front.jpg', takenAt: clock.now(), pose: PhotoPose.front, note: 'Week 1');
  await DriftRecoveryRepository(db, clock).save(
    DailyCheckin(
      day: dayKey(clock.now()),
      sleep: const Duration(hours: 6, minutes: 45),
      energy: 3,
      note: 'Legs heavy',
      soreness: const {'quadriceps': SorenessLevel.sore},
    ),
  );
  final notes = DriftNotesRepository(db, clock);
  await notes.addNote(NoteKind.general, body: 'Deload every 6th week');
  await notes.addNote(NoteKind.exercise, refId: 'wger:bench', body: 'Elbows at 45°', pinned: true);
  await notes.addNote(NoteKind.equipment, refId: machine, body: 'Left handle loose');

  // A workout still in progress, with a running rest timer and an unticked set.
  clock.advance(const Duration(days: 1));
  final s3 = await workouts.startSession();
  final e3 = await workouts.addExercise(s3, 'wger:bench');
  final s3set = (await workouts.getSession(s3))!.exercises.single.sets.single.id;
  await set(s3set, const SetPatch(load: Load(62.5, LoadUnit.kg), reps: 5));
  final pending = await workouts.addSet(e3);
  await workouts.updateSet(pending, const SetPatch(load: Load(62.5, LoadUnit.kg)));
  await workouts.setRestTimer(s3, endsAt: clock.now().add(const Duration(seconds: 90)), total: const Duration(seconds: 90));

  await settings.set(SettingsKeys.defaultUnit, 'lb');
  await settings.set(SettingsKeys.incrementKg, 1.25);
  await settings.set(SettingsKeys.restSeconds, 150);
  await settings.set(SettingsKeys.restAutoStart, false);
}

void main() {
  late FakeClock clock;

  BackupService service(AppDatabase db, {DatabaseLocation? location}) => BackupService(
        db,
        clock: clock,
        loadDataset: () async => fixtureDataset(),
        location: location,
      );

  /// What a user's file holds: export → data.json → zip → unzip → validated data.
  Future<BackupData> roundTripFile(AppDatabase db) async {
    final s = service(db);
    final zip = BackupArchive.pack(BackupService.encode(await s.exportData()));
    return s.validate(BackupArchive.unpack(zip));
  }

  setUp(() => clock = testClock());

  test('round trip: export, restore into an empty database, export again gives identical bytes', () async {
    final source = await seededDb(clock: clock);
    await logRealisticData(source, clock);
    final original = BackupService.encode(await service(source).exportData());
    final backup = await roundTripFile(source);

    final target = memoryDb();
    await service(target).restore(backup);
    final again = BackupService.encode(await service(target).exportData());

    expect(again, original);
    // Spot checks that the data is really there, not just two empty exports.
    expect(backup.count('workout_sets'), greaterThanOrEqualTo(7));
    expect(backup.count('workout_sessions'), 3);
    expect(backup.count('exercise_aliases'), greaterThan(3));
    final workouts = DriftWorkoutRepository(target, clock);
    expect((await workouts.getActive())!.restTimerEndsAt, isNotNull);
    expect(await workouts.watchTrash().first, hasLength(1));
    final lb = await target.customSelect("SELECT load_kg FROM workout_sets WHERE load_unit = 'lb' AND reps = 8").getSingle();
    expect(lb.read<double>('load_kg'), closeTo(97.5 * kgPerLb, 1e-9), reason: 'generated column recomputed');
    expect((await DriftSettingsRepository(target).get()).defaultUnit, LoadUnit.lb);
    await source.close();
    await target.close();
  });

  test('the generated load_kg column is not exported', () async {
    final db = await seededDb(clock: clock);
    final data = await service(db).exportData();
    final sets = (data['tables']! as Map<String, Object?>)['workout_sets']! as List;
    expect(sets, isEmpty);
    expect(BackupService.storedColumns(db.workoutSets).map((c) => c.name), isNot(contains('load_kg')));
    await db.close();
  });

  test('restore replaces existing data completely', () async {
    final source = await seededDb(clock: clock);
    await logRealisticData(source, clock);
    final backup = await roundTripFile(source);

    final target = await seededDb(clock: clock);
    final other = DriftWorkoutRepository(target, clock);
    final extra = await other.startSession(title: 'Only on this phone');
    await other.addExercise(extra, 'wger:pullup');
    await DriftOrganizationRepository(target, clock).setFavorite('wger:pullup', favorite: true);

    await service(target).restore(backup);
    expect(
      BackupService.encode(await service(target).exportData()),
      BackupService.encode(await service(source).exportData()),
    );
    expect(await other.getSession(extra), isNull);
    await source.close();
    await target.close();
  });

  group('refuses bad files and leaves data untouched', () {
    late AppDatabase db;
    late String before;
    late Map<String, Object?> good;

    setUp(() async {
      db = await seededDb(clock: clock);
      await logRealisticData(db, clock);
      before = BackupService.encode(await service(db).exportData());
      good = jsonDecode(before) as Map<String, Object?>;
    });
    tearDown(() => db.close());

    Map<String, Object?> copy() => jsonDecode(jsonEncode(good)) as Map<String, Object?>;
    Map<String, Object?> tables(Map<String, Object?> j) => j['tables']! as Map<String, Object?>;

    Future<void> expectRefused(FutureOr<Object?> Function() attempt, BackupProblem problem) async {
      await expectLater(
        Future<Object?>.sync(attempt),
        throwsA(isA<BackupException>().having((e) => e.problem, 'problem', problem)),
      );
      expect(BackupService.encode(await service(db).exportData()), before);
    }

    test('not a zip', () => expectRefused(() => BackupArchive.unpack(utf8.encode('hello')), BackupProblem.unreadable));

    test('a zip without data.json', () async {
      final zip = BackupArchive.pack('{}');
      // Rename the entry by rebuilding the archive bytes with a different name.
      final renamed = utf8.decode(zip, allowMalformed: true).contains('data.json');
      expect(renamed, isTrue);
      final bytes = List<int>.from(zip);
      final name = utf8.encode('data.json');
      for (var i = 0; i <= bytes.length - name.length; i++) {
        var match = true;
        for (var j = 0; j < name.length; j++) {
          if (bytes[i + j] != name[j]) {
            match = false;
            break;
          }
        }
        if (match) bytes[i] = 'x'.codeUnitAt(0);
      }
      await expectRefused(() => BackupArchive.unpack(bytes), BackupProblem.missingData);
    });

    test('malformed json', () => expectRefused(() => BackupArchive.unpack(BackupArchive.pack('{"app": ')), BackupProblem.malformed));

    test('another app', () => expectRefused(() => service(db).validate(copy()..['app'] = 'strong'), BackupProblem.notSetwise));

    test('a newer schema', () => expectRefused(
          () => service(db).validate(copy()..['schemaVersion'] = AppDatabase.currentSchemaVersion + 1),
          BackupProblem.newerSchema,
        ));

    test('a newer backup format', () => expectRefused(
          () => service(db).validate(copy()..['formatVersion'] = backupFormatVersion + 1),
          BackupProblem.unsupportedFormat,
        ));

    test('an unknown table', () {
      final j = copy();
      tables(j)['spaceships'] = [];
      return expectRefused(() => service(db).validate(j), BackupProblem.unknownTable);
    });

    test('an unknown column', () {
      final j = copy();
      ((tables(j)['gyms']! as List).first as Map<String, Object?>)['colour'] = 'red';
      return expectRefused(() => service(db).validate(j), BackupProblem.unknownColumn);
    });

    test('rows that are not objects', () {
      final j = copy();
      tables(j)['gyms'] = ['not a row'];
      return expectRefused(() => service(db).validate(j), BackupProblem.malformed);
    });

    test('a broken reference rolls the whole restore back', () async {
      final j = copy();
      final se = (tables(j)['session_exercises']! as List).first as Map<String, Object?>;
      se['exercise_id'] = 'wger:does-not-exist';
      final data = service(db).validate(j); // well-formed, so validation passes
      await expectRefused(() => service(db).restore(data), BackupProblem.integrity);
    });

    test('a missing required value rolls the whole restore back', () async {
      final j = copy();
      ((tables(j)['gyms']! as List).first as Map<String, Object?>)['name'] = null;
      final data = service(db).validate(j);
      await expectRefused(() => service(db).restore(data), BackupProblem.integrity);
    });
  });

  test('an older backup gets the current bundled dataset after restore', () async {
    final source = await seededDb(clock: clock);
    final j = jsonDecode(BackupService.encode(await service(source).exportData())) as Map<String, Object?>;
    final meta = ((j['tables']! as Map<String, Object?>)['dataset_meta']! as List).cast<Map<String, Object?>>();
    meta.firstWhere((r) => r['key'] == 'version')['value'] = 'test-0';

    final target = memoryDb();
    await service(target).restore(service(target).validate(j));
    expect(await DatasetSeeder(target).storedVersion(), 'test-1');
    await source.close();
    await target.close();
  });

  test('keeps a safety copy of the current database before restoring', () async {
    final dir = Directory.systemTemp.createTempSync('setwise_backup_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final location = DatabaseLocation(dir);
    final db = AppDatabase(NativeDatabase(location.file));
    await DatasetSeeder(db, clock: clock).seed(fixtureDataset());
    await DriftSettingsRepository(db).set(SettingsKeys.restSeconds, 45);
    final empty = memoryDb();
    await DatasetSeeder(empty, clock: clock).seed(fixtureDataset());
    final backup = await roundTripFile(empty);

    final copy = await service(db, location: location).restore(backup);
    expect(copy, isNotNull);
    expect(p.basename(copy!.path), startsWith('pre-restore-'));
    expect((await DriftSettingsRepository(db).get()).restSeconds, 90, reason: 'restored data has no setting');

    final saved = AppDatabase(NativeDatabase(copy));
    expect((await DriftSettingsRepository(saved).get()).restSeconds, 45, reason: 'the copy holds the old data');
    await saved.close();
    await db.close();
    await empty.close();
  });

  test('the realistic data fills every table, so the round trip covers all of them', () async {
    final db = await seededDb(clock: clock);
    await logRealisticData(db, clock);
    final data = await service(db).exportData();
    final tables = data['tables']! as Map<String, Object?>;
    final empty = [
      for (final MapEntry(:key, :value) in tables.entries)
        if ((value! as List).isEmpty) key,
    ];
    expect(empty, isEmpty);
    final missing = [
      for (final t in db.allTables)
        if (!tables.containsKey(t.actualTableName) && !BackupService.deviceTables.contains(t.actualTableName))
          t.actualTableName,
    ];
    expect(missing, isEmpty);
    await db.close();
  });

  group('Health Connect sync state stays on the phone (D20)', () {
    test('is not exported', () async {
      final db = await seededDb(clock: clock);
      await logRealisticData(db, clock);
      final data = await service(db).exportData();
      final tables = data['tables']! as Map<String, Object?>;
      expect(tables.keys, isNot(contains('health_deletions')));
      for (final row in tables['body_measurements']! as List) {
        expect((row as Map).keys, isNot(contains('exported_version')));
      }
      await db.close();
    });

    test('a restore tombstones exported readings the backup does not bring back, and keeps pending ones', () async {
      final source = await seededDb(clock: clock);
      await logRealisticData(source, clock);
      final backup = service(source).validate(await service(source).exportData());

      final target = await seededDb(clock: clock);
      final body = DriftBodyRepository(target, clock);
      final mine = await body.addMeasurement('body_weight', value: 90, at: clock.now());
      await target.customStatement('UPDATE body_measurements SET exported_version = 1');
      await target.into(target.healthDeletions).insert(HealthDeletionsCompanion.insert(clientRecordId: 'pending', deletedAt: 1));
      await service(target).restore(backup);

      final tombstones = (await target.select(target.healthDeletions).get()).map((r) => r.clientRecordId);
      expect(tombstones, unorderedEquals([mine, 'pending']));
      final restored = await target.select(target.bodyMeasurements).get();
      expect(restored.map((r) => r.exportedVersion), everyElement(isNull), reason: 'offered to this phone again');
      expect(restored.singleWhere((r) => r.id == 'hc-reading').source, 'health_connect');
      expect(await target.select(target.insightDismissals).get(), hasLength(1));
      await source.close();
      await target.close();
    });
  });

  test('a v1 backup restores into v2 and gets the built-in measurement types back', () async {
    final source = await seededDb(clock: clock);
    await logRealisticData(source, clock);
    final json = await service(source).exportData();
    // What a v1 build wrote: schema 1, none of the Phase 4 tables.
    final v1Tables = {
      for (final MapEntry(:key, :value) in (json['tables']! as Map<String, Object?>).entries)
        if (!_v2Tables.contains(key)) key: value,
    };
    final backup = service(source).validate({...json, 'schemaVersion': 1, 'tables': v1Tables});
    final target = memoryDb();
    await service(target).restore(backup);
    final types = await target.select(target.measurementTypes).get();
    expect(types.map((t) => t.id), containsAll(builtinMeasurementTypes.map((t) => t.id)));
    expect(await target.select(target.workoutTemplates).get(), isEmpty);
    expect(await target.select(target.workoutSessions).get(), hasLength(3));
    await source.close();
    await target.close();
  });

  group('photos', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('setwise-backup-photos'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('travel in the zip and replace the photos on restore', () async {
      final source = await seededDb(clock: clock);
      final sourcePhotos = PhotoStore(Directory(p.join(dir.path, 'a', 'photos')));
      final front = await sourcePhotos.importFile((File(p.join(dir.path, 'f.jpg'))..writeAsBytesSync([1, 2, 3])).path);
      sourcePhotos.directory.childFile('orphan.jpg').writeAsBytesSync([9]); // no row: not exported
      await DriftBodyRepository(source, clock).addPhoto(fileName: front, takenAt: clock.now());
      final files = _DirFiles(Directory(p.join(dir.path, 'out')));
      await BackupController(service(source), files, sourcePhotos).exportAndShare();

      final target = memoryDb();
      final targetPhotos = PhotoStore(Directory(p.join(dir.path, 'b', 'photos')));
      targetPhotos.directory.createSync(recursive: true);
      targetPhotos.directory.childFile('old.jpg').writeAsBytesSync([7]);
      final controller = BackupController(service(target), files, targetPhotos);
      final pending = controller.open(files.shared!.path);
      expect(pending.photoCount, 1);
      await controller.restore(pending);

      expect(targetPhotos.list(), [front]);
      expect(targetPhotos.file(front).readAsBytesSync(), [1, 2, 3]);
      expect((await target.select(target.progressPhotos).get()).single.fileName, front);
      expect(targetPhotos.stagingDirectory.existsSync(), isFalse);
      await source.close();
      await target.close();
    });

    test('a failed restore leaves the current photos alone', () async {
      final source = await seededDb(clock: clock);
      final sourcePhotos = PhotoStore(Directory(p.join(dir.path, 'a', 'photos')));
      final name = await sourcePhotos.importFile((File(p.join(dir.path, 'f.jpg'))..writeAsBytesSync([1])).path);
      await DriftBodyRepository(source, clock).addPhoto(fileName: name, takenAt: clock.now());
      final data = await service(source).exportData();
      // A reading whose measurement type is missing: the restore must fail and roll back.
      ((data['tables']! as Map<String, Object?>)['body_measurements']! as List).add({
        'id': 'm1',
        'type_id': 'nope',
        'measured_at': 1,
        'utc_offset_minutes': 0,
        'value': 1.0,
        'note': null,
        'created_at': 1,
        'updated_at': 1,
      });
      final zip = File(p.join(dir.path, 'bad.zip'));
      await BackupArchive.write(zip, BackupService.encode(data), photos: [sourcePhotos.file(name)]);

      final target = await seededDb(clock: clock);
      final targetPhotos = PhotoStore(Directory(p.join(dir.path, 'b', 'photos')));
      targetPhotos.directory.createSync(recursive: true);
      targetPhotos.directory.childFile('mine.jpg').writeAsBytesSync([7]);
      final controller = BackupController(service(target), _DirFiles(dir), targetPhotos);
      await expectLater(controller.restore(controller.open(zip.path)), throwsA(isA<BackupException>()));
      expect(targetPhotos.list(), ['mine.jpg']);
      expect(targetPhotos.stagingDirectory.existsSync(), isFalse);
      await source.close();
      await target.close();
    });

    test('entries that are not plain photo names are refused', () async {
      final zip = File(p.join(dir.path, 'evil.zip'));
      final archive = Archive()
        ..addFile(
          ArchiveFile.string(
            backupDataFile,
            BackupService.encode(await service(await seededDb(clock: clock)).exportData()),
          ),
        )
        ..addFile(ArchiveFile.bytes('photos/../../escape.jpg', [1]));
      zip.writeAsBytesSync(ZipEncoder().encodeBytes(archive));
      expect(
        () => BackupArchive.open(zip.path),
        throwsA(isA<BackupException>().having((e) => e.problem, 'problem', BackupProblem.malformed)),
      );
    });
  });

  test('file name uses the local date', () {
    clock.current = DateTime(2026, 11, 5, 23, 30);
    final db = memoryDb();
    expect(service(db).fileName(), 'setwise-backup-2026-11-05.zip');
    return db.close();
  });
}

const _v2Tables = {
  'template_folders',
  'workout_templates',
  'template_exercises',
  'template_sets',
  'collections',
  'collection_items',
  'tags',
  'exercise_tags',
  'measurement_types',
  'body_measurements',
  'progress_photos',
  'daily_checkins',
  'soreness_entries',
  'notes',
};

/// Backup files in a plain folder, for tests.
class _DirFiles implements BackupFiles {
  _DirFiles(this.dir);

  final Directory dir;
  File? shared;

  @override
  Future<File> exportFile(String fileName) async {
    dir.createSync(recursive: true);
    return File(p.join(dir.path, fileName));
  }

  @override
  Future<void> share(File zip) async => shared = zip;

  @override
  Future<String?> pick() async => shared?.path;
}

extension on Directory {
  File childFile(String name) => File(p.join(path, name));
}
