import 'package:home_widget/home_widget.dart';

import '../domain/home_widget_gateway.dart';

/// The home_widget implementation. The snapshot goes into the widget's SharedPreferences, a
/// derived cache rather than settings (D24), and the provider redraws from it.
class PluginHomeWidgetGateway implements HomeWidgetGateway {
  const PluginHomeWidgetGateway();

  static const _provider = 'com.setwise.app.SetwiseWidgetProvider';

  @override
  Future<void> push(Map<String, String> data) async {
    for (final entry in data.entries) {
      await HomeWidget.saveWidgetData<String>(entry.key, entry.value);
    }
    await HomeWidget.updateWidget(qualifiedAndroidName: _provider);
  }

  @override
  Future<Uri?> initialLaunch() => HomeWidget.initiallyLaunchedFromHomeWidget();

  @override
  Stream<Uri?> get clicks => HomeWidget.widgetClicked;

  @override
  Future<bool> isPinSupported() async => await HomeWidget.isRequestPinWidgetSupported() ?? false;

  @override
  Future<void> requestPin() => HomeWidget.requestPinWidget(qualifiedAndroidName: _provider);
}
