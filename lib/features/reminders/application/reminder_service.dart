import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/database/database_providers.dart';
import '../../../core/lifecycle/app_service.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../settings/domain/settings.dart';
import '../data/drift_reminder_source.dart';
import '../domain/reminders.dart';

/// Opens the screen a tapped reminder points to.
typedef ReminderOpener = Future<void> Function(ReminderKind kind);

/// The system notifications. A no-op by default (tests, platforms without notifications);
/// bootstrap overrides it with the plugin.
final reminderGatewayProvider = Provider<ReminderGateway>((ref) => const NoopReminderGateway());

/// What a tapped reminder opens. Does nothing by default; bootstrap overrides it with
/// `openReminderTarget`, which uses the router.
final reminderOpenerProvider = Provider<ReminderOpener>((ref) => (_) async {});

final reminderSourceProvider = Provider<ReminderSource>((ref) => DriftReminderSource(ref.watch(appDatabaseProvider)));

/// Notification text in the phone's language (the closest one Setwise has).
ReminderText reminderTextForPlatform() {
  final locale = basicLocaleListResolution(
    WidgetsBinding.instance.platformDispatcher.locales,
    AppLocalizations.supportedLocales,
  );
  return reminderText(lookupAppLocalizations(locale));
}

ReminderText reminderText(AppLocalizations l) => ReminderText(
      channel: l.reminderChannel,
      workoutTitle: l.reminderWorkoutTitle,
      workoutBody: l.reminderWorkoutBody,
      checkinTitle: l.reminderCheckinTitle,
      checkinBody: l.reminderCheckinBody,
    );

/// Plans workout and check-in reminders (D22).
final reminderServiceProvider = Provider<AppService>((ref) {
  final service = ReminderService(
    source: ref.watch(reminderSourceProvider),
    settings: ref.watch(settingsRepositoryProvider),
    gateway: ref.watch(reminderGatewayProvider),
    clock: ref.watch(clockProvider),
    text: reminderTextForPlatform,
    open: ref.watch(reminderOpenerProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});

ReminderPreferences reminderPreferences(Settings s) => ReminderPreferences(
      workoutEnabled: s.workoutReminderEnabled,
      workoutDays: s.workoutReminderDays,
      workoutMinutes: s.workoutReminderMinutes,
      checkinEnabled: s.checkinReminderEnabled,
      checkinMinutes: s.checkinReminderMinutes,
    );

/// Keeps the scheduled reminders equal to the plan for the next 14 days.
///
/// It re-plans when the app starts and resumes, and (after [debounce]) when the reminder settings,
/// finished workouts, the workout in progress or check-ins change. Re-plans run one at a time.
/// Start and resume always replace the notifications, which also clears any reminder still in the
/// shade; a change replaces them only when the plan differs from the one last applied. Nothing is
/// thrown out of [start] or [resumed]: a failure is logged and the next resume tries again.
class ReminderService implements AppService {
  ReminderService({
    required this._source,
    required this._settings,
    required this._gateway,
    required this._clock,
    required this._text,
    required this._open,
    this.debounce = const Duration(milliseconds: 400),
  });

  final ReminderSource _source;
  final SettingsRepository _settings;
  final ReminderGateway _gateway;
  final Clock _clock;
  final ReminderText Function() _text;
  final ReminderOpener _open;
  final Duration debounce;

  final _subscriptions = <StreamSubscription<Object?>>[];
  Timer? _timer;
  Future<void> _queue = Future.value();
  bool _started = false;
  bool _disposed = false;

  /// What was last handed to the gateway, to skip re-scheduling an identical plan.
  ({List<PlannedReminder> plan, ReminderText text})? _applied;

  @override
  Future<void> start() async {
    if (_started || _disposed) return;
    _started = true;
    try {
      _subscriptions
        ..add(_gateway.taps.listen(_openSafely, onError: _log))
        ..add(_settings.watch().map(reminderPreferences).distinct().listen((_) => _schedule(), onError: _log))
        ..add(_source.changes().listen((_) => _schedule(), onError: _log));
      final launchedFrom = await _gateway.launchedFrom();
      if (launchedFrom != null) _openSafely(launchedFrom);
    } catch (e, st) {
      _log(e, st);
    }
    await replan(force: true);
  }

  @override
  Future<void> resumed() => replan(force: true);

  /// Plans again and hands the plan to the gateway. With [force] false, an unchanged plan is left
  /// as it is.
  Future<void> replan({bool force = false}) {
    if (_disposed) return Future.value();
    return _queue = _queue.then((_) async {
      if (_disposed) return;
      try {
        await _replan(force);
      } catch (e, st) {
        _log(e, st);
      }
    });
  }

  Future<void> _replan(bool force) async {
    final now = _clock.now();
    final preferences = reminderPreferences(await _settings.get());
    final List<PlannedReminder> plan;
    if (!preferences.workoutEnabled && !preferences.checkinEnabled) {
      plan = const [];
    } else {
      plan = planReminders(
        now: now,
        preferences: preferences,
        trainedDays: preferences.workoutEnabled ? await _source.trainedDays(now) : const {},
        checkedInDays: preferences.checkinEnabled ? await _source.checkedInDays(localDayKey(now)) : const {},
      );
    }
    final text = _text();
    final last = _applied;
    if (!force && last != null && last.text == text && listEquals(last.plan, plan)) return;
    if (_disposed) return;
    if (plan.isEmpty) {
      await _gateway.cancelAll();
    } else {
      await _gateway.replace(plan, text);
    }
    _applied = (plan: plan, text: text);
  }

  void _schedule() {
    if (_disposed) return;
    _timer?.cancel();
    _timer = Timer(debounce, replan);
  }

  void _openSafely(ReminderKind kind) {
    if (_disposed) return;
    _open(kind).catchError(_log);
  }

  void _log(Object e, [StackTrace? st]) => debugPrint('Reminders: $e${st == null ? '' : '\n$st'}');

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    for (final s in _subscriptions) {
      s.cancel();
    }
    _subscriptions.clear();
  }
}

class NoopReminderGateway implements ReminderGateway {
  const NoopReminderGateway();

  @override
  Future<void> replace(List<PlannedReminder> plan, ReminderText text) async {}

  @override
  Future<void> cancelAll() async {}

  @override
  Stream<ReminderKind> get taps => const Stream.empty();

  @override
  Future<ReminderKind?> launchedFrom() async => null;
}
