import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import 'notification_permission.dart';

/// Text for the rest notifications, supplied from l10n by the caller.
class RestNotificationText {
  const RestNotificationText({
    required this.runningChannel,
    required this.doneChannel,
    required this.runningTitle,
    required this.doneTitle,
    required this.doneBody,
  });

  final String runningChannel;
  final String doneChannel;
  final String runningTitle;
  final String doneTitle;
  final String doneBody;
}

/// Rest-timer notifications: a live countdown while resting and an alert when rest is over.
abstract interface class RestNotifications {
  Future<void> show({required DateTime endsAt, required String exerciseName, required RestNotificationText text});
  Future<void> cancel();
}

class NoopRestNotifications implements RestNotifications {
  const NoopRestNotifications();

  @override
  Future<void> show({required DateTime endsAt, required String exerciseName, required RestNotificationText text}) async {}

  @override
  Future<void> cancel() async {}
}

/// flutter_local_notifications implementation. The countdown is drawn by the system
/// (chronometer), so nothing has to run while the app is in the background. The "rest over"
/// alert uses an exact alarm when the user allows it and an inexact one otherwise.
class PluginRestNotifications implements RestNotifications, NotificationPermission {
  PluginRestNotifications([FlutterLocalNotificationsPlugin? plugin]) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _ready = false;

  static const _countdownId = 1001;
  static const _doneId = 1002;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  Future<void> _init() async {
    if (_ready) return;
    await _plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('@drawable/ic_launcher_monochrome')),
    );
    _ready = true;
  }

  @override
  Future<bool> request() async {
    if (defaultTargetPlatform != TargetPlatform.android) return false;
    await _init();
    return await _android?.requestNotificationsPermission() ?? false;
  }

  @override
  Future<void> show({required DateTime endsAt, required String exerciseName, required RestNotificationText text}) async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    await _init();
    await cancel();
    final remaining = endsAt.difference(DateTime.now());
    if (remaining <= Duration.zero) return;

    await _plugin.show(
      id: _countdownId,
      title: text.runningTitle,
      body: exerciseName,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'rest_running',
          text.runningChannel,
          importance: Importance.low,
          priority: Priority.low,
          ongoing: true,
          onlyAlertOnce: true,
          showWhen: true,
          when: endsAt.millisecondsSinceEpoch,
          usesChronometer: true,
          chronometerCountDown: true,
          timeoutAfter: remaining.inMilliseconds,
          category: AndroidNotificationCategory.stopwatch,
          playSound: false,
          enableVibration: false,
        ),
      ),
    );

    final exact = await _android?.canScheduleExactNotifications() ?? false;
    await _plugin.zonedSchedule(
      id: _doneId,
      title: text.doneTitle,
      body: text.doneBody,
      scheduledDate: tz.TZDateTime.from(endsAt.toUtc(), tz.UTC),
      androidScheduleMode: exact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'rest_done',
          text.doneChannel,
          importance: Importance.high,
          priority: Priority.high,
          category: AndroidNotificationCategory.alarm,
          timeoutAfter: const Duration(minutes: 2).inMilliseconds,
        ),
      ),
    );
  }

  @override
  Future<void> cancel() async {
    if (!_ready) return;
    await _plugin.cancel(id: _countdownId);
    await _plugin.cancel(id: _doneId);
  }
}

final restNotificationsProvider = Provider<RestNotifications>((ref) => const NoopRestNotifications());
