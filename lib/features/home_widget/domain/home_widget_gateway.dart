import 'home_widget_snapshot.dart';

/// The platform side of the home-screen widget: where snapshots go and where taps come from.
abstract interface class HomeWidgetGateway {
  /// Stores [data] (see [HomeWidgetKeys]) for the widget and redraws every placed widget.
  Future<void> push(Map<String, String> data);

  /// The widget URI that launched the app from cold, if it was the widget.
  Future<Uri?> initialLaunch();

  /// Widget taps while the app is running.
  Stream<Uri?> get clicks;

  /// Whether the launcher can add the widget from inside the app.
  Future<bool> isPinSupported();

  /// Asks the launcher to add the widget. The launcher shows its own confirmation.
  Future<void> requestPin();
}

/// No widget: the default in tests and on platforms without one.
class NoopHomeWidgetGateway implements HomeWidgetGateway {
  const NoopHomeWidgetGateway();

  @override
  Future<void> push(Map<String, String> data) async {}

  @override
  Future<Uri?> initialLaunch() async => null;

  @override
  Stream<Uri?> get clicks => const Stream.empty();

  @override
  Future<bool> isPinSupported() async => false;

  @override
  Future<void> requestPin() async {}
}

/// The workout data behind the widget.
abstract interface class HomeWidgetSource {
  /// Emits when the workout in progress changes: started, a set ticked, finished, discarded.
  Stream<Object?> watchActive();

  /// Emits when finished workouts change (the D14 signal).
  Stream<Object?> watchFinished();

  Future<HomeWidgetData> load();
}
