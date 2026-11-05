/// How sore a muscle is on a check-in day.
enum SorenessLevel {
  mild(1),
  sore(2),
  verySore(3);

  const SorenessLevel(this.dbValue);

  final int dbValue;

  static SorenessLevel fromDb(int v) => values.firstWhere((l) => l.dbValue == v);
}

/// How one day felt: sleep, energy (1–5), soreness per muscle and whether it is a rest day.
class DailyCheckin {
  const DailyCheckin({
    required this.day,
    this.id,
    this.sleep,
    this.energy,
    this.isRestDay = false,
    this.note,
    this.soreness = const {},
  });

  /// Null for a check-in that is not saved yet.
  final String? id;

  /// Local day, `YYYY-MM-DD` (see `dayKey`).
  final String day;
  final Duration? sleep;

  /// 1 (drained) to 5 (great).
  final int? energy;
  final bool isRestDay;
  final String? note;

  /// Muscle id → level. Muscles that aren't sore are absent.
  final Map<String, SorenessLevel> soreness;

  bool get isEmpty => sleep == null && energy == null && !isRestDay && (note == null || note!.isEmpty) && soreness.isEmpty;

  DailyCheckin copyWith({
    Duration? sleep,
    bool clearSleep = false,
    int? energy,
    bool clearEnergy = false,
    bool? isRestDay,
    String? note,
    Map<String, SorenessLevel>? soreness,
  }) =>
      DailyCheckin(
        id: id,
        day: day,
        sleep: clearSleep ? null : sleep ?? this.sleep,
        energy: clearEnergy ? null : energy ?? this.energy,
        isRestDay: isRestDay ?? this.isRestDay,
        note: note ?? this.note,
        soreness: soreness ?? this.soreness,
      );
}

abstract interface class RecoveryRepository {
  /// The check-in for [day], or null when there is none.
  Stream<DailyCheckin?> watchDay(String day);

  /// Check-ins between [from] and [to] inclusive (day keys), newest first. Null bounds are open.
  Stream<List<DailyCheckin>> watchRange({String? from, String? to});

  /// Writes the whole check-in for its day, replacing any earlier one for that day. A check-in
  /// with nothing in it is deleted instead.
  Future<void> save(DailyCheckin checkin);
  Future<void> delete(String day);
}
