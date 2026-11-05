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
    this.healthEnabled = false,
    this.healthLastSyncMs,
    this.workoutReminderEnabled = false,
    this.workoutReminderDays = const {DateTime.monday, DateTime.wednesday, DateTime.friday},
    this.workoutReminderMinutes = 18 * 60,
    this.checkinReminderEnabled = false,
    this.checkinReminderMinutes = 8 * 60,
    this.insightsEnabled = true,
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

  // Phase 5

  /// Health Connect sync is on: body weight both ways, steps read (D20, D21). Off by default;
  /// permissions are asked for only when the user turns it on.
  final bool healthEnabled;

  /// When the last Health Connect sync finished, epoch ms. Null before the first.
  final int? healthLastSyncMs;

  /// A reminder on [workoutReminderDays] at [workoutReminderMinutes] after local midnight. Days
  /// with a workout already logged are skipped (D22).
  final bool workoutReminderEnabled;

  /// ISO weekdays, [DateTime.monday] (1) to [DateTime.sunday] (7).
  final Set<int> workoutReminderDays;
  final int workoutReminderMinutes;

  /// A daily reminder to fill in the recovery check-in, skipped once today's exists (D22).
  final bool checkinReminderEnabled;
  final int checkinReminderMinutes;

  /// Rule-based insights on Progress (D23).
  final bool insightsEnabled;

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
      healthEnabled: read(SettingsKeys.healthEnabled, d.healthEnabled),
      healthLastSyncMs: (m[SettingsKeys.healthLastSync] as num?)?.toInt(),
      workoutReminderEnabled: read(SettingsKeys.workoutReminderEnabled, d.workoutReminderEnabled),
      workoutReminderDays: switch (m[SettingsKeys.workoutReminderDays]) {
        final String v => parseWeekdays(v),
        _ => d.workoutReminderDays,
      },
      workoutReminderMinutes: _minutes(m[SettingsKeys.workoutReminderMinutes], d.workoutReminderMinutes),
      checkinReminderEnabled: read(SettingsKeys.checkinReminderEnabled, d.checkinReminderEnabled),
      checkinReminderMinutes: _minutes(m[SettingsKeys.checkinReminderMinutes], d.checkinReminderMinutes),
      insightsEnabled: read(SettingsKeys.insightsEnabled, d.insightsEnabled),
    );
  }
}

/// A time of day in minutes after midnight, or [fallback] when missing or out of range.
int _minutes(Object? v, int fallback) {
  final n = (v as num?)?.toInt();
  return n == null || n < 0 || n >= 24 * 60 ? fallback : n;
}

/// "1,3,5" → {1, 3, 5}. Anything that isn't an ISO weekday is dropped. An empty string is no days.
Set<int> parseWeekdays(String v) => {
      for (final part in v.split(','))
        if (int.tryParse(part.trim()) case final d? when d >= DateTime.monday && d <= DateTime.sunday) d,
    };

/// {5, 1, 3} → "1,3,5", the stored form of [Settings.workoutReminderDays].
String formatWeekdays(Set<int> days) => (days.toList()..sort()).join(',');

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
  // Phase 5
  static const healthEnabled = 'health.enabled';
  static const healthLastSync = 'health.lastSyncAt';
  static const workoutReminderEnabled = 'reminder.workout.enabled';
  static const workoutReminderDays = 'reminder.workout.days';
  static const workoutReminderMinutes = 'reminder.workout.minutes';
  static const checkinReminderEnabled = 'reminder.checkin.enabled';
  static const checkinReminderMinutes = 'reminder.checkin.minutes';
  static const insightsEnabled = 'insights.enabled';
}

abstract interface class SettingsRepository {
  Stream<Settings> watch();
  Future<Settings> get();

  /// [value] must be JSON-encodable (String, num, bool).
  Future<void> set(String key, Object value);
}
