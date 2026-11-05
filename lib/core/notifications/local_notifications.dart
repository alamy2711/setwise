import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// The app's one flutter_local_notifications plugin, shared by the rest timer and reminders.
///
/// The plugin is initialised once, on first use, with a tap handler: taps on a notification while
/// the app runs arrive on [taps] as the notification's payload. A tap that started the app is read
/// with [launchPayload]. Notifications without a payload (the rest timer's) only open the app.
class LocalNotifications {
  LocalNotifications([FlutterLocalNotificationsPlugin? plugin]) : plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin plugin;
  final _taps = StreamController<String>.broadcast();
  Future<void>? _initialising;
  bool _ready = false;

  /// Notifications are posted on Android only.
  bool get supported => defaultTargetPlatform == TargetPlatform.android;

  /// Whether the plugin has been initialised (nothing to cancel before that).
  bool get isReady => _ready;

  AndroidFlutterLocalNotificationsPlugin? get android =>
      plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  /// Payloads of notifications tapped while the app was running.
  Stream<String> get taps => _taps.stream;

  /// Initialises the plugin once. Concurrent callers wait for the same initialisation.
  Future<void> ready() => _initialising ??= _initialise();

  Future<void> _initialise() async {
    try {
      await plugin.initialize(
        settings: const InitializationSettings(android: AndroidInitializationSettings('@drawable/ic_launcher_monochrome')),
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload != null && payload.isNotEmpty) _taps.add(payload);
        },
      );
      _ready = true;
    } catch (_) {
      _initialising = null; // the next call tries again
      rethrow;
    }
  }

  /// The payload of the notification whose tap started the app, or null.
  Future<String?> launchPayload() async {
    if (!supported) return null;
    await ready();
    final details = await plugin.getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) return null;
    return details.notificationResponse?.payload;
  }
}
