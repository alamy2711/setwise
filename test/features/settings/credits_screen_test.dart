import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/database/database_providers.dart';
import 'package:setwise/core/design_system/design_system.dart';
import 'package:setwise/features/credits/presentation/credits_screen.dart';
import 'package:setwise/l10n/generated/app_localizations.dart';

import '../../helpers/db.dart';

void main() {
  testWidgets('shows the dataset attribution stored by the seeder', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final db = (await tester.runAsync(seededDb))!;
    await tester.pumpWidget(ProviderScope(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
      child: MaterialApp(
        theme: buildSetwiseThemeData(SetwiseTheme.light),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: const CreditsScreen(),
      ),
    ));
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 10));
    }
    expect(find.text('Test notice'), findsOneWidget);
    expect(find.text('Source: https://wger.de'), findsOneWidget);
    expect(find.textContaining('SIL Open Font License'), findsOneWidget);
    expect(find.text('Open-source licences'), findsWidgets);
    await tester.runAsync(db.close);
  });
}
