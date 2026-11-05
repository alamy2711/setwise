import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/lifecycle/app_service.dart';
import '../../../core/time/clock.dart';
import '../../settings/domain/settings.dart';
import '../domain/health.dart';
import 'health_providers.dart';

/// Health Connect sync (D20): body weight both ways, while the app is open.
///
/// A run deletes the copies of deleted readings, copies new and edited Setwise weights, then
/// re-reads the last 30 days of weight from other apps and applies it in one transaction. It runs
/// when the app starts, when it returns to the foreground, and a few seconds after a weight is
/// logged, edited or deleted. Runs never overlap. Nothing is thrown out of the [AppService]
/// methods: a failure becomes [status] and the next trigger tries again.
class HealthSync implements AppService {
  HealthSync({
    required this.gateway,
    required this.store,
    required this.settings,
    required this.clock,
    this.debounce = const Duration(seconds: 3),
  });

  final HealthGateway gateway;
  final HealthSyncStore store;
  final SettingsRepository settings;
  final Clock clock;

  /// How long after a change to wait before syncing, so a burst of edits is one run.
  final Duration debounce;

  final _statusChanges = StreamController<HealthSyncStatus>.broadcast();
  HealthSyncStatus _status = const HealthSyncStatus();

  StreamSubscription<Settings>? _settingsSub;
  StreamSubscription<int>? _pendingSub;
  Timer? _timer;
  Future<HealthSyncStatus>? _running;
  bool _changedWhileRunning = false;
  bool _disposed = false;

  HealthSyncStatus get status => _status;

  /// The current status, then every change.
  Stream<HealthSyncStatus> watchStatus() async* {
    yield _status;
    yield* _statusChanges.stream;
  }

  void _setStatus(HealthSyncStatus s) {
    _status = s;
    if (!_disposed) _statusChanges.add(s);
  }

  @override
  Future<void> start() async {
    if (_disposed) return;
    _settingsSub ??= settings.watch().listen(_onSettings, onError: (Object _) {});
    await syncNow();
  }

  @override
  Future<void> resumed() => syncNow();

  /// Watches for weight changes only while sync is on.
  void _onSettings(Settings s) {
    if (_disposed) return;
    if (s.healthEnabled) {
      _pendingSub ??= store.watchPending().listen(_onPending, onError: (Object _) {});
    } else {
      unawaited(_pendingSub?.cancel());
      _pendingSub = null;
      _timer?.cancel();
      _timer = null;
    }
  }

  void _onPending(int pending) {
    if (_running != null) {
      // Either the run's own writes or a new change; decided when the run ends.
      _changedWhileRunning = true;
    } else if (pending > 0) {
      _schedule();
    }
  }

  void _schedule() {
    if (_disposed) return;
    _timer?.cancel();
    _timer = Timer(debounce, () {
      _timer = null;
      unawaited(syncNow());
    });
  }

  /// Syncs now, or joins the run in progress. Returns the status it ended with. Never throws.
  Future<HealthSyncStatus> syncNow() {
    if (_disposed) return Future.value(_status);
    return _running ??= _run().whenComplete(() => _running = null);
  }

  Future<HealthSyncStatus> _run() async {
    _changedWhileRunning = false;
    try {
      final current = await settings.get();
      if (!current.healthEnabled) {
        _setStatus(const HealthSyncStatus());
        return _status;
      }
      _setStatus(HealthSyncStatus(syncing: true, problem: _status.problem));
      await _sync();
      _setStatus(const HealthSyncStatus());
      if (_changedWhileRunning && await store.pendingCount() > 0) _schedule();
    } on HealthException catch (e) {
      _setStatus(HealthSyncStatus(problem: e.problem));
    } catch (e, st) {
      debugPrint('Health Connect sync failed: $e\n$st');
      _setStatus(const HealthSyncStatus(problem: HealthProblem.failed));
    }
    return _status;
  }

  Future<void> _sync() async {
    final problem = HealthProblem.of(await gateway.availability());
    if (problem != null) throw HealthException(problem);
    if (!await gateway.hasPermissions()) throw const HealthException(HealthProblem.permissionMissing);

    // 1. Deleted in Setwise: delete the copy, then forget the tombstone.
    for (final t in await store.tombstones()) {
      await gateway.deleteWeight(t.clientRecordId);
      await store.dropTombstone(t);
    }

    // 2. New or edited in Setwise: write (an upsert by client record id), then remember the version.
    for (final w in await store.pendingExports()) {
      await gateway.upsertWeight(w);
      await store.markExported(w);
    }

    // 3. Other apps' weights in the window. Health Connect's read returns an empty list when it
    // fails; if Setwise's own copies are missing from it too, the read is not trusted to remove
    // anything.
    final end = clock.now();
    final start = end.subtract(healthSyncWindow);
    final read = await gateway.readWeights(start, end);
    final removeMissing = read.isNotEmpty || !await store.hasExportedBetween(start, end);
    await store.applyImport(
      [for (final r in read) if (r.sourcePackage != setwisePackageName) r],
      start: start,
      end: end,
      removeMissing: removeMissing,
    );
    await settings.set(SettingsKeys.healthLastSync, end.ms);
  }

  /// Turns sync on: Health Connect must be there and grant all three permissions first. Returns
  /// the problem that kept it off, or null once it is on (the first sync then runs).
  Future<HealthProblem?> enable() async {
    try {
      final problem = HealthProblem.of(await gateway.availability());
      if (problem != null) return problem;
      if (!await gateway.hasPermissions() && !await gateway.requestPermissions()) {
        return HealthProblem.permissionMissing;
      }
    } on HealthException catch (e) {
      return e.problem;
    } catch (_) {
      return HealthProblem.failed;
    }
    await settings.set(SettingsKeys.healthEnabled, true);
    unawaited(syncNow());
    return null;
  }

  /// Turns sync off. Imported readings stay.
  Future<void> disable() async {
    _timer?.cancel();
    _timer = null;
    await settings.set(SettingsKeys.healthEnabled, false);
    _setStatus(const HealthSyncStatus());
  }

  /// Asks for the permissions again (after "Permission needed"), and syncs once granted. Returns
  /// whether they are granted.
  Future<bool> requestAccess() async {
    bool granted;
    try {
      granted = await gateway.requestPermissions();
    } catch (_) {
      granted = false;
    }
    if (granted) unawaited(syncNow());
    return granted;
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    unawaited(_settingsSub?.cancel());
    unawaited(_pendingSub?.cancel());
    unawaited(_statusChanges.close());
  }
}

/// The one sync for the app.
final healthSyncProvider = Provider<HealthSync>((ref) {
  final service = HealthSync(
    gateway: ref.watch(healthGatewayProvider),
    store: ref.watch(healthSyncStoreProvider),
    settings: ref.watch(settingsRepositoryProvider),
    clock: ref.watch(clockProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});

/// Health Connect sync (D20, D21), as one of the app's services. The provider name and type are
/// the contract with `lib/app/app.dart`.
final healthServiceProvider = Provider<AppService>((ref) => ref.watch(healthSyncProvider));

/// What the sync is doing, for Settings.
final healthSyncStatusProvider =
    StreamProvider<HealthSyncStatus>((ref) => ref.watch(healthSyncProvider).watchStatus());
