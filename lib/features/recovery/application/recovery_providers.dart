import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/time/clock.dart';
import '../domain/recovery.dart';

/// The check-in for one day key (`YYYY-MM-DD`), or null.
final checkinForDayProvider = StreamProvider.autoDispose.family<DailyCheckin?, String>(
  (ref, day) => ref.watch(recoveryRepositoryProvider).watchDay(day),
);

/// Every check-in, newest first.
final checkinsProvider =
    StreamProvider.autoDispose<List<DailyCheckin>>((ref) => ref.watch(recoveryRepositoryProvider).watchRange());

/// Check-ins from the day key [from] onwards, newest first.
final checkinsSinceProvider = StreamProvider.autoDispose.family<List<DailyCheckin>, String>(
  (ref, from) => ref.watch(recoveryRepositoryProvider).watchRange(from: from),
);

/// The last [days] days, oldest first, ending today: the day keys of a recovery chart.
List<String> lastDays(DateTime now, int days) => [
      for (var i = days - 1; i >= 0; i--) dayKey(DateTime(now.year, now.month, now.day - i)),
    ];

/// Averages over the check-ins whose day is in [days]: sleep (of nights logged) and energy (of
/// days rated). Null where nothing was logged.
({Duration? sleep, double? energy}) recoveryAverages(List<DailyCheckin> checkins, Iterable<String> days) {
  final keys = days.toSet();
  final inRange = [for (final c in checkins) if (keys.contains(c.day)) c];
  final sleeps = [for (final c in inRange) ?c.sleep];
  final energies = [for (final c in inRange) ?c.energy];
  return (
    sleep: sleeps.isEmpty
        ? null
        : Duration(minutes: (sleeps.fold(0, (n, d) => n + d.inMinutes) / sleeps.length).round()),
    energy: energies.isEmpty ? null : energies.fold(0, (n, e) => n + e) / energies.length,
  );
}
