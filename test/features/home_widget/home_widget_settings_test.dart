import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/design_system/design_system.dart';
import 'package:setwise/features/home_widget/application/home_widget_service.dart';
import 'package:setwise/features/home_widget/presentation/home_widget_settings.dart';
import 'package:setwise/l10n/generated/app_localizations.dart';

import 'fake_home_widget_gateway.dart';

void main() {
  Future<void> pump(WidgetTester tester, FakeHomeWidgetGateway gateway) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [homeWidgetGatewayProvider.overrideWithValue(gateway)],
        child: MaterialApp(
          theme: buildSetwiseThemeData(SetwiseTheme.light),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: HomeWidgetSettingsGroup()),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('when the launcher supports it, the row asks it to add the widget', (tester) async {
    final gateway = FakeHomeWidgetGateway(pinSupported: true);
    await pump(tester, gateway);
    expect(find.text('Home screen'), findsOneWidget);
    expect(find.text('Start a workout from your home screen.'), findsOneWidget);

    await tester.tap(find.text('Add the widget'));
    await tester.pump();
    expect(gateway.pinRequests, 1);
  });

  testWidgets('otherwise the row says where to find the widget', (tester) async {
    final gateway = FakeHomeWidgetGateway();
    await pump(tester, gateway);
    expect(find.text('Add the widget'), findsOneWidget);
    expect(find.text('Long-press your home screen, then tap Widgets.'), findsOneWidget);

    await tester.tap(find.text('Add the widget'));
    await tester.pump();
    expect(gateway.pinRequests, 0);
  });
}
