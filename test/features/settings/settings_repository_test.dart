import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/database/app_database.dart';
import 'package:setwise/core/units/load.dart';
import 'package:setwise/features/settings/data/drift_settings_repository.dart';
import 'package:setwise/features/settings/domain/settings.dart';

import '../../helpers/db.dart';

void main() {
  test('defaults when nothing is stored', () async {
    final db = memoryDb();
    final s = await DriftSettingsRepository(db).get();
    expect(s.defaultUnit, LoadUnit.kg);
    expect(s.incrementFor(LoadUnit.kg), 2.5);
    expect(s.incrementFor(LoadUnit.lb), 5);
    expect(s.incrementFor(LoadUnit.level), 1);
    expect(s.restSeconds, 90);
    expect(s.restAutoStart, isTrue);
    expect(s.restNotify, isFalse);
    expect(s.themeMode, ThemeMode.system);
    await db.close();
  });

  test('stores and watches every setting', () async {
    final db = memoryDb();
    final repo = DriftSettingsRepository(db);
    await repo.set(SettingsKeys.defaultUnit, 'lb');
    await repo.set(SettingsKeys.incrementKg, 1.25);
    await repo.set(SettingsKeys.incrementLb, 2.5);
    await repo.set(SettingsKeys.restSeconds, 120);
    await repo.set(SettingsKeys.restAutoStart, false);
    await repo.set(SettingsKeys.restNotify, true);
    await repo.set(SettingsKeys.themeMode, 'dark');
    await repo.set(SettingsKeys.keepScreenOn, true);
    final s = await repo.watch().first;
    expect(
      [s.defaultUnit, s.incrementKg, s.incrementLb, s.restSeconds, s.restAutoStart, s.restNotify, s.themeMode, s.keepScreenOn],
      [LoadUnit.lb, 1.25, 2.5, 120, false, true, ThemeMode.dark, true],
    );
    await db.close();
  });

  test('a value of the wrong type falls back to the default instead of crashing', () async {
    final AppDatabase db = memoryDb();
    final repo = DriftSettingsRepository(db);
    await repo.set(SettingsKeys.restAutoStart, 'yes');
    await repo.set(SettingsKeys.themeMode, 'purple');
    await repo.set(SettingsKeys.defaultUnit, 'stone');
    final s = await repo.get();
    expect(s.restAutoStart, isTrue);
    expect(s.themeMode, ThemeMode.system);
    expect(s.defaultUnit, LoadUnit.kg);
    await db.close();
  });

  group('Phase 5 settings', () {
    test('defaults: everything optional is off, insights on', () async {
      final db = memoryDb();
      final s = await DriftSettingsRepository(db).get();
      expect(s.healthEnabled, isFalse);
      expect(s.healthLastSyncMs, isNull);
      expect(s.workoutReminderEnabled, isFalse);
      expect(s.workoutReminderDays, {DateTime.monday, DateTime.wednesday, DateTime.friday});
      expect(s.workoutReminderMinutes, 18 * 60);
      expect(s.checkinReminderEnabled, isFalse);
      expect(s.checkinReminderMinutes, 8 * 60);
      expect(s.insightsEnabled, isTrue);
      await db.close();
    });

    test('stores reminders, Health Connect and insights', () async {
      final db = memoryDb();
      final repo = DriftSettingsRepository(db);
      await repo.set(SettingsKeys.healthEnabled, true);
      await repo.set(SettingsKeys.healthLastSync, 1234);
      await repo.set(SettingsKeys.workoutReminderEnabled, true);
      await repo.set(SettingsKeys.workoutReminderDays, formatWeekdays({7, 2}));
      await repo.set(SettingsKeys.workoutReminderMinutes, 6 * 60 + 30);
      await repo.set(SettingsKeys.checkinReminderEnabled, true);
      await repo.set(SettingsKeys.checkinReminderMinutes, 21 * 60);
      await repo.set(SettingsKeys.insightsEnabled, false);
      final s = await repo.get();
      expect(s.healthEnabled, isTrue);
      expect(s.healthLastSyncMs, 1234);
      expect(s.workoutReminderEnabled, isTrue);
      expect(s.workoutReminderDays, {DateTime.tuesday, DateTime.sunday});
      expect(s.workoutReminderMinutes, 390);
      expect(s.checkinReminderEnabled, isTrue);
      expect(s.checkinReminderMinutes, 1260);
      expect(s.insightsEnabled, isFalse);
      await db.close();
    });

    test('weekdays and times out of range are cleaned up', () async {
      expect(parseWeekdays('0, 1,8,x, 7'), {1, 7});
      expect(parseWeekdays(''), isEmpty);
      expect(formatWeekdays({5, 1, 3}), '1,3,5');
      final db = memoryDb();
      final repo = DriftSettingsRepository(db);
      await repo.set(SettingsKeys.workoutReminderMinutes, 24 * 60);
      await repo.set(SettingsKeys.checkinReminderMinutes, -5);
      final s = await repo.get();
      expect(s.workoutReminderMinutes, 18 * 60);
      expect(s.checkinReminderMinutes, 8 * 60);
      await db.close();
    });
  });
}
