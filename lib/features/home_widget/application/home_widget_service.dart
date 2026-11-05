import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/router.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/lifecycle/app_service.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../workout/application/workout_actions.dart';
import '../data/drift_home_widget_source.dart';
import '../domain/home_widget_gateway.dart';
import '../domain/home_widget_snapshot.dart';
import 'home_widget_snapshot_builder.dart';

/// The platform widget. A no-op by default; bootstrap puts in the home_widget one on Android.
final homeWidgetGatewayProvider = Provider<HomeWidgetGateway>((ref) => const NoopHomeWidgetGateway());

final homeWidgetSourceProvider =
    Provider<HomeWidgetSource>((ref) => DriftHomeWidgetSource(ref.watch(appDatabaseProvider)));

/// Whether Settings can add the widget for you, or has to explain where to find it.
final homeWidgetPinSupportedProvider =
    FutureProvider<bool>((ref) => ref.watch(homeWidgetGatewayProvider).isPinSupported());

/// Keeps the home-screen widget current and opens the workout when it is tapped (D24). The
/// provider name and type are the contract with `lib/app/app.dart`.
final homeWidgetServiceProvider = Provider<AppService>((ref) {
  final service = HomeWidgetService(ref);
  ref.onDispose(service.dispose);
  return service;
});

/// Pushes a fresh snapshot to the widget on start, on every resume, and whenever the workout in
/// progress or the finished workouts change while the app runs; and handles the widget's taps.
class HomeWidgetService implements AppService {
  HomeWidgetService(this._ref, {this.debounce = const Duration(milliseconds: 300)});

  final Ref _ref;

  /// Ticking several sets in a row sends one snapshot, not one per set.
  final Duration debounce;

  final _subscriptions = <StreamSubscription<Object?>>[];
  Timer? _timer;
  Future<void> _queue = Future.value();
  Map<String, String>? _pushed;
  bool _started = false;
  bool _disposed = false;

  HomeWidgetGateway get _gateway => _ref.read(homeWidgetGatewayProvider);

  @override
  Future<void> start() async {
    if (_started || _disposed) return;
    _started = true;
    await _guard(() async {
      final source = _ref.read(homeWidgetSourceProvider);
      _subscriptions
        ..add(source.watchActive().listen((_) => _schedule(), onError: _log))
        ..add(source.watchFinished().listen((_) => _schedule(), onError: _log))
        ..add(_gateway.clicks.listen((uri) => _guard(() => _open(uri)), onError: _log));
      final launch = await _gateway.initialLaunch();
      if (launch != null) await _open(launch);
    });
    await _push(force: true);
  }

  /// The widget may have been redrawn from an older snapshot (an app update, a launcher restart),
  /// so a resume always pushes.
  @override
  Future<void> resumed() => _push(force: true);

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    for (final s in _subscriptions) {
      unawaited(s.cancel());
    }
    _subscriptions.clear();
  }

  void _schedule() {
    if (_disposed) return;
    _timer?.cancel();
    _timer = Timer(debounce, () => unawaited(_push()));
  }

  /// Pushes one at a time, in order. Unchanged snapshots are skipped unless [force]d.
  Future<void> _push({bool force = false}) => _queue = _queue.then((_) => _guard(() async {
        if (_disposed) return;
        final data = await _ref.read(homeWidgetSourceProvider).load();
        if (_disposed) return;
        final l = await _localizations();
        if (_disposed) return;
        final snapshot = buildHomeWidgetSnapshot(data, l, now: _ref.read(clockProvider).now());
        final values = snapshot.toWidgetData();
        if (!force && mapEquals(values, _pushed)) return;
        _pushed = values;
        await _gateway.push(values);
      }));

  /// The button starts a workout or resumes the one in progress (D12: nothing is discarded) and
  /// shows it; the rest of the widget opens Train.
  Future<void> _open(Uri? uri) async {
    if (_disposed) return;
    switch (HomeWidgetLaunch.fromUri(uri)) {
      case HomeWidgetLaunch.workout:
        await _ref.read(workoutActionsProvider).startOrResume();
        if (_disposed) return;
        final router = _ref.read(routerProvider);
        if (router.state.uri.path != Routes.workout) unawaited(router.push(Routes.workout));
      case HomeWidgetLaunch.open:
        _ref.read(routerProvider).go(Routes.train);
      case null:
        return;
    }
  }

  /// The phone's language, resolved as the app resolves it. Loading the Material localizations
  /// sets up intl's date data for the locale, as `MaterialApp` does (both loads are cached).
  Future<AppLocalizations> _localizations() async {
    final locale = basicLocaleListResolution(
      WidgetsBinding.instance.platformDispatcher.locales,
      AppLocalizations.supportedLocales,
    );
    await GlobalMaterialLocalizations.delegate.load(locale);
    return AppLocalizations.delegate.load(locale);
  }

  /// A widget that fails to update must never take the app down; the next change or resume
  /// tries again.
  Future<void> _guard(Future<void> Function() body) async {
    try {
      await body();
    } catch (e, st) {
      _log(e, st);
    }
  }

  void _log(Object e, [StackTrace? st]) => debugPrint('Home widget: $e${st == null ? '' : '\n$st'}');
}
