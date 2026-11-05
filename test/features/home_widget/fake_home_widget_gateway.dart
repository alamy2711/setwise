import 'dart:async';

import 'package:setwise/features/home_widget/domain/home_widget_gateway.dart';
import 'package:setwise/features/home_widget/domain/home_widget_snapshot.dart';

/// Records what the app pushes and plays the widget's taps.
class FakeHomeWidgetGateway implements HomeWidgetGateway {
  FakeHomeWidgetGateway({this.launch, this.pinSupported = false});

  /// The URI the app is launched with from cold.
  Uri? launch;
  bool pinSupported;
  int pinRequests = 0;
  final pushes = <Map<String, String>>[];
  final _clicks = StreamController<Uri?>.broadcast();

  Map<String, String> get last => pushes.last;

  void tap(String target) => _clicks.add(Uri.parse('setwise://widget/$target'));

  @override
  Future<void> push(Map<String, String> data) async => pushes.add(data);

  @override
  Future<Uri?> initialLaunch() async => launch;

  @override
  Stream<Uri?> get clicks => _clicks.stream;

  @override
  Future<bool> isPinSupported() async => pinSupported;

  @override
  Future<void> requestPin() async => pinRequests++;
}

/// "active", "last" or "empty" for a pushed snapshot.
String stateOf(Map<String, String> data) => data[HomeWidgetKeys.state]!;
