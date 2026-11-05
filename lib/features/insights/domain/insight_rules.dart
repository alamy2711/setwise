import '../../progress/domain/period.dart';
import '../../progress/domain/records.dart';
import 'insight.dart';

/// Every threshold the rules use (D23). Each one is written out in the rule's "Why am I seeing
/// this?" text, so changing one here changes what the user reads.
abstract final class InsightThresholds {
  // Plateau: an exercise on one machine whose best e1RM has stopped rising.
  static const plateauRecentWeeks = 6;

  /// The recent weeks are compared with this many weeks before them, not with all history: a lift
  /// climbing back after a long break is moving, even if it hasn't reached an old best yet.
  static const plateauBaselineWeeks = 12;
  static const plateauMinRecentWorkouts = 4;

  /// Across the recent and baseline weeks together.
  static const plateauMinTotalWorkouts = 6;

  // Muscle gap: a muscle trained most weeks that hasn't been trained lately.
  static const gapRecentDays = 14;
  static const gapBaselineWeeks = 8;
  static const gapMinTrainedWeeks = 4;

  /// The rule stays quiet unless you trained at least this often in the recent days, so it never
  /// speaks during a break.
  static const gapMinRecentWorkouts = 2;

  // Push/pull balance.
  static const balanceDays = 28;
  static const balanceMinRatio = 1.5;
  static const balanceMinSets = 20;

  // Volume jump: the last 7 days against the weeks before.
  static const volumeBaselineWeeks = 4;
  static const volumeMinIncrease = 0.5;
  static const volumeMinTrainedWeeks = 3;

  // Sleep below usual.
  static const sleepRecentDays = 7;
  static const sleepBaselineDays = 28;
  static const sleepMinRecentNights = 5;
  static const sleepMinBaselineNights = 14;
  static const sleepMinDrop = Duration(minutes: 45);
}

/// Bundled muscle ids on each side of the push/pull balance. Shoulders count as push (presses
/// dominate them; rear delts aren't a muscle of their own in the taxonomy). Forearms, the core and
/// the legs are on neither side.
const pushMuscles = ['chest', 'shoulders', 'triceps'];
const pullMuscles = ['lats', 'middle_back', 'traps', 'biceps'];

const _day = Duration(days: 1);
const _week = Duration(days: 7);
const _eps = 1e-6;

/// Every rule over [s], in the documented order: records (positive) first, then plateaus (one lift,
/// most actionable), then the short windows (7-day volume, 7-day sleep), then muscle gaps (14
/// days) and push/pull balance (28 days). Within a rule the order is stable too (see each rule).
List<Insight> computeInsights(InsightSnapshot s) => [
      ...recordsRule(s),
      ...plateauRule(s),
      ...volumeJumpRule(s),
      ...sleepRule(s),
      ...muscleGapRule(s),
      ...balanceRule(s),
    ];

/// The first day of the week containing [today], as a key for weekly fingerprints.
DateTime _weekOf(InsightSnapshot s) => Period.containing(PeriodKind.week, s.today, weekStart: s.weekStart).start!;

String _dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

// -------------------------------------------------------------------------------------------------
// Records this week

/// Records set since the start of this week, found by the overview's seeded record detection
/// (D13): one insight for the week. Fingerprint: the sets and kinds broken, so a new record brings
/// a dismissed week back.
List<Insight> recordsRule(InsightSnapshot s) {
  final since = _weekOf(s);
  final records = recordHistory(
    [for (final x in s.weekSessions) if (!x.localStart.isBefore(since)) x],
    formula: s.formula,
    prior: s.weekPrior,
  );
  if (records.isEmpty) return const [];
  final marks = <String>[
    for (final r in records) ...[
      for (final MapEntry(key: setId, value: kinds) in r.bySet.entries)
        '$setId:${(kinds.map((k) => k.name).toList()..sort()).join('+')}',
      if (r.volume) '${r.session.sessionId}:${r.session.exerciseId}:${r.session.equipmentId ?? '-'}:volume',
    ],
  ]..sort();
  final exercises = {for (final r in records) r.session.exerciseId};
  final single = exercises.length == 1 ? records.first.session : null;
  return [
    Insight(
      key: 'records:${_dayKey(since)}',
      fingerprint: marks.join(','),
      rule: InsightRule.records,
      tone: InsightTone.positive,
      evidence: RecordsEvidence(records: records, since: since),
      exerciseId: single?.exerciseId,
      exerciseName: single?.exerciseName,
    ),
  ];
}

