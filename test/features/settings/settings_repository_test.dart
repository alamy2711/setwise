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
}
