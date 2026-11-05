import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Asks for permission to post notifications (Android 13+). Returns whether it was granted.
///
/// Called only when the user turns on a feature that notifies (ARCHITECTURE §6, Privacy). The real
/// implementation is wired with the rest-timer notifications; tests override it.
abstract interface class NotificationPermission {
  Future<bool> request();
}

class _Granted implements NotificationPermission {
  const _Granted();

  @override
  Future<bool> request() async => true;
}

final notificationPermissionProvider = Provider<NotificationPermission>((ref) => const _Granted());
