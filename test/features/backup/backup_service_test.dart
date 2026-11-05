import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:setwise/core/database/app_database.dart';
import 'package:setwise/core/database/connection.dart';
import 'package:setwise/core/database/seed/dataset_seeder.dart';
import 'package:setwise/core/time/clock.dart';
import 'package:setwise/core/units/load.dart';
import 'package:setwise/features/backup/data/backup_archive.dart';
import 'package:setwise/features/backup/data/backup_service.dart';
import 'package:setwise/features/backup/domain/backup.dart';
import 'package:setwise/features/equipment/data/drift_equipment_repository.dart';
import 'package:setwise/features/equipment/domain/equipment.dart';
import 'package:setwise/features/exercises/data/drift_exercise_repository.dart';
import 'package:setwise/features/exercises/domain/exercise.dart';
import 'package:setwise/features/exercises/domain/tracking_type.dart';
import 'package:setwise/features/organization/data/drift_organization_repository.dart';
import 'package:setwise/features/settings/data/drift_settings_repository.dart';
import 'package:setwise/features/settings/domain/settings.dart';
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

  test('file name uses the local date', () {
    clock.current = DateTime(2026, 11, 5, 23, 30);
    final db = memoryDb();
    expect(service(db).fileName(), 'setwise-backup-2026-11-05.zip');
    return db.close();
  });
}
