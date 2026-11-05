import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/time/clock.dart';
import 'package:setwise/features/reminders/domain/reminders.dart';

void main() {
  // Monday 2 March 2026, 12:00 local.
  final monday = DateTime(2026, 3, 2, 12);
  const mwf = ReminderPreferences(
    workoutEnabled: true,
    workoutDays: {DateTime.monday, DateTime.wednesday, DateTime.friday},
    workoutMinutes: 18 * 60 + 30,
  );
  const checkins = ReminderPreferences(checkinEnabled: true, checkinMinutes: 8 * 60);

  List<PlannedReminder> plan(
    ReminderPreferences p, {
    DateTime? now,
    Set<String> trained = const {},
    Set<String> checkedIn = const {},
  }) =>
      planReminders(now: now ?? monday, preferences: p, trainedDays: trained, checkedInDays: checkedIn);

  test('workout reminders fall on the chosen weekdays at the chosen time', () {
    final p = plan(mwf);
    expect(p.every((r) => r.kind == ReminderKind.workout), isTrue);
    expect(p.map((r) => r.at.weekday).toSet(), {DateTime.monday, DateTime.wednesday, DateTime.friday});
    expect(p.every((r) => r.at.hour == 18 && r.at.minute == 30), isTrue);
    expect(p.first.at, DateTime(2026, 3, 2, 18, 30));
    // Two weeks from Monday: Mon, Wed, Fri twice.
    expect(p.map((r) => r.at.day), [2, 4, 6, 9, 11, 13]);
  });

  test('a time already past today is skipped', () {
    final evening = DateTime(2026, 3, 2, 18, 30);
    expect(plan(mwf, now: evening).first.at, DateTime(2026, 3, 4, 18, 30));
    expect(plan(mwf, now: evening.subtract(const Duration(minutes: 1))).first.at, evening);
  });

  test('days already trained, or with a workout in progress, get no workout reminder', () {
    final p = plan(mwf, trained: {'2026-03-02', '2026-03-06'});
    expect(p.map((r) => r.at.day), [4, 9, 11, 13]);
  });

  test('check-ins remind daily and skip days already checked in', () {
    final p = plan(checkins, now: DateTime(2026, 3, 2, 7), checkedIn: {'2026-03-02'});
    expect(p.every((r) => r.kind == ReminderKind.checkin && r.at.hour == 8), isTrue);
    expect(p.first.at, DateTime(2026, 3, 3, 8));
    expect(p, hasLength(13));
  });

  test('no weekdays chosen means no workout reminders', () {
    const none = ReminderPreferences(workoutEnabled: true);
    expect(plan(none), isEmpty);
    expect(plan(const ReminderPreferences(workoutDays: {1, 2, 3, 4, 5, 6, 7})), isEmpty, reason: 'switched off');
  });

  test('plans 14 days ahead, so reminders stop two weeks after the app was last opened', () {
    final every = plan(
      const ReminderPreferences(workoutEnabled: true, workoutDays: {1, 2, 3, 4, 5, 6, 7}, checkinEnabled: true),
      now: DateTime(2026, 3, 2, 0, 0),
    );
    expect(every, hasLength(2 * reminderHorizonDays));
    expect(every.last.at.isBefore(DateTime(2026, 3, 16)), isTrue);
    expect(every.first.at.isBefore(every.last.at), isTrue);
    for (var i = 1; i < every.length; i++) {
      expect(every[i].at.isBefore(every[i - 1].at), isFalse, reason: 'in time order');
    }
  });

  test('ids are stable per day and kind, unique, and inside the reminder range', () {
    final both = mwf.withCheckins();
    final today = plan(both);
    final tomorrow = plan(both, now: DateTime(2026, 3, 3, 12));
    final ids = today.map((r) => r.id).toList();
    expect(ids.toSet(), hasLength(ids.length));
    expect(ids.every(isReminderId), isTrue);
    expect(ids.any((id) => id == 1001 || id == 1002), isFalse);
    // The same reminder keeps its id when re-planned on another day.
    final wednesday = today.firstWhere((r) => r.kind == ReminderKind.workout && r.at.day == 4);
    expect(tomorrow.firstWhere((r) => r.kind == ReminderKind.workout && r.at.day == 4).id, wednesday.id);
    expect(reminderId(ReminderKind.workout, DateTime(2026, 3, 4, 23)), wednesday.id);
    expect(reminderId(ReminderKind.checkin, DateTime(2026, 3, 4)), isNot(wednesday.id));
  });

  test('day keys match the app-wide format', () {
    for (final d in [DateTime(2026, 1, 5), DateTime(999, 12, 31, 23, 59), DateTime(2026, 10, 25, 1)]) {
      expect(localDayKey(d), dayKey(d));
    }
  });

  test('payloads round-trip, and other payloads are not reminders', () {
    for (final k in ReminderKind.values) {
      expect(reminderKindFromPayload(reminderPayload(k)), k);
    }
    expect(reminderKindFromPayload(null), isNull);
    expect(reminderKindFromPayload('rest'), isNull);
  });

  // Daylight saving: in Europe the clocks go forward on 29 March 2026 and back on 25 October.
  // Run with TZ=Europe/Berlin (or any zone with DST) to see a real change; in a zone without DST
  // the assertions still hold.
  for (final (label, start) in [('spring', DateTime(2026, 3, 27, 12)), ('autumn', DateTime(2026, 10, 23, 12))]) {
    test('reminders keep their wall-clock time across a $label DST change', () {
      const daily = ReminderPreferences(workoutEnabled: true, workoutDays: {1, 2, 3, 4, 5, 6, 7}, workoutMinutes: 18 * 60);
      final p = plan(daily, now: start);
      expect(p.map((r) => r.at.day).take(4), [start.day, start.day + 1, start.day + 2, start.day + 3]);
      for (final r in p) {
        expect((r.at.hour, r.at.minute), (18, 0));
      }
      for (var i = 1; i < 4; i++) {
        // One calendar day apart: 24 hours, minus or plus however much the offset moved.
        final gap = p[i].at.toUtc().difference(p[i - 1].at.toUtc());
        final shift = p[i].at.timeZoneOffset - p[i - 1].at.timeZoneOffset;
        expect(gap, const Duration(hours: 24) - shift);
      }
    });
  }

  test('a reminder in the hour skipped by DST still falls on its day', () {
    const early = ReminderPreferences(checkinEnabled: true, checkinMinutes: 2 * 60 + 30);
    final p = plan(early, now: DateTime(2026, 3, 28, 12));
    expect(p.first.at.day, 29);
    expect(p[1].at, DateTime(2026, 3, 30, 2, 30));
  });
}

extension on ReminderPreferences {
  ReminderPreferences withCheckins() => ReminderPreferences(
        workoutEnabled: workoutEnabled,
        workoutDays: workoutDays,
        workoutMinutes: workoutMinutes,
        checkinEnabled: true,
        checkinMinutes: 7 * 60,
      );
}
