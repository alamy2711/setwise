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
