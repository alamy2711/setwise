/// Time filters for progress (ROADMAP Phase 3): a day, week, month, year, all time or a custom
/// range, and the period before it for comparison.
///
/// Dates are local wall-clock days held as UTC [DateTime]s, so day arithmetic never meets a
/// daylight-saving jump. Workouts are placed with [sessionLocalStart]-style local times built the
/// same way (start + the UTC offset recorded when the workout began).
enum PeriodKind { day, week, month, year, all, custom }

/// How a period's chart is bucketed.
enum BucketSize { day, week, month, year }

/// Midnight of [d]'s calendar day, as a UTC wall-clock date.
DateTime wallDay(DateTime d) => DateTime.utc(d.year, d.month, d.day);

class Period {
  const Period._(this.kind, this.start, this.end, this.weekStart);

  /// The [kind] period that contains [day]. [weekStart] is a [DateTime.weekday] (Monday = 1).
  factory Period.containing(PeriodKind kind, DateTime day, {int weekStart = DateTime.monday}) {
    final d = wallDay(day);
    return switch (kind) {
      PeriodKind.day => Period._(kind, d, d.add(const Duration(days: 1)), weekStart),
      PeriodKind.week => () {
          final s = d.subtract(Duration(days: (d.weekday - weekStart) % 7));
          return Period._(kind, s, s.add(const Duration(days: 7)), weekStart);
        }(),
      PeriodKind.month => Period._(kind, DateTime.utc(d.year, d.month), DateTime.utc(d.year, d.month + 1), weekStart),
      PeriodKind.year => Period._(kind, DateTime.utc(d.year), DateTime.utc(d.year + 1), weekStart),
      PeriodKind.all => Period._(kind, null, null, weekStart),
      PeriodKind.custom => Period._(kind, d, d.add(const Duration(days: 1)), weekStart),
    };
  }

  /// From [first] to [last], both days included.
  factory Period.custom(DateTime first, DateTime last, {int weekStart = DateTime.monday}) {
    var a = wallDay(first);
    var b = wallDay(last);
    if (b.isBefore(a)) (a, b) = (b, a);
    return Period._(PeriodKind.custom, a, b.add(const Duration(days: 1)), weekStart);
  }

  static Period allTime({int weekStart = DateTime.monday}) => Period._(PeriodKind.all, null, null, weekStart);

  final PeriodKind kind;

  /// First day, included. Null for all time.
  final DateTime? start;

  /// The day after the last day (exclusive). Null for all time.
  final DateTime? end;

  final int weekStart;

  bool get isAllTime => kind == PeriodKind.all;

  /// The last day included.
  DateTime? get lastDay => end?.subtract(const Duration(days: 1));

  int? get days => start == null ? null : end!.difference(start!).inDays;

  bool contains(DateTime wallTime) =>
      start == null || (!wallTime.isBefore(start!) && wallTime.isBefore(end!));

  /// The period of the same kind just before this one; a custom range is shifted by its own length.
  /// Null for all time, which has nothing before it.
  Period? get previous => _shift(-1);

  Period? get next => _shift(1);

  Period? _shift(int dir) {
    if (start == null) return null;
    final s = start!;
    return switch (kind) {
      PeriodKind.day || PeriodKind.week || PeriodKind.custom => Period._(
          kind,
          s.add(Duration(days: dir * days!)),
          end!.add(Duration(days: dir * days!)),
          weekStart,
        ),
      PeriodKind.month => Period._(kind, DateTime.utc(s.year, s.month + dir), DateTime.utc(s.year, s.month + dir + 1), weekStart),
      PeriodKind.year => Period._(kind, DateTime.utc(s.year + dir), DateTime.utc(s.year + dir + 1), weekStart),
      PeriodKind.all => null,
    };
  }

  /// Chart buckets: days for a week or month, months for a year. Null for a single day, which is
  /// shown as its workouts instead of a chart.
  BucketSize? bucketSizeFor({DateTime? firstWorkout, required DateTime today}) {
    switch (kind) {
      case PeriodKind.day:
        return null;
      case PeriodKind.week || PeriodKind.month:
        return BucketSize.day;
      case PeriodKind.year:
        return BucketSize.month;
      case PeriodKind.all || PeriodKind.custom:
        final from = start ?? (firstWorkout == null ? null : wallDay(firstWorkout));
        if (from == null) return BucketSize.month;
        final to = end ?? wallDay(today).add(const Duration(days: 1));
        final spanDays = to.difference(from).inDays;
        if (spanDays <= 31) return BucketSize.day;
        if (spanDays <= 26 * 7) return BucketSize.week;
        if (spanDays <= 60 * 31) return BucketSize.month;
        return BucketSize.year;
    }
  }

  /// The start of the [size] bucket containing [day].
  DateTime bucketStart(DateTime day, BucketSize size) {
    final d = wallDay(day);
    return switch (size) {
      BucketSize.day => d,
      BucketSize.week => d.subtract(Duration(days: (d.weekday - weekStart) % 7)),
      BucketSize.month => DateTime.utc(d.year, d.month),
      BucketSize.year => DateTime.utc(d.year),
    };
  }

  static DateTime nextBucket(DateTime b, BucketSize size) => switch (size) {
        BucketSize.day => b.add(const Duration(days: 1)),
        BucketSize.week => b.add(const Duration(days: 7)),
        BucketSize.month => DateTime.utc(b.year, b.month + 1),
        BucketSize.year => DateTime.utc(b.year + 1),
      };

  @override
  bool operator ==(Object other) =>
      other is Period && other.kind == kind && other.start == start && other.end == end && other.weekStart == weekStart;

  @override
  int get hashCode => Object.hash(kind, start, end, weekStart);

  @override
  String toString() => 'Period(${kind.name}, $start – $end)';
}
