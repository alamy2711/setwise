/// Workout and check-in reminders, planned as one-off notifications for the next 14 days (D22).
///
/// Plain Dart: the planner is tested without Flutter. Times are local wall-clock times built with
/// `DateTime(y, m, d, h, min)`, so a reminder stays at 18:00 across a daylight-saving change; the
/// gateway converts each one to a UTC instant when it schedules it.
library;

enum ReminderKind { workout, checkin }

/// How far ahead reminders are planned. Opening the app re-plans, so reminders stop two weeks after
/// the app was last opened.
const int reminderHorizonDays = 14;

/// Notification ids 2000–2099 belong to reminders. The rest timer uses 1001 and 1002.
const int reminderIdFirst = 2000;
const int reminderIdLast = 2099;

bool isReminderId(int id) => id >= reminderIdFirst && id <= reminderIdLast;

/// The id of [kind]'s reminder on the local day [day]: the same day always gets the same id, and
/// any 32 consecutive days get different ones (workout 2000–2031, check-in 2050–2081).
int reminderId(ReminderKind kind, DateTime day) {
  final epochDay = DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
  return reminderIdFirst + kind.index * 50 + epochDay % 32;
}

/// A local calendar day as `YYYY-MM-DD`. The same format as `dayKey` in core/time, repeated here
/// so the domain needs no Flutter.
String localDayKey(DateTime local) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${local.year.toString().padLeft(4, '0')}-${two(local.month)}-${two(local.day)}';
}

/// What the reminder settings ask for.
class ReminderPreferences {
  const ReminderPreferences({
    this.workoutEnabled = false,
    this.workoutDays = const {},
    this.workoutMinutes = 18 * 60,
    this.checkinEnabled = false,
    this.checkinMinutes = 8 * 60,
  });

  final bool workoutEnabled;

  /// ISO weekdays, 1 (Monday) to 7 (Sunday).
  final Set<int> workoutDays;

  /// Minutes after local midnight.
  final int workoutMinutes;
  final bool checkinEnabled;
  final int checkinMinutes;

  @override
  bool operator ==(Object other) =>
      other is ReminderPreferences &&
      other.workoutEnabled == workoutEnabled &&
      other.workoutDays.length == workoutDays.length &&
      other.workoutDays.containsAll(workoutDays) &&
      other.workoutMinutes == workoutMinutes &&
      other.checkinEnabled == checkinEnabled &&
      other.checkinMinutes == checkinMinutes;

  @override
  int get hashCode => Object.hash(
        workoutEnabled,
        Object.hashAllUnordered(workoutDays),
        workoutMinutes,
        checkinEnabled,
        checkinMinutes,
      );
}

/// One notification to schedule: [at] is a local time.
class PlannedReminder {
  const PlannedReminder({required this.id, required this.kind, required this.at});

  final int id;
  final ReminderKind kind;
  final DateTime at;

  @override
  bool operator ==(Object other) =>
      other is PlannedReminder && other.id == id && other.kind == kind && other.at.isAtSameMomentAs(at);

  @override
  int get hashCode => Object.hash(id, kind, at.millisecondsSinceEpoch);

  @override
  String toString() => 'PlannedReminder($id, ${kind.name}, $at)';
}

/// The reminders for the [reminderHorizonDays] local days starting today, in time order.
///
/// Workout reminders fall on the chosen weekdays and check-in reminders on every day, each at its
/// time. Times that are not after [now] are left out, as are days in [trainedDays] (a finished
/// workout or one in progress) for workouts and days in [checkedInDays] for check-ins. Both sets
/// hold day keys (`YYYY-MM-DD`).
List<PlannedReminder> planReminders({
  required DateTime now,
  required ReminderPreferences preferences,
  Set<String> trainedDays = const {},
  Set<String> checkedInDays = const {},
}) {
  final p = preferences;
  final plan = <PlannedReminder>[];
  void add(ReminderKind kind, DateTime day, int minutes) {
    final at = DateTime(day.year, day.month, day.day, minutes ~/ 60, minutes % 60);
    if (at.isAfter(now)) plan.add(PlannedReminder(id: reminderId(kind, day), kind: kind, at: at));
  }

  for (var i = 0; i < reminderHorizonDays; i++) {
    // Calendar arithmetic, not 24-hour steps, so a 23- or 25-hour day doesn't skip or repeat one.
    final day = DateTime(now.year, now.month, now.day + i);
    final key = localDayKey(day);
    if (p.workoutEnabled && p.workoutDays.contains(day.weekday) && !trainedDays.contains(key)) {
      add(ReminderKind.workout, day, p.workoutMinutes);
    }
    if (p.checkinEnabled && !checkedInDays.contains(key)) add(ReminderKind.checkin, day, p.checkinMinutes);
  }
  plan.sort((a, b) => a.at.compareTo(b.at));
  return plan;
}

/// Notification text, resolved from l10n by the caller when it plans.
class ReminderText {
  const ReminderText({
    required this.channel,
    required this.workoutTitle,
    required this.workoutBody,
    required this.checkinTitle,
    required this.checkinBody,
  });

  final String channel;
  final String workoutTitle;
  final String workoutBody;
  final String checkinTitle;
  final String checkinBody;

  String title(ReminderKind kind) => kind == ReminderKind.workout ? workoutTitle : checkinTitle;
  String body(ReminderKind kind) => kind == ReminderKind.workout ? workoutBody : checkinBody;

  @override
  bool operator ==(Object other) =>
      other is ReminderText &&
      other.channel == channel &&
      other.workoutTitle == workoutTitle &&
      other.workoutBody == workoutBody &&
      other.checkinTitle == checkinTitle &&
      other.checkinBody == checkinBody;

  @override
  int get hashCode => Object.hash(channel, workoutTitle, workoutBody, checkinTitle, checkinBody);
}

/// The system notifications behind reminders.
abstract interface class ReminderGateway {
  /// Replaces every reminder notification with [plan]: pending ones in the reminder id range are
  /// cancelled first, so calling it twice with the same plan leaves the same state.
  Future<void> replace(List<PlannedReminder> plan, ReminderText text);

  /// Cancels every reminder, pending or shown.
  Future<void> cancelAll();

  /// Reminders the user tapped while the app was running.
  Stream<ReminderKind> get taps;

  /// The reminder whose tap started the app, if one did.
  Future<ReminderKind?> launchedFrom();
}

/// The data reminders skip on: days already trained and days already checked in.
abstract interface class ReminderSource {
  /// Local days from the day before [today] onwards with a finished workout (in the time zone it
  /// was logged in), plus today when a workout is in progress.
  Future<Set<String>> trainedDays(DateTime today);

  /// Days with a check-in from [fromDay] (a day key) onwards.
  Future<Set<String>> checkedInDays(String fromDay);

  /// Emits whenever finished workouts, the workout in progress or check-ins change.
  Stream<void> changes();
}

/// The payload a reminder notification carries, and back.
String reminderPayload(ReminderKind kind) => 'reminder:${kind.name}';

ReminderKind? reminderKindFromPayload(String? payload) => switch (payload) {
      'reminder:workout' => ReminderKind.workout,
      'reminder:checkin' => ReminderKind.checkin,
      _ => null,
    };
