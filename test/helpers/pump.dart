import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/design_system/design_system.dart';
import 'package:setwise/l10n/generated/app_localizations.dart';

/// Pumps [child] inside the Setwise theme and localizations.
Future<void> pumpSw(WidgetTester tester, Widget child, {bool dark = false}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: buildSetwiseThemeData(dark ? SetwiseTheme.dark : SetwiseTheme.light),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: Center(child: child)),
    ),
  );
  await tester.pump();
}
