import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/database/app_database.dart';
import 'package:setwise/core/database/seed/dataset_seeder.dart';
import 'package:setwise/core/units/load.dart';
import 'package:setwise/features/workout/data/drift_workout_repository.dart';
import 'package:setwise/features/workout/domain/workout.dart';

import '../../helpers/db.dart';

/// D7: every change is on disk the moment it is made. A workout survives the process dying with
/// the database still open (no close, no checkpoint), the way an OS kill or crash leaves it.
void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('setwise_resume_'));
  tearDown(() => dir.deleteSync(recursive: true));

  AppDatabase open(File f) {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    return AppDatabase(NativeDatabase(f, setup: (db) => db.execute('PRAGMA journal_mode = WAL')));
  }

  test('an active workout, its sets and its rest timer survive an abandoned connection', () async {
    final file = File('${dir.path}/setwise.sqlite');
    final clock = testClock();

    final first = open(file);
    await DatasetSeeder(first, clock: clock).seed(fixtureDataset());
    final repo = DriftWorkoutRepository(first, clock);
    final s = await repo.startSession(title: 'Push');
    final se = await repo.addExercise(s, 'wger:bench');
    final setA = (await repo.getSession(s))!.exercises.single.sets.single.id;
    await repo.completeSet(setA, patch: const SetPatch(load: Load(60, LoadUnit.kg), reps: 8));
    final setB = await repo.addSet(se);
    await repo.updateSet(setB, const SetPatch(load: Load(62.5, LoadUnit.kg))); // mid-edit
    final restEnds = clock.now().add(const Duration(seconds: 90));
    await repo.setRestTimer(s, endsAt: restEnds, total: const Duration(seconds: 90));
    // No finish, no close: the "process" ends here.

    final second = open(file);
    final resumed = (await DriftWorkoutRepository(second, clock).getActive())!;
    expect(resumed.id, s);
    expect(resumed.title, 'Push');
    expect(resumed.isActive, isTrue);
    final sets = resumed.exercises.single.sets;
    expect(sets.map((x) => (x.load?.value, x.reps, x.completed)), [(60, 8, true), (62.5, null, false)]);
    expect(resumed.restTimerEndsAt, restEnds);

    // The one-active rule still holds after the restart.
    await expectLater(DriftWorkoutRepository(second, clock).startSession(), throwsA(isA<ActiveSessionExists>()));
    await second.close();
    await first.close();
  });
}
