import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/app/app.dart';
import 'package:setwise/core/database/app_database.dart';
import 'package:setwise/core/database/database_providers.dart';
import 'package:setwise/core/time/clock.dart';

/// Pumps the whole app (router, theme, l10n) over [db] with a controllable clock.
Future<ProviderContainer> pumpApp(WidgetTester tester, AppDatabase db, {FakeClock? clock}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      clockProvider.overrideWithValue(clock ?? FakeClock(DateTime(2026, 3, 2, 18))),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const SetwiseApp()));
  await settle(tester);
  return container;
}

/// Lets database streams deliver and short animations finish, without waiting on periodic timers.
Future<void> settle(WidgetTester tester, [int frames = 12]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}
