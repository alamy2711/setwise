import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/database/app_database.dart';
import 'package:setwise/core/time/clock.dart';
import 'package:setwise/features/recovery/data/drift_recovery_repository.dart';
import 'package:setwise/features/recovery/domain/recovery.dart';
import 'package:setwise/features/reminders/application/reminder_service.dart';
import 'package:setwise/features/reminders/data/drift_reminder_source.dart';
import 'package:setwise/features/reminders/domain/reminders.dart';
import 'package:setwise/features/settings/data/drift_settings_repository.dart';
import 'package:setwise/features/settings/domain/settings.dart';
import 'package:setwise/features/workout/data/drift_workout_repository.dart';

import '../../helpers/db.dart';

/// Keeps what a real notification system would: pending notifications by id.
class FakeReminderGateway implements ReminderGateway {
  final pending = <int, PlannedReminder>{};
  final taps$ = StreamController<ReminderKind>.broadcast();
  ReminderKind? launch;
  int replaced = 0;
  bool fail = false;

  @override
  Future<void> replace(List<PlannedReminder> plan, ReminderText text) async {
    if (fail) throw StateError('plugin failed');
    replaced++;
    await cancelAll();
    for (final r in plan) {
      pending[r.id] = r;
    }
  }

  @override
  Future<void> cancelAll() async {
    if (fail) throw StateError('plugin failed');
    pending.removeWhere((id, _) => isReminderId(id));
  }

  @override
  Stream<ReminderKind> get taps => taps$.stream;

  @override
  Future<ReminderKind?> launchedFrom() async => launch;
}

const _text = ReminderText(
  channel: 'Reminders',
  workoutTitle: 'Training day',
  workoutBody: 'Your log is ready when you are.',
  checkinTitle: 'Check-in',
  checkinBody: 'How did you sleep?',
);

void main() {
  late AppDatabase db;
  late FakeClock clock; // Monday 2 March 2026, 18:00
  late FakeReminderGateway gateway;
  late DriftSettingsRepository settings;
  late DriftWorkoutRepository workouts;
  late DriftRecoveryRepository recovery;
  late ReminderService service;
  late List<ReminderKind> opened;

  setUp(() async {
    clock = testClock();
    db = await seededDb(clock: clock);
    gateway = FakeReminderGateway();
    settings = DriftSettingsRepository(db);
    workouts = DriftWorkoutRepository(db, clock);
    recovery = DriftRecoveryRepository(db, clock);
    opened = [];
    service = ReminderService(
      source: DriftReminderSource(db),
      settings: settings,
      gateway: gateway,
      clock: clock,
      text: () => _text,
      open: (kind) async => opened.add(kind),
      debounce: const Duration(milliseconds: 10),
    );
  });
  tearDown(() async {
    service.dispose();
    await gateway.taps$.close();
    await db.close();
  });

  /// Waits for the watchers and the debounced re-plan to catch up.
  Future<void> until(bool Function() done) async {
    for (var i = 0; i < 200 && !done(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    await service.replan(); // and for any re-plan still queued
    expect(done(), isTrue);
  }

  final today = DateTime(2026, 3, 2);
  int workoutToday() => reminderId(ReminderKind.workout, today);
  int checkinToday() => reminderId(ReminderKind.checkin, today);

  Future<void> enableWorkouts() async {
    await settings.set(SettingsKeys.workoutReminderMinutes, 19 * 60);
    await settings.set(SettingsKeys.workoutReminderEnabled, true);
  }

  test('nothing is scheduled while reminders are off', () async {
    await service.start();
    expect(gateway.pending, isEmpty);
  });

  test('turning the workout reminder on schedules the chosen days; turning it off cancels them', () async {
    await service.start();
    await enableWorkouts();
    await until(() => gateway.pending.isNotEmpty);
    final plan = gateway.pending.values.toList()..sort((a, b) => a.at.compareTo(b.at));
    expect(plan.first.at, DateTime(2026, 3, 2, 19));
    expect(plan.map((r) => r.at.weekday).toSet(), {DateTime.monday, DateTime.wednesday, DateTime.friday});
    expect(plan, hasLength(6));

    await settings.set(SettingsKeys.workoutReminderDays, formatWeekdays({DateTime.tuesday}));
    await until(() => gateway.pending.length == 2);
    expect(gateway.pending.values.every((r) => r.at.weekday == DateTime.tuesday), isTrue);

    await settings.set(SettingsKeys.workoutReminderEnabled, false);
    await until(() => gateway.pending.isEmpty);
  });

  test("starting and finishing a workout today removes today's reminder", () async {
    await enableWorkouts();
    await service.start();
    expect(gateway.pending.keys, contains(workoutToday()));

    final id = await workouts.startSession();
    await until(() => !gateway.pending.containsKey(workoutToday()));
    expect(gateway.pending, hasLength(5), reason: 'only today is skipped');

    await workouts.finishSession(id);
    await service.resumed();
    expect(gateway.pending.keys, isNot(contains(workoutToday())));
    expect(gateway.pending, hasLength(5));

    // Trashing the only workout of the day brings the reminder back.
    await workouts.moveToTrash(id);
    await until(() => gateway.pending.containsKey(workoutToday()));
  });

  test("saving today's check-in removes today's check-in reminder", () async {
    await settings.set(SettingsKeys.checkinReminderMinutes, 20 * 60);
    await settings.set(SettingsKeys.checkinReminderEnabled, true);
    await service.start();
    expect(gateway.pending.keys, contains(checkinToday()));
    expect(gateway.pending, hasLength(reminderHorizonDays));

    await recovery.save(DailyCheckin(day: dayKey(clock.now()), energy: 4));
    await until(() => !gateway.pending.containsKey(checkinToday()));
    expect(gateway.pending, hasLength(reminderHorizonDays - 1));
  });

  test('re-planning is idempotent', () async {
    await enableWorkouts();
    await settings.set(SettingsKeys.checkinReminderEnabled, true);
    await service.start();
    final first = Map.of(gateway.pending);
    await service.resumed();
    await service.resumed();
    expect(gateway.pending, first);
    expect(gateway.replaced, 3);

    // An unchanged plan isn't scheduled again when only a watcher fired.
    await settings.set(SettingsKeys.restSeconds, 120);
    await service.replan();
    expect(gateway.replaced, 3);
    expect(gateway.pending, first);
  });

  test('a new day re-plans on resume', () async {
    await enableWorkouts();
    await service.start();
    clock.current = DateTime(2026, 3, 3, 9);
    await service.resumed();
    expect(gateway.pending.keys, isNot(contains(workoutToday())));
    expect(gateway.pending.values.map((r) => r.at).reduce((a, b) => a.isBefore(b) ? a : b), DateTime(2026, 3, 4, 19));
  });

  test('tapped reminders open their target, warm or from a cold start', () async {
    gateway.launch = ReminderKind.checkin;
    await service.start();
    expect(opened, [ReminderKind.checkin]);
    gateway.taps$.add(ReminderKind.workout);
    await Future<void>.delayed(Duration.zero);
    expect(opened, [ReminderKind.checkin, ReminderKind.workout]);
  });

  test('a failing plugin never throws out of the service', () async {
    await enableWorkouts();
    gateway.fail = true;
    await service.start();
    await service.resumed();
    gateway.fail = false;
    await service.resumed();
    expect(gateway.pending, isNotEmpty);
  });
}
