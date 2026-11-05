/// Work tied to the app's life rather than to one screen: Health Connect sync, planning reminders,
/// refreshing the home-screen widget (Phase 5).
///
/// The app's root starts every service once after the first frame and tells it each time the app
/// comes back to the foreground. The provider that creates a service disposes it
/// (`ref.onDispose(service.dispose)`), so it goes with the provider scope. A service may also
/// watch the database itself. It must never throw out of these methods: a failure is logged and
/// retried on the next resume, and the app keeps working without it.
abstract interface class AppService {
  Future<void> start();
  Future<void> resumed();
  void dispose();
}

/// A service that does nothing: the default in tests and on platforms without the feature.
class NoopAppService implements AppService {
  const NoopAppService();

  @override
  Future<void> start() async {}

  @override
  Future<void> resumed() async {}

  @override
  void dispose() {}
}