// -------------------------------------------------------------------------------------------------
// Plateau

/// An exercise on one machine (D4) with at least [InsightThresholds.plateauMinRecentWorkouts]
/// workouts in the last [InsightThresholds.plateauRecentWeeks] weeks and
/// [InsightThresholds.plateauMinTotalWorkouts] counting the baseline weeks before them, whose best
/// e1RM in the recent weeks is not above the baseline's best. Weight × reps with mass loads only
/// (the snapshot holds nothing else). Most recently trained first. Fingerprint: the two best
/// workouts, so further workouts at the same level keep a dismissed plateau hidden.
List<Insight> plateauRule(InsightSnapshot s) {
  final recentFrom = s.end.subtract(_week * InsightThresholds.plateauRecentWeeks);
  final baselineFrom = recentFrom.subtract(_week * InsightThresholds.plateauBaselineWeeks);
  final byScope = <(String, String?), List<E1rmWorkout>>{};
  for (final w in s.e1rm) {
    if (w.local.isBefore(baselineFrom) || !w.local.isBefore(s.end)) continue;
    byScope.putIfAbsent(w.scope, () => []).add(w);
  }
  final out = <(DateTime, Insight)>[];
  for (final list in byScope.values) {
    list.sort((a, b) => a.local.compareTo(b.local));
    final recent = [for (final w in list) if (!w.local.isBefore(recentFrom)) w];
    final earlier = [for (final w in list) if (w.local.isBefore(recentFrom)) w];
    if (recent.length < InsightThresholds.plateauMinRecentWorkouts) continue;
    if (list.length < InsightThresholds.plateauMinTotalWorkouts || earlier.isEmpty) continue;
    // The first workout to reach the best, so a later tie doesn't move the date.
    final earlierBest = earlier.reduce((a, b) => b.e1rmKg > a.e1rmKg + _eps ? b : a);
    final recentBest = recent.reduce((a, b) => b.e1rmKg > a.e1rmKg + _eps ? b : a);
    if (recentBest.e1rmKg > earlierBest.e1rmKg + _eps) continue;
    final first = list.first;
    out.add((
      recent.last.local,
      Insight(
        key: 'plateau:${first.exerciseId}:${first.equipmentId ?? '-'}',
        fingerprint: '${earlierBest.sessionId}|${recentBest.sessionId}',
        rule: InsightRule.plateau,
        tone: InsightTone.neutral,
        evidence: PlateauEvidence(
          recent: recent,
          earlierBest: earlierBest,
          earlierWorkouts: earlier.length,
          formula: s.formula,
          recentWeeks: InsightThresholds.plateauRecentWeeks,
          baselineWeeks: InsightThresholds.plateauBaselineWeeks,
          minRecentWorkouts: InsightThresholds.plateauMinRecentWorkouts,
          minTotalWorkouts: InsightThresholds.plateauMinTotalWorkouts,
        ),
        exerciseId: first.exerciseId,
        exerciseName: recent.last.exerciseName,
        equipmentId: first.equipmentId,
        equipmentName: recent.last.equipmentName,
      ),
    ));
  }
  out.sort((a, b) {
    final c = b.$1.compareTo(a.$1);
    return c != 0 ? c : a.$2.key.compareTo(b.$2.key);
  });
  return [for (final (_, i) in out) i];
}

// -------------------------------------------------------------------------------------------------
// Volume jump

