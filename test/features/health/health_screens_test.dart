import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/app/providers.dart';
import 'package:setwise/app/router.dart';
import 'package:setwise/core/database/app_database.dart';
import 'package:setwise/core/database/database_providers.dart';
import 'package:setwise/core/design_system/design_system.dart';
import 'package:setwise/core/time/clock.dart';
import 'package:setwise/features/health/application/health_providers.dart';
import 'package:setwise/features/health/domain/health.dart';
import 'package:setwise/features/health/presentation/health_privacy_screen.dart';
import 'package:setwise/features/settings/data/drift_settings_repository.dart';
import 'package:setwise/features/settings/domain/settings.dart';
import 'package:setwise/features/settings/presentation/settings_screen.dart';
import 'package:setwise/l10n/generated/app_localizations.dart';

import '../../helpers/db.dart';
import '../library/library_harness.dart';
import 'fake_health_gateway.dart';

/// Lets Drift's streams and the fake gateway deliver, then rebuilds.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 25; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
    await tester.pump(const Duration(milliseconds: 10));
  }
}

void main() {
  group('Settings → Health Connect', () {
    late AppDatabase db;

    Future<void> pump(WidgetTester tester, FakeHealthGateway gateway) async {
      await tester.binding.setSurfaceSize(const Size(420, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      db = (await tester.runAsync(seededDb))!;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            clockProvider.overrideWithValue(testClock()),
            healthGatewayProvider.overrideWithValue(gateway),
          ],
          child: MaterialApp(
            theme: buildSetwiseThemeData(SetwiseTheme.light),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const SettingsScreen(),
          ),
        ),
      );
      await settle(tester);
    }

    Future<Settings> stored(WidgetTester tester) async =>
        (await tester.runAsync(() => DriftSettingsRepository(db).get()))!;

    Future<void> finish(WidgetTester tester) async {
      SwToast.dismiss();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.runAsync(db.close);
    }

    Future<void> turnOn(WidgetTester tester) async {
      await tester.ensureVisible(find.text('Sync with Health Connect'));
      await tester.tap(find.text('Sync with Health Connect'));
      await settle(tester);
    }

    testWidgets('permission granted: sync turns on, runs, and shows when it last ran', (tester) async {
      final gateway = FakeHealthGateway(permitted: false);
      await pump(tester, gateway);
      expect(find.text('Privacy'), findsNothing);

      await turnOn(tester);
      expect(gateway.requests, 1);
      expect((await stored(tester)).healthEnabled, isTrue);
      expect(find.text('Sync is on'), findsOneWidget);
      expect(gateway.reads, 1);
      expect(find.text('Synced just now'), findsOneWidget);
      expect(find.text('Privacy'), findsOneWidget);

      // The status line syncs again.
      await tester.tap(find.text('Synced just now'));
      await settle(tester);
      expect(gateway.reads, 2);
      expect(find.text('Synced'), findsOneWidget);

      // Off again: the readings stay, and the toast says so.
      await tester.tap(find.text('Sync with Health Connect'));
      await settle(tester);
      expect((await stored(tester)).healthEnabled, isFalse);
      expect(find.text('Sync is off. Imported weights stay.'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('permission denied: sync stays off and says why', (tester) async {
      final gateway = FakeHealthGateway(permitted: false, grantOnRequest: false);
      await pump(tester, gateway);
      await turnOn(tester);
      expect(gateway.requests, 1);
      expect((await stored(tester)).healthEnabled, isFalse);
      expect(find.text('Permission needed to sync'), findsOneWidget);
      expect(gateway.reads, 0);
      await finish(tester);
    });

    testWidgets('Health Connect not installed: sync stays off, nothing is asked', (tester) async {
      final gateway = FakeHealthGateway(availabilityValue: HealthAvailability.notInstalled);
      await pump(tester, gateway);
      await turnOn(tester);
      expect(gateway.requests, 0);
      expect((await stored(tester)).healthEnabled, isFalse);
      expect(find.text('Health Connect isn\'t installed'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('permission taken back later: the group asks for it again', (tester) async {
      final gateway = FakeHealthGateway(permitted: false);
      await pump(tester, gateway);
      await tester.runAsync(() => DriftSettingsRepository(db).set(SettingsKeys.healthEnabled, true));
      await settle(tester);
      expect(find.text('Permission needed'), findsOneWidget);
      await tester.ensureVisible(find.text('Tap to allow access'));
      await tester.tap(find.text('Tap to allow access'));
      await settle(tester);
      expect(gateway.requests, 1);
      expect(find.text('Tap to allow access'), findsNothing);
      expect(find.text('Synced just now'), findsOneWidget);
      await finish(tester);
    });
  });

  group('Body', () {
    Future<void> openBody(LibraryHarness h) async {
      h.router.go(Routes.progress);
      await h.settle();
      await h.tap(find.text('Body'));
    }

    testWidgets('steps: today, the 7-day average and 30 bars, only while sync is on', (tester) async {
      final gateway = FakeHealthGateway(steps: [6000, 7000, 8000, 9000, 10000, 11000, 12000, 4321]);
      final h = await LibraryHarness.pump(
        tester,
        location: Routes.train,
        overrides: [healthGatewayProvider.overrideWithValue(gateway)],
      );
      await openBody(h);
      expect(find.text('Steps'), findsNothing);

      await h.run(() => h.container.read(settingsRepositoryProvider).set(SettingsKeys.healthEnabled, true));
      await h.settle();
      await tester.scrollUntilVisible(find.text('4,321'), 300);
      expect(find.text('Steps'), findsOneWidget);
      expect(find.text('7-day average 9,000', skipOffstage: false), findsOneWidget);
      expect(find.bySemanticsLabel('4,321 steps today, 7-day average 9,000'), findsOneWidget);
      expect(find.byType(SwBarChart), findsOneWidget);
      await h.dispose();
    });

    testWidgets('steps: no permission says so instead of showing zeros', (tester) async {
      final gateway = FakeHealthGateway(permitted: false, steps: [5000]);
      final h = await LibraryHarness.pump(
        tester,
        location: Routes.train,
        overrides: [healthGatewayProvider.overrideWithValue(gateway)],
      );
      await h.run(() => h.container.read(settingsRepositoryProvider).set(SettingsKeys.healthEnabled, true));
      await openBody(h);
      await tester.scrollUntilVisible(find.text('Permission needed'), 300);
      expect(find.text('Settings'), findsOneWidget);
      expect(find.byType(SwBarChart), findsNothing);
      await h.dispose();
    });

    testWidgets('a reading from Health Connect is read-only', (tester) async {
      final h = await LibraryHarness.pump(tester, location: Routes.train);
      final at = DateTime(2026, 3, 1, 8);
      await h.run(() => h.db.into(h.db.bodyMeasurements).insert(BodyMeasurementsCompanion.insert(
            id: 'imported',
            typeId: 'body_weight',
            measuredAt: at.ms,
            utcOffsetMinutes: at.timeZoneOffset.inMinutes,
            value: 80.5,
            createdAt: at.ms,
            updatedAt: at.ms,
            source: const Value('health_connect'),
            externalId: const Value('rec-1'),
            externalOrigin: const Value('com.scale.app'),
          )));
      h.router.go(Routes.bodyMeasurementPath('body_weight'));
      await h.settle();
      expect(find.text('From Health Connect'), findsOneWidget);

      await h.tap(find.bySemanticsLabel('Yesterday, 80.5 kg, from Health Connect, read-only'));
      expect(find.text('Read-only. Change it in the app that recorded it.'), findsOneWidget);
      expect(find.text('Recorded by com.scale.app'), findsOneWidget);
      expect(find.text('Edit'), findsNothing);
      expect(find.text('Delete'), findsNothing);
      await h.tap(find.text('Close'));
      expect(await h.run(() => h.db.select(h.db.bodyMeasurements).get()), hasLength(1));
      await h.dispose();
    });
  });

  testWidgets('privacy screen opened by Health Connect goes back to Train', (tester) async {
    final h = await LibraryHarness.pump(tester, location: Routes.healthPrivacy);
    expect(find.byType(HealthPrivacyScreen), findsOneWidget);
    expect(find.text('Reads'), findsOneWidget);
    expect(find.text('Writes'), findsOneWidget);
    await h.tap(find.bySemanticsLabel('Back'));
    expect(h.router.state.matchedLocation, Routes.train);
    await h.dispose();
  });
}
