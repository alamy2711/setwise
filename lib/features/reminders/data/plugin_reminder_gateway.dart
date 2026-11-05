import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/notifications/local_notifications.dart';
import '../domain/reminders.dart';

/// Reminders as flutter_local_notifications one-off notifications on the "Reminders" channel.
///
/// Each one is scheduled at its UTC instant and inexactly (inexactAllowWhileIdle), so no
/// exact-alarm permission is needed: Android may deliver it a few minutes late. The manifest's
/// boot receiver puts pending ones back after a reboot or an app update.
class PluginReminderGateway implements ReminderGateway {
  PluginReminderGateway(this._shared);

  final LocalNotifications _shared;

  static const _channelId = 'reminders';

  FlutterLocalNotificationsPlugin get _plugin => _shared.plugin;

  @override
  Future<void> replace(List<PlannedReminder> plan, ReminderText text) async {
    if (!_shared.supported) return;
    await cancelAll();
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        text.channel,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        category: AndroidNotificationCategory.reminder,
      ),
    );
    for (final r in plan) {
      await _plugin.zonedSchedule(
        id: r.id,
        title: text.title(r.kind),
        body: text.body(r.kind),
        payload: reminderPayload(r.kind),
        scheduledDate: tz.TZDateTime.from(r.at.toUtc(), tz.UTC),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        notificationDetails: details,
      );
    }
  }

  /// Cancels the pending reminders and dismisses any still shown: once the app is open, a
  /// reminder has done its job.
  @override
  Future<void> cancelAll() async {
    if (!_shared.supported) return;
    await _shared.ready();
    final pending = await _plugin.pendingNotificationRequests();
    final shown = await _plugin.getActiveNotifications();
    final ids = {
      for (final p in pending)
        if (isReminderId(p.id)) p.id,
      for (final a in shown)
        if (a.id case final id? when isReminderId(id)) id,
    };
    for (final id in ids) {
      await _plugin.cancel(id: id);
    }
  }

  @override
  Stream<ReminderKind> get taps =>
      _shared.taps.map(reminderKindFromPayload).where((k) => k != null).cast<ReminderKind>();

  @override
  Future<ReminderKind?> launchedFrom() async => reminderKindFromPayload(await _shared.launchPayload());
}
