import 'package:flutter/material.dart' show ThemeMode;

import '../../../core/units/load.dart';
import '../../body/domain/body.dart';
import '../../organization/domain/organization.dart';
import '../../progress/domain/e1rm.dart';

/// User preferences, stored in the database (D9) so they are part of every backup.
class Settings {
  const Settings({
    this.defaultUnit = LoadUnit.kg,
    this.incrementKg = 2.5,
    this.incrementLb = 5,
    this.restSeconds = 90,
    this.restAutoStart = true,
    this.restNotify = false,
    this.themeMode = ThemeMode.system,
    this.keepScreenOn = false,
    this.e1rmFormula = E1rmFormula.epley,
    this.lengthUnit = LengthUnit.cm,
    this.librarySort = ExerciseSort.name,
  });

  final LoadUnit defaultUnit;
  final double incrementKg;
  final double incrementLb;
  final int restSeconds;
  final bool restAutoStart;
  final bool restNotify;
  final ThemeMode themeMode;
  final bool keepScreenOn;

  /// How estimated one-rep maxes are calculated everywhere in Progress.
  final E1rmFormula e1rmFormula;

  /// How body measurements of length are shown and entered (stored in cm).
  final LengthUnit lengthUnit;

  /// The library's order.
  final ExerciseSort librarySort;

  /// Units for body measurements: mass follows the default load unit.
  MeasurementUnits get measurementUnits => MeasurementUnits(mass: defaultUnit, length: lengthUnit);

  /// The +/− step for [unit] when the equipment doesn't set its own.
  double incrementFor(LoadUnit unit) => switch (unit) {
        LoadUnit.kg => incrementKg,
        LoadUnit.lb => incrementLb,
        LoadUnit.level => 1,
      };

  static Settings fromMap(Map<String, Object?> m) {
    const d = Settings();
    T read<T>(String key, T fallback) {
      final v = m[key];
      return v is T ? v : fallback;
    }

    double readNum(String key, double fallback) => (m[key] as num?)?.toDouble() ?? fallback;

    return Settings(
      defaultUnit: switch (m[SettingsKeys.defaultUnit]) {
        'lb' => LoadUnit.lb,
        _ => d.defaultUnit,
      },
      incrementKg: readNum(SettingsKeys.incrementKg, d.incrementKg),
      incrementLb: readNum(SettingsKeys.incrementLb, d.incrementLb),
      restSeconds: (m[SettingsKeys.restSeconds] as num?)?.toInt() ?? d.restSeconds,
      restAutoStart: read(SettingsKeys.restAutoStart, d.restAutoStart),
      restNotify: read(SettingsKeys.restNotify, d.restNotify),
      themeMode: ThemeMode.values.firstWhere(
        (t) => t.name == m[SettingsKeys.themeMode],
        orElse: () => d.themeMode,
      ),
      keepScreenOn: read(SettingsKeys.keepScreenOn, d.keepScreenOn),
      e1rmFormula: E1rmFormula.fromDb(m[SettingsKeys.e1rmFormula]),
      lengthUnit: LengthUnit.fromDb(m[SettingsKeys.lengthUnit]),
      librarySort: ExerciseSort.fromDb(m[SettingsKeys.librarySort]),
    );
  }
}

abstract final class SettingsKeys {
  static const defaultUnit = 'unit.default';
  static const incrementKg = 'increment.kg';
  static const incrementLb = 'increment.lb';
  static const restSeconds = 'rest.seconds';
  static const restAutoStart = 'rest.autoStart';
  static const restNotify = 'rest.notify';
  static const themeMode = 'theme.mode';
  static const keepScreenOn = 'workout.keepScreenOn';
  static const e1rmFormula = 'progress.e1rmFormula';
  static const lengthUnit = 'unit.length';
  static const librarySort = 'library.sort';
}

abstract interface class SettingsRepository {
  Stream<Settings> watch();
  Future<Settings> get();

  /// [value] must be JSON-encodable (String, num, bool).
  Future<void> set(String key, Object value);
}
