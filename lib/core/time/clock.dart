import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The source of "now". Tests override [clockProvider] with a fixed or stepping clock.
abstract interface class Clock {
  DateTime now();
}

class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}

/// A clock tests can set and advance.
class FakeClock implements Clock {
  FakeClock(this.current);

  DateTime current;

  @override
  DateTime now() => current;

  void advance(Duration d) => current = current.add(d);
}

final clockProvider = Provider<Clock>((ref) => const SystemClock());

/// Epoch milliseconds, the storage format for every timestamp.
extension EpochMs on DateTime {
  int get ms => millisecondsSinceEpoch;
}

DateTime fromMs(int ms) => DateTime.fromMillisecondsSinceEpoch(ms);

/// A local calendar day as `YYYY-MM-DD`, the key of a daily check-in. Sorts like the dates do.
String dayKey(DateTime local) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${local.year.toString().padLeft(4, '0')}-${two(local.month)}-${two(local.day)}';
}

/// Midnight (local) of the day a [dayKey] names.
DateTime dayFromKey(String key) {
  final parts = key.split('-');
  return DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
}
