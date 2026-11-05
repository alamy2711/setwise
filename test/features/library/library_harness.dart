import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:setwise/app/app.dart';
import 'package:setwise/app/router.dart';
import 'package:setwise/core/database/app_database.dart';
import 'package:setwise/core/database/database_providers.dart';
import 'package:setwise/core/design_system/components/library_body_picker.dart';
import 'package:setwise/core/design_system/design_system.dart';
import 'package:setwise/core/time/clock.dart';

import '../../helpers/db.dart';

/// The whole app over a seeded in-memory database, on a phone-sized screen.
class LibraryHarness {
  LibraryHarness._(this.tester, this.db, this.container);

  final WidgetTester tester;
  final AppDatabase db;
  final ProviderContainer container;

  GoRouter get router => container.read(routerProvider);

  /// [overrides] add to the database and clock, e.g. a temporary photo store or a fake picker.
  static Future<LibraryHarness> pump(
    WidgetTester tester, {
    String location = Routes.library,
    List<Override> overrides = const [],
  }) async {
    // The body map's art, so the muscle pickers can be tapped.
    await tester.runAsync(() => BodyArt.ensureLoaded(rootBundle));
    tester.view.physicalSize = const Size(1200, 2700);
    tester.view.devicePixelRatio = 3;
    final db = (await tester.runAsync(() => seededDb()))!;
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(testClock()),
        ...overrides,
      ],
    );
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const SetwiseApp()));
    final h = LibraryHarness._(tester, db, container);
    h.router.go(location);
    await h.settle();
    return h;
  }

  /// Lets Drift's stream queries deliver (they run in the fake-async zone), then settles.
  Future<void> settle() async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pumpAndSettle();
  }

  Future<void> tap(Finder f) async {
    // A focused field scrolls itself back into view; let go of it as a finger elsewhere would.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await settle();
  }

  /// Runs a database call in the test's fake-async zone, pumping until it completes. Calls made
  /// through `runAsync` would wait forever on Drift work queued in the fake zone.
  Future<T> run<T>(Future<T> Function() body) async {
    var done = false;
    late T result;
    Object? error;
    unawaited(body().then((v) {
      result = v;
      done = true;
    }, onError: (Object e) {
      error = e;
      done = true;
    }));
    for (var i = 0; i < 200 && !done; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
    if (error != null) throw error!;
    if (!done) throw StateError('Database call did not complete');
    return result;
  }

  Future<void> dispose() async {
    SwToast.dismiss();
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
    await tester.pump(const Duration(seconds: 1));
    final closing = db.close();
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(() => closing);
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  }
}

/// The text input of the [SwTextField] labelled [label].
Finder fieldLabeled(String label) =>
    find.descendant(of: find.widgetWithText(SwTextField, label), matching: find.byType(TextField));

/// The muscle [name] on the body picker on screen.
Finder muscleOnPicker(String name) =>
    find.descendant(of: find.byType(SwBodyPicker), matching: find.bySemanticsLabel(name));

extension MuscleTaps on LibraryHarness {
  /// Taps the figure where [name] is drawn, as a finger would: the picker finds the muscle there.
  Future<void> tapMuscle(String name) async {
    final f = muscleOnPicker(name);
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(f));
    await settle();
  }
}