/// The last 7 days' volume (working sets, kg, as the overview counts it) at least
/// [InsightThresholds.volumeMinIncrease] above the average of the
/// [InsightThresholds.volumeBaselineWeeks] weeks before, with workouts in at least
/// [InsightThresholds.volumeMinTrainedWeeks] of those weeks. Weeks are 7-day spans ending today;
/// the average includes weeks without workouts. Fingerprint: this week and the increase in 25%
/// steps, so a dismissed jump returns next week or when it grows.
List<Insight> volumeJumpRule(InsightSnapshot s) {
  const n = InsightThresholds.volumeBaselineWeeks;
  final weeks = [
    for (var i = n; i >= 0; i--)
      () {
        final start = s.end.subtract(_week * (i + 1));
        final end = start.add(_week);
        final inWeek = [for (final w in s.workouts) if (!w.localStart.isBefore(start) && w.localStart.isBefore(end)) w];
        return WeekVolume(start: start, volumeKg: inWeek.fold(0.0, (v, w) => v + w.volumeKg), workouts: inWeek.length);
      }(),
  ];
  final e = VolumeJumpEvidence(
    weeks: weeks,
    minIncrease: InsightThresholds.volumeMinIncrease,
    minTrainedWeeks: InsightThresholds.volumeMinTrainedWeeks,
  );
  if (e.trainedWeeks < e.minTrainedWeeks || e.average <= 0) return const [];
  if (e.last.volumeKg < e.average * (1 + e.minIncrease) - _eps) return const [];
  final step = (e.increase / 0.25 + _eps).floor() * 25;
  return [
    Insight(
      key: 'volume',
      fingerprint: '${_dayKey(_weekOf(s))}:$step',
      rule: InsightRule.volumeJump,
      tone: InsightTone.neutral,
      evidence: e,
    ),
  ];
}

// -------------------------------------------------------------------------------------------------
// Sleep below usual

/// At least [InsightThresholds.sleepMinRecentNights] nights logged in the last
/// [InsightThresholds.sleepRecentDays] days (today included) and
/// [InsightThresholds.sleepMinBaselineNights] in the [InsightThresholds.sleepBaselineDays] days
/// before, with the recent average at least [InsightThresholds.sleepMinDrop] below the earlier one.
/// Fingerprint: this week and the drop in 15-minute steps.
List<Insight> sleepRule(InsightSnapshot s) {
  final recentFrom = _dayKey(s.end.subtract(_day * InsightThresholds.sleepRecentDays));
  final baselineFrom =
      _dayKey(s.end.subtract(_day * (InsightThresholds.sleepRecentDays + InsightThresholds.sleepBaselineDays)));
  final todayKey = _dayKey(s.today);
  final recent = [for (final n in s.sleep) if (n.day.compareTo(recentFrom) >= 0 && n.day.compareTo(todayKey) <= 0) n];
  final baseline = [
    for (final n in s.sleep)
      if (n.day.compareTo(baselineFrom) >= 0 && n.day.compareTo(recentFrom) < 0) n,
  ];
  if (recent.length < InsightThresholds.sleepMinRecentNights ||
      baseline.length < InsightThresholds.sleepMinBaselineNights) {
    return const [];
  }
  final e = SleepEvidence(
    recent: recent,
    baseline: baseline,
    recentDays: InsightThresholds.sleepRecentDays,
    baselineDays: InsightThresholds.sleepBaselineDays,
    minRecentNights: InsightThresholds.sleepMinRecentNights,
    minBaselineNights: InsightThresholds.sleepMinBaselineNights,
    minDrop: InsightThresholds.sleepMinDrop,
  );
  if (e.drop < e.minDrop.inMinutes - _eps) return const [];
  return [
    Insight(
      key: 'sleep',
      fingerprint: '${_dayKey(_weekOf(s))}:${(e.drop / 15 + _eps).floor() * 15}',
      rule: InsightRule.sleepBelow,
      tone: InsightTone.neutral,
      evidence: e,
    ),
  ];
}

// -------------------------------------------------------------------------------------------------
// Muscle gap

