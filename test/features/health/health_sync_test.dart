import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/database/app_database.dart';
import 'package:setwise/core/time/clock.dart';
import 'package:setwise/features/body/data/drift_body_repository.dart';
import 'package:setwise/features/health/application/health_service.dart';
import 'package:setwise/features/health/data/drift_health_sync_store.dart';
import 'package:setwise/features/health/domain/health.dart';
import 'package:setwise/features/settings/data/drift_settings_repository.dart';
import 'package:setwise/features/settings/domain/settings.dart';

import '../../helpers/db.dart';
import 'fake_health_gateway.dart';

void main() {
  late AppDatabase db;
  late FakeClock clock;
  late DriftBodyRepository body;
  late DriftSettingsRepository settings;
  late FakeHealthGateway gateway;
  late HealthSync sync;

  setUp(() async {
    clock = testClock(); // 2 March 2026, 18:00
    db = await seededDb(clock: clock);
    body = DriftBodyRepository(db, clock);
    settings = DriftSettingsRepository(db);
    gateway = FakeHealthGateway();
    sync = HealthSync(
      gateway: gateway,
      store: DriftHealthSyncStore(db, clock),
      settings: settings,
      clock: clock,
      debounce: const Duration(milliseconds: 20),
    );
    await settings.set(SettingsKeys.healthEnabled, true);
  });
  tearDown(() async {
    sync.dispose();
    await db.close();
  });

  Future<List<BodyMeasurementRow>> rows() =>
      (db.select(db.bodyMeasurements)..orderBy([(m) => OrderingTerm(expression: m.measuredAt)])).get();

  Future<List<BodyMeasurementRow>> imported() =>
      (db.select(db.bodyMeasurements)..where((m) => m.source.equals('health_connect'))).get();

  HealthWeightRecord other(String id, double kg, {Duration ago = const Duration(days: 2), String app = 'com.scale'}) =>
      HealthWeightRecord(id: id, time: clock.now().subtract(ago), kg: kg, sourcePackage: app);

  group('export', () {
    test('a new body-weight reading is written with its id and updated_at, then marked', () async {
      final at = clock.now().subtract(const Duration(hours: 3));
      final id = await body.addMeasurement('body_weight', value: 82.4, at: at);
      final status = await sync.syncNow();
      expect(status.problem, isNull);
      final w = gateway.written[id]!;
      final row = (await rows()).single;
      expect(w.kg, 82.4);
      expect(w.version, row.updatedAt);
      expect(w.time, clock.now().subtract(const Duration(hours: 3)));
      expect(row.exportedVersion, row.updatedAt);
      expect((await settings.get()).healthLastSyncMs, clock.now().ms);
    });

    test('an unchanged reading is not written again; an edited one is', () async {
      final id = await body.addMeasurement('body_weight', value: 82.4, at: clock.now());
      await sync.syncNow();
      await sync.syncNow();
      expect(gateway.upserts, 1);

      clock.advance(const Duration(minutes: 5));
      await body.updateMeasurement(id, value: 81.9);
      await sync.syncNow();
      expect(gateway.upserts, 2);
      final row = (await rows()).single;
      expect(gateway.written[id]!.kg, 81.9);
      expect(gateway.written[id]!.version, row.updatedAt);
      expect(row.exportedVersion, row.updatedAt);
    });

    test('other measurement types are never written', () async {
      await body.addMeasurement('waist', value: 84, at: clock.now());
      await body.addMeasurement('body_fat', value: 18, at: clock.now());
      await sync.syncNow();
      expect(gateway.upserts, 0);
      expect((await rows()).every((r) => r.exportedVersion == null), isTrue);
    });

    test('a deleted exported reading has its copy deleted, then its tombstone dropped', () async {
      final id = await body.addMeasurement('body_weight', value: 82.4, at: clock.now());
      await sync.syncNow();
      await body.deleteMeasurement(id);
      expect(await db.select(db.healthDeletions).get(), hasLength(1));

      await sync.syncNow();
      expect(gateway.deleted, [id]);
      expect(gateway.written, isEmpty);
      expect(await db.select(db.healthDeletions).get(), isEmpty);
    });
  });

  group('import', () {
    test('other apps\' weights arrive as read-only readings in kg', () async {
      gateway.records = [other('rec-1', 80.25)];
      await sync.syncNow();
      final row = (await imported()).single;
      expect(row.typeId, 'body_weight');
      expect(row.value, 80.25);
      expect(row.externalId, 'rec-1');
      expect(row.externalOrigin, 'com.scale');
      expect(row.measuredAt, clock.now().subtract(const Duration(days: 2)).ms);
      expect(row.utcOffsetMinutes, clock.now().subtract(const Duration(days: 2)).timeZoneOffset.inMinutes);
      expect(row.exportedVersion, isNull);
      // Read-only: the repository refuses to change it.
      expect(() => body.updateMeasurement(row.id, value: 70), throwsStateError);
    });

    test('a record changed in Health Connect updates the same reading', () async {
      gateway.records = [other('rec-1', 80.25)];
      await sync.syncNow();
      final before = (await imported()).single;
      clock.advance(const Duration(minutes: 1));
      gateway.records = [other('rec-1', 79.8, ago: const Duration(days: 1))];
      await sync.syncNow();
      final after = (await imported()).single;
      expect(after.id, before.id);
      expect(after.value, 79.8);
      expect(after.measuredAt, clock.now().subtract(const Duration(days: 1)).ms);
    });

    test('a record gone from the window is deleted; imported readings outside it stay', () async {
      // An old imported reading, beyond the 30 days Health Connect is re-read for.
      final old = clock.now().subtract(const Duration(days: 45));
      await db.into(db.bodyMeasurements).insert(BodyMeasurementsCompanion.insert(
            id: 'old',
            typeId: 'body_weight',
            measuredAt: old.ms,
            utcOffsetMinutes: 0,
            value: 85,
            createdAt: old.ms,
            updatedAt: old.ms,
            source: const Value('health_connect'),
            externalId: const Value('rec-old'),
          ));
      gateway.records = [other('rec-1', 80.25), other('rec-2', 80.5, ago: const Duration(days: 3))];
      await sync.syncNow();
      expect(await imported(), hasLength(3));

      gateway.records = [other('rec-2', 80.5, ago: const Duration(days: 3))];
      await sync.syncNow();
      expect((await imported()).map((r) => r.externalId).toSet(), {'rec-old', 'rec-2'});
    });

    test('Setwise\'s own records are not imported back', () async {
      await body.addMeasurement('body_weight', value: 82.4, at: clock.now().subtract(const Duration(days: 1)));
      await sync.syncNow();
      await sync.syncNow();
      // The read returned the copy under com.setwise.app.
      expect(gateway.reads, 2);
      expect(await imported(), isEmpty);
      expect(await rows(), hasLength(1));
    });

    test('an empty read is not trusted to remove readings while Setwise\'s own copies are missing too', () async {
      await body.addMeasurement('body_weight', value: 82.4, at: clock.now().subtract(const Duration(days: 1)));
      gateway.records = [other('rec-1', 80.25)];
      await sync.syncNow();
      // Health Connect returns an empty list when a read fails.
      gateway.records = [];
      gateway.written.clear();
      await sync.syncNow();
      expect(await imported(), hasLength(1));
    });
  });

  group('status and triggers', () {
    test('sync off: nothing is read, written or recorded', () async {
      await settings.set(SettingsKeys.healthEnabled, false);
      await body.addMeasurement('body_weight', value: 82.4, at: clock.now());
      gateway.records = [other('rec-1', 80)];
      await sync.start();
      await sync.resumed();
      expect(gateway.calls, 0);
      expect(await imported(), isEmpty);
      expect((await settings.get()).healthLastSyncMs, isNull);
    });

    test('a failed read leaves the database as it was and says so', () async {
      gateway.records = [other('rec-1', 80.25)];
      await sync.syncNow();
      final lastSync = (await settings.get()).healthLastSyncMs;
      clock.advance(const Duration(hours: 1));
      gateway.records = [other('rec-1', 70), other('rec-2', 71)];
      gateway.failWith = const HealthException(HealthProblem.failed, 'boom');
      final status = await sync.syncNow();
      expect(status.problem, HealthProblem.failed);
      expect(sync.status.problem, HealthProblem.failed);
      expect((await imported()).single.value, 80.25);
      expect((await settings.get()).healthLastSyncMs, lastSync);

      // Any other error is reported the same way, and nothing escapes start() or resumed().
      gateway.failWith = StateError('platform');
      await sync.start();
      await sync.resumed();
      expect(sync.status.problem, HealthProblem.failed);
    });

    test('a failed write keeps the reading pending', () async {
      await body.addMeasurement('body_weight', value: 82.4, at: clock.now());
      gateway.failWith = const HealthException(HealthProblem.failed);
      expect((await sync.syncNow()).problem, HealthProblem.failed);
      expect((await rows()).single.exportedVersion, isNull);
      gateway.failWith = null;
      expect((await sync.syncNow()).problem, isNull);
      expect(gateway.written, hasLength(1));
    });

    test('missing permission or Health Connect stops the sync before anything is written', () async {
      await body.addMeasurement('body_weight', value: 82.4, at: clock.now());
      gateway.permitted = false;
      expect((await sync.syncNow()).problem, HealthProblem.permissionMissing);
      gateway.permitted = true;
      gateway.availabilityValue = HealthAvailability.notInstalled;
      expect((await sync.syncNow()).problem, HealthProblem.notInstalled);
      expect(gateway.upserts + gateway.reads, 0);
    });

    test('runs never overlap', () async {
      await body.addMeasurement('body_weight', value: 82.4, at: clock.now());
      final a = sync.syncNow();
      final b = sync.syncNow();
      await Future.wait([a, b]);
      expect(gateway.upserts, 1);
      expect(gateway.reads, 1);
    });

    test('a weight logged while the app is open is synced shortly after', () async {
      await sync.start();
      expect(gateway.reads, 1);
      final id = await body.addMeasurement('body_weight', value: 82.4, at: clock.now());
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(gateway.written.keys, [id]);
      expect(gateway.reads, 2);
      // A waist reading is not a reason to sync.
      await body.addMeasurement('waist', value: 84, at: clock.now());
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(gateway.reads, 2);
    });
  });

  group('turning it on', () {
    setUp(() => settings.set(SettingsKeys.healthEnabled, false));

    test('asks for permission, then stores the setting and syncs', () async {
      gateway.permitted = false;
      await body.addMeasurement('body_weight', value: 82.4, at: clock.now());
      expect(await sync.enable(), isNull);
      expect(gateway.requests, 1);
      expect((await settings.get()).healthEnabled, isTrue);
      await sync.syncNow();
      expect(gateway.written, hasLength(1));
    });

    test('denied or unavailable leaves it off', () async {
      gateway.permitted = false;
      gateway.grantOnRequest = false;
      expect(await sync.enable(), HealthProblem.permissionMissing);
      expect((await settings.get()).healthEnabled, isFalse);

      gateway.availabilityValue = HealthAvailability.notInstalled;
      expect(await sync.enable(), HealthProblem.notInstalled);
      expect(gateway.requests, 1);
      expect((await settings.get()).healthEnabled, isFalse);
    });

    test('turning it off keeps imported readings', () async {
      await settings.set(SettingsKeys.healthEnabled, true);
      gateway.records = [other('rec-1', 80.25)];
      await sync.syncNow();
      await sync.disable();
      expect((await settings.get()).healthEnabled, isFalse);
      expect(await imported(), hasLength(1));
    });
  });

  test('steps summary: today, and the average of the seven full days before it', () {
    final days = lastLocalDays(DateTime(2026, 3, 2, 18), 30);
    expect(days.first, DateTime(2026, 2, 1));
    expect(days.last, DateTime(2026, 3, 2));
    final s = StepsSummary(days: days, counts: [for (var i = 0; i < 30; i++) i == 29 ? 500 : 7000 + i]);
    expect(s.today, 500);
    expect(s.weekAverage, closeTo((7022 + 7023 + 7024 + 7025 + 7026 + 7027 + 7028) / 7, 1e-9));
    expect(s.isEmpty, isFalse);
  });
}
