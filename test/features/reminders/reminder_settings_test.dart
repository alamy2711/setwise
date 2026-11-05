import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/database/app_database.dart';
import 'package:setwise/core/database/database_providers.dart';
import 'package:setwise/core/design_system/design_system.dart';
import 'package:setwise/core/notifications/notification_permission.dart';
import 'package:setwise/core/time/clock.dart';
import 'package:setwise/features/reminders/presentation/reminder_settings.dart';
import 'package:setwise/features/settings/data/drift_settings_repository.dart';
import 'package:setwise/features/settings/domain/settings.dart';
import 'package:setwise/l10n/generated/app_localizations.dart';

import '../../helpers/db.dart';

class _Permission implements NotificationPermission {
  _Permission(this.granted);

  final bool granted;
  int asked = 0;

  @override
  Future<bool> request() async {
    asked++;
    return granted;
  }
}

/// Lets Drift's streams deliver, then rebuilds.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
    await tester.pump(const Duration(milliseconds: 10));
  }
}

void main() {
  late AppDatabase db;
  late _Permission permission;

  Future<void> pump(WidgetTester tester, {bool granted = true, Map<String, Object> stored = const {}}) async {
    await tester.binding.setSurfaceSize(const Size(400, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    db = (await tester.runAsync(seededDb))!;
    for (final MapEntry(:key, :value) in stored.entries) {
      await tester.runAsync(() => DriftSettingsRepository(db).set(key, value));
    }
    permission = _Permission(granted);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(testClock()),
          notificationPermissionProvider.overrideWithValue(permission),
        ],
        child: MaterialApp(
          theme: buildSetwiseThemeData(SetwiseTheme.light),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: ListView(children: const [ReminderSettingsGroup()])),
        ),
      ),
    );
    await settle(tester);
  }

  Future<Settings> stored(WidgetTester tester) async => (await tester.runAsync(() => DriftSettingsRepository(db).get()))!;

  Future<void> finish(WidgetTester tester) async {
    SwToast.dismiss();
    await tester.pump();
    await tester.runAsync(db.close);
  }

  testWidgets('turning the workout reminder on asks for permission and shows days and time', (tester) async {
    await pump(tester);
    expect(find.text('Mon'), findsNothing);
    expect(find.text('Skips days already done. Stops after two weeks without opening Setwise.'), findsOneWidget);

    await tester.tap(find.text('Workout reminder'));
    await settle(tester);
    expect(permission.asked, 1);
    expect((await stored(tester)).workoutReminderEnabled, isTrue);
    expect(find.text('Mon'), findsOneWidget);
    expect(find.text('6:00 PM'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('a refused permission leaves the reminder off and says why', (tester) async {
    await pump(tester, granted: false);
    await tester.tap(find.text('Check-in reminder'));
    await settle(tester);
    expect(permission.asked, 1);
    expect((await stored(tester)).checkinReminderEnabled, isFalse);
    expect(find.text('Notifications are off. Allow them in Android settings.'), findsOneWidget);
    expect(find.text('8:00 AM'), findsNothing);
    await finish(tester);
  });

  testWidgets('turning a reminder off asks nothing', (tester) async {
    await pump(tester, stored: {SettingsKeys.checkinReminderEnabled: true});
    expect(find.text('8:00 AM'), findsOneWidget);
    await tester.tap(find.text('Check-in reminder'));
    await settle(tester);
    expect(permission.asked, 0);
    expect((await stored(tester)).checkinReminderEnabled, isFalse);
    await finish(tester);
  });

  testWidgets('toggling a weekday stores it, and each day reads its full name and state', (tester) async {
    await pump(tester, stored: {SettingsKeys.workoutReminderEnabled: true});
    final handle = tester.ensureSemantics();
    expect(tester.getSemantics(find.bySemanticsLabel('Monday')), isSemantics(isSelected: true, isButton: true));
    expect(tester.getSemantics(find.bySemanticsLabel('Tuesday')), isSemantics(isSelected: false));
    // Every day toggle is at least a 48 dp target.
    for (final d in ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']) {
      final size = tester.getSize(find.ancestor(of: find.text(d), matching: find.byType(SwPressable)));
      expect(size.width >= SwSize.touch && size.height >= SwSize.touch, isTrue, reason: d);
    }

    await tester.tap(find.text('Tue'));
    await settle(tester);
    expect((await stored(tester)).workoutReminderDays, {1, 2, 3, 5});
    await tester.tap(find.text('Mon'));
    await settle(tester);
    expect((await stored(tester)).workoutReminderDays, {2, 3, 5});
    expect(tester.getSemantics(find.bySemanticsLabel('Monday')), isSemantics(isSelected: false));
    handle.dispose();
    await finish(tester);
  });

  testWidgets('the time chip reads its time', (tester) async {
    await pump(tester, stored: {SettingsKeys.workoutReminderEnabled: true, SettingsKeys.workoutReminderDays: ''});
    final handle = tester.ensureSemantics();
    expect(find.bySemanticsLabel('Time, 6:00 PM'), findsOneWidget);
    expect(tester.getSemantics(find.bySemanticsLabel('Monday')), isSemantics(isSelected: false));
    handle.dispose();
    await finish(tester);
  });

  testWidgets('the time is picked with the time picker and stored as minutes', (tester) async {
    await pump(tester, stored: {SettingsKeys.workoutReminderEnabled: true});
    await tester.tap(find.text('6:00 PM'));
    await tester.pumpAndSettle();
    expect(find.text('Workout reminder time'), findsOneWidget);
    // Switch to text entry and type 7:30 (PM stays selected).
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '7');
    await tester.enterText(fields.at(1), '30');
    await tester.tap(find.text('OK'));
    await settle(tester);
    expect((await stored(tester)).workoutReminderMinutes, 19 * 60 + 30);
    expect(find.text('7:30 PM'), findsOneWidget);
    await finish(tester);
  });
}