/// A muscle with sets in at least [InsightThresholds.gapMinTrainedWeeks] of the
/// [InsightThresholds.gapBaselineWeeks] weeks before the last [InsightThresholds.gapRecentDays]
/// days and none in those days. Only when at least [InsightThresholds.gapMinRecentWorkouts]
/// workouts were logged in those days, so it never fires during a break. Sets count as in the
/// muscle distribution: primary muscles fully, secondary ones half. The most regularly trained
/// muscle first, then the taxonomy's order. Fingerprint: the day the muscle was last trained.
List<Insight> muscleGapRule(InsightSnapshot s) {
  const recentWeeks = InsightThresholds.gapRecentDays ~/ 7;
  const total = InsightThresholds.gapBaselineWeeks + recentWeeks;
  final recentFrom = s.end.subtract(const Duration(days: InsightThresholds.gapRecentDays));
  final recentWorkouts =
      s.workouts.where((w) => !w.localStart.isBefore(recentFrom) && w.localStart.isBefore(s.end)).length;
  if (recentWorkouts < InsightThresholds.gapMinRecentWorkouts) return const [];

  final sets = <String, List<double>>{};
  final last = <String, DateTime>{};
  for (final r in s.muscleWeeks) {
    if (r.weeksAgo < 0 || r.weeksAgo >= total) continue;
    sets.putIfAbsent(r.muscleId, () => List.filled(total, 0.0))[total - 1 - r.weeksAgo] += r.sets;
    if (r.sets > 0 && (last[r.muscleId] == null || r.lastLocal.isAfter(last[r.muscleId]!))) {
      last[r.muscleId] = r.lastLocal;
    }
  }
  final out = <(int, int, Insight)>[];
  for (final (order, m) in s.muscles.indexed) {
    final weekly = sets[m.id];
    if (weekly == null || last[m.id] == null) continue;
    final e = MuscleGapEvidence(
      weeks: [
        for (var i = 0; i < total; i++) WeekSets(start: s.end.subtract(_week * (total - i)), sets: weekly[i]),
      ],
      lastTrained: last[m.id]!,
      recentWorkouts: recentWorkouts,
      recentDays: InsightThresholds.gapRecentDays,
      baselineWeeks: InsightThresholds.gapBaselineWeeks,
      minTrainedWeeks: InsightThresholds.gapMinTrainedWeeks,
      minRecentWorkouts: InsightThresholds.gapMinRecentWorkouts,
    );
    final recentSets = e.weeks.skip(e.baselineWeeks).fold(0.0, (n, w) => n + w.sets);
    if (recentSets > 0 || e.trainedWeeks < e.minTrainedWeeks) continue;
    out.add((
      e.trainedWeeks,
      order,
      Insight(
        key: 'gap:${m.id}',
        fingerprint: _dayKey(e.lastTrained),
        rule: InsightRule.muscleGap,
        tone: InsightTone.neutral,
        evidence: e,
        muscleId: m.id,
        muscleName: m.name,
      ),
    ));
  }
  out.sort((a, b) => a.$1 != b.$1 ? b.$1.compareTo(a.$1) : a.$2.compareTo(b.$2));
  return [for (final (_, _, i) in out) i];
}

// -------------------------------------------------------------------------------------------------
// Push/pull balance

/// Sets in the last [InsightThresholds.balanceDays] days on [pushMuscles] against [pullMuscles]
/// (counted as in the muscle distribution), when the two sides together have at least
/// [InsightThresholds.balanceMinSets] sets and one side has at least
/// [InsightThresholds.balanceMinRatio] times the other. Fingerprint: the larger side and the ratio
/// in half steps, so a dismissed balance returns when it flips or grows.
List<Insight> balanceRule(InsightSnapshot s) {
  const weeks = InsightThresholds.balanceDays ~/ 7;
  final sets = <String, double>{};
  for (final r in s.muscleWeeks) {
    if (r.weeksAgo >= 0 && r.weeksAgo < weeks) sets[r.muscleId] = (sets[r.muscleId] ?? 0) + r.sets;
  }
  final names = {for (final m in s.muscles) m.id: m.name};
  List<MuscleSets> side(List<String> ids) => [
        for (final id in ids)
          if (names[id] != null) MuscleSets(muscleId: id, name: names[id]!, sets: sets[id] ?? 0),
      ];
  final e = BalanceEvidence(
    push: side(pushMuscles),
    pull: side(pullMuscles),
    days: InsightThresholds.balanceDays,
    minRatio: InsightThresholds.balanceMinRatio,
    minSets: InsightThresholds.balanceMinSets,
  );
  if (e.pushSets + e.pullSets < e.minSets - _eps || e.ratio < e.minRatio - _eps) return const [];
  final step = e.ratio.isInfinite ? 'all' : ((e.ratio * 2 + _eps).floor() / 2).toString();
  return [
    Insight(
      key: 'balance:push-pull',
      fingerprint: '${e.larger.name}:$step',
      rule: InsightRule.balance,
      tone: InsightTone.neutral,
      evidence: e,
    ),
  ];
}

/// [insights] split by [dismissed] (key → fingerprint): an insight is dismissed only while its
/// fingerprint matches the stored one.
({List<Insight> current, List<Insight> dismissed}) splitDismissed(
  List<Insight> insights,
  Map<String, String> dismissed,
) {
  final current = <Insight>[];
  final hidden = <Insight>[];
  for (final i in insights) {
    (dismissed[i.key] == i.fingerprint ? hidden : current).add(i);
  }
  return (current: current, dismissed: hidden);
}

