import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/core/database/app_database.dart';
import 'package:setwise/core/database/database_providers.dart';
import 'package:setwise/core/design_system/design_system.dart';
import 'package:setwise/core/notifications/notification_permission.dart';
import 'package:setwise/core/time/clock.dart';
import 'package:setwise/features/backup/application/backup_providers.dart';
import 'package:setwise/features/backup/data/backup_archive.dart';
import 'package:setwise/features/backup/data/backup_service.dart';
import 'package:setwise/features/settings/data/drift_settings_repository.dart';
import 'package:setwise/features/settings/domain/settings.dart';
import 'package:setwise/features/settings/presentation/settings_screen.dart';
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

class _Files implements BackupFiles {
  _Files() : dir = Directory.systemTemp.createTempSync('setwise-settings-test');

  final Directory dir;
  File? shared;
  List<int>? toPick;

  @override
  Future<File> exportFile(String fileName) async => File('${dir.path}/$fileName');

  @override
  Future<void> share(File zip) async => shared = zip;

  @override
  Future<String?> pick() async {
    if (toPick == null) return null;
    final f = File('${dir.path}/picked.zip')..writeAsBytesSync(toPick!);
    return f.path;
  }
}

/// Lets Drift's streams deliver, then rebuilds.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 25; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
    await tester.pump(const Duration(milliseconds: 10));
  }
}

void main() {
  late AppDatabase db;
  late _Files files;

  Future<void> pump(WidgetTester tester, {bool granted = false, _Permission? permission}) async {
    // Tall enough for the whole screen, so every row is on screen and tappable.
    await tester.binding.setSurfaceSize(const Size(420, 3000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    db = (await tester.runAsync(seededDb))!;
    files = _Files();
    addTearDown(() => files.dir.deleteSync(recursive: true));
    final clock = testClock();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(clock),
          notificationPermissionProvider.overrideWithValue(permission ?? _Permission(granted)),
          backupFilesProvider.overrideWithValue(files),
          backupServiceProvider.overrideWithValue(
            BackupService(db, clock: clock, loadDataset: () async => fixtureDataset()),
          ),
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

  Future<Settings> stored(WidgetTester tester) async => (await tester.runAsync(() => DriftSettingsRepository(db).get()))!;

  /// Clears any toast (and its timer) and closes the database.
  Future<void> finish(WidgetTester tester) async {
    SwToast.dismiss();
    await tester.pump();
    await tester.runAsync(db.close);
  }

  testWidgets('shows the stored values', (tester) async {
    await pump(tester);
    expect(find.text('2.5 kg'), findsOneWidget);
    expect(find.text('5 lb'), findsOneWidget);
    expect(find.text('1:30'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('steps and rest change with taps, within their limits', (tester) async {
    await pump(tester);
    Finder plusOf(String label) => find.descendant(
          of: find.ancestor(of: find.bySemanticsLabel(RegExp('^$label, ')), matching: find.byType(Row)).first,
          matching: find.bySemanticsLabel('Increase'),
        );
    await tester.tap(plusOf('Step in kg'));
    await settle(tester);
    expect((await stored(tester)).incrementKg, 2.75);
    expect(find.text('2.75 kg'), findsOneWidget);
    await tester.tap(plusOf('Default rest'));
    await settle(tester);
    expect((await stored(tester)).restSeconds, 105);
    expect(find.text('1:45'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('dark is the default theme and is offered first', (tester) async {
    await pump(tester);
    expect((await stored(tester)).themeMode, ThemeMode.dark);
    await tester.tap(find.text('Light'));
    await settle(tester);
    expect((await stored(tester)).themeMode, ThemeMode.light);
    await finish(tester);
  });

  testWidgets('turning off auto-start persists it', (tester) async {
    await pump(tester);
    expect((await stored(tester)).restAutoStart, isTrue);
    await tester.tap(find.text('Start after each set'));
    await settle(tester);
    expect((await stored(tester)).restAutoStart, isFalse);
    await finish(tester);
  });

  testWidgets('notify stays off when permission is denied, and says why', (tester) async {
    final permission = _Permission(false);
    await pump(tester, permission: permission);
    await tester.tap(find.text('Notify when rest is over'));
    await settle(tester);
    expect(permission.asked, 1);
    expect((await stored(tester)).restNotify, isFalse);
    expect(find.textContaining('Notifications are off for Setwise'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('notify turns on when permission is granted', (tester) async {
    await pump(tester, granted: true);
    await tester.tap(find.text('Notify when rest is over'));
    await settle(tester);
    expect((await stored(tester)).restNotify, isTrue);
    await finish(tester);
  });

  testWidgets('the unit segment switches the default unit', (tester) async {
    await pump(tester);
    await tester.tap(find.text('lb').first);
    await settle(tester);
    expect((await stored(tester)).defaultUnit.dbValue, 'lb');
    await finish(tester);
  });

  testWidgets('back up now shares a dated zip holding data.json', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Back up now'));
    await settle(tester);
    expect(files.shared!.path, endsWith('setwise-backup-2026-03-02.zip'));
    final data = BackupArchive.unpack(files.shared!.readAsBytesSync());
    expect(data['app'], 'setwise');
    await finish(tester);
  });

  testWidgets('a file that is not a backup is refused with a message and nothing changes', (tester) async {
    await pump(tester);
    files.toPick = utf8.encode('not a zip');
    await tester.tap(find.text('Restore from a backup'));
    await settle(tester);
    expect(find.text("That file isn't a zip Setwise can read."), findsOneWidget);
    expect(find.text('Restore this backup?'), findsNothing);
    await finish(tester);
  });

  testWidgets('a valid backup asks for confirmation before replacing anything', (tester) async {
    await pump(tester);
    await tester.runAsync(() => DriftSettingsRepository(db).set(SettingsKeys.restSeconds, 45));
    final backup = (await tester.runAsync(() async {
      final s = BackupService(db, clock: testClock(), loadDataset: () async => fixtureDataset());
      return BackupArchive.pack(BackupService.encode(await s.exportData()));
    }))!;
    await tester.runAsync(() => DriftSettingsRepository(db).set(SettingsKeys.restSeconds, 200));
    files.toPick = backup;

    await tester.tap(find.text('Restore from a backup'));
    await settle(tester);
    expect(find.text('Restore this backup?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect((await stored(tester)).restSeconds, 200, reason: 'cancelled: nothing replaced');

    await tester.tap(find.text('Restore from a backup'));
    await settle(tester);
    await tester.tap(find.text('Restore'));
    await settle(tester);
    expect((await stored(tester)).restSeconds, 45);
    expect(find.text('Backup restored.'), findsOneWidget);
    await finish(tester);
  });
}
