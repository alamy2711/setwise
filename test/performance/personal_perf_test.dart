// Phase 4 queries over the 5-year synthetic history, against the same 100 ms budget as analytics.
// The ones that matter most are re-run while a workout is logged (template list, smart picker
// usage) or every time the library opens (all-time usage for its sort).
@Tags(['performance'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/database/app_database.dart';
import 'package:setwise/core/time/clock.dart';
import 'package:setwise/features/dev_catalog/data/synthetic_history.dart';
import 'package:setwise/features/notes/data/drift_notes_repository.dart';
import 'package:setwise/features/organization/data/drift_organization_repository.dart';
import 'package:setwise/features/templates/data/drift_template_repository.dart';
import 'package:setwise/features/workout/data/drift_workout_repository.dart';

import '../helpers/db.dart';

const budgetMs = 100;

void main() {
  late AppDatabase db;
  late FakeClock clock;
  late DriftTemplateRepository templates;
  final today = DateTime(2026, 3, 2);

  setUpAll(() async {
    clock = FakeClock(today);
    db = await seededDb(clock: clock);
    await generateSyntheticHistory(db, end: today);
    templates = DriftTemplateRepository(db, clock);
    // A realistic template library: 12 templates of 6 exercises, each used for a few workouts.
    final exerciseIds = [
      for (final r in await db.customSelect('SELECT DISTINCT exercise_id AS id FROM session_exercises LIMIT 24').get())
        r.read<String>('id'),
    ];
    final sessions = [
      for (final r in await db.customSelect('SELECT id FROM workout_sessions ORDER BY started_at LIMIT 600').get())
        r.read<String>('id'),
    ];
    for (var t = 0; t < 12; t++) {
      final id = await templates.createTemplate(name: 'Template $t');
      for (var e = 0; e < 6; e++) {
        await templates.addExercise(id, exerciseIds[(t + e) % exerciseIds.length]);
      }
      for (var s = t; s < sessions.length; s += 12) {
        await db.customStatement('UPDATE workout_sessions SET template_id = ? WHERE id = ?', [id, sessions[s]]);
      }
    }
  });
  tearDownAll(() => db.close());

  Future<T> timed<T>(String name, Future<T> Function() body) async {
    await body(); // warm the statement cache, as a running app would have
    final sw = Stopwatch()..start();
    final result = await body();
    sw.stop();
    // ignore: avoid_print
    print('${name.padRight(40)} ${sw.elapsedMilliseconds.toString().padLeft(4)} ms');
    expect(sw.elapsedMilliseconds, lessThan(budgetMs), reason: name);
    return result;
  }

  test('Phase 4 queries stay under budget', () async {
    final org = DriftOrganizationRepository(db, clock);
    final list = await timed('template list (re-run while logging)', () => templates.watchTemplates().first);
    expect(list, hasLength(12));
    expect(list.first.timesUsed, greaterThan(0));
    await timed('one template', () => templates.getTemplate(list.first.id));
    await timed('all-time usage (library sort)', () => org.watchAllTimeUsage().first);
    await timed('90-day usage (smart picker)', () => org.watchUsage().first);
    await timed('notebook: workout notes', () => DriftNotesRepository(db, clock).watchSessionNotes().first);
    await timed('start a workout from a template', () async {
      final id = await templates.startWorkout(list.first.id);
      await DriftWorkoutRepository(db, clock).discardActive(id);
      return id;
    });
  });
}
