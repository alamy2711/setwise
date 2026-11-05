import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/time/clock.dart';
import '../data/drift_health_sync_store.dart';
import '../domain/health.dart';

/// Health Connect. Bootstrap provides the plugin; everywhere else (tests, other platforms) it is
/// unsupported.
final healthGatewayProvider = Provider<HealthGateway>((ref) => const UnsupportedHealthGateway());

final healthSyncStoreProvider = Provider<HealthSyncStore>(
  (ref) => DriftHealthSyncStore(ref.watch(appDatabaseProvider), ref.watch(clockProvider)),
);

/// Whether Health Connect is there and Setwise may use it, for Settings. Re-read when the app
/// returns to the foreground (the user may have been to Health Connect).
class HealthAccess {
  const HealthAccess({required this.availability, required this.permitted});

  final HealthAvailability availability;
  final bool permitted;

  /// What stops Setwise from using Health Connect, or null when nothing does.
  HealthProblem? get problem =>
      HealthProblem.of(availability) ?? (permitted ? null : HealthProblem.permissionMissing);
}

final healthAccessProvider = FutureProvider.autoDispose<HealthAccess>((ref) async {
  final gateway = ref.watch(healthGatewayProvider);
  var availability = HealthAvailability.unsupported;
  try {
    availability = await gateway.availability();
    final permitted = availability == HealthAvailability.available && await gateway.hasPermissions();
    return HealthAccess(availability: availability, permitted: permitted);
  } catch (_) {
    // A failure is part of the value, so Riverpod doesn't retry it on timers.
    return HealthAccess(availability: availability, permitted: false);
  }
});

/// The steps card's content (D21).
sealed class StepsView {
  const StepsView();
}

/// Sync is off: the card shows nothing.
class StepsOff extends StepsView {
  const StepsOff();
}

/// Health Connect can't be read: not installed, no permission, or a failed call.
class StepsBlocked extends StepsView {
  const StepsBlocked(this.problem);

  final HealthProblem problem;
}

class StepsData extends StepsView {
  const StepsData(this.summary);

  final StepsSummary summary;
}

/// How many days the steps card shows.
const stepsDays = 30;

/// Steps for the last [stepsDays] days, read live from Health Connect and never stored (D21).
/// The card refreshes it when the app returns to the foreground.
final stepsProvider = FutureProvider.autoDispose<StepsView>((ref) async {
  final enabled = await ref.watch(settingsProvider.selectAsync((s) => s.healthEnabled));
  if (!enabled) return const StepsOff();
  final gateway = ref.watch(healthGatewayProvider);
  final now = ref.read(clockProvider).now();
  // Failures are part of the value, so Riverpod doesn't retry them on timers.
  try {
    final problem = HealthProblem.of(await gateway.availability());
    if (problem != null) return StepsBlocked(problem);
    if (!await gateway.hasPermissions()) return const StepsBlocked(HealthProblem.permissionMissing);
    final days = lastLocalDays(now, stepsDays);
    final counts = await gateway.dailySteps(days);
    return StepsData(StepsSummary(days: days, counts: counts));
  } on HealthException catch (e) {
    return StepsBlocked(e.problem);
  } catch (_) {
    return const StepsBlocked(HealthProblem.failed);
  }
});
