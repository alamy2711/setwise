import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:setwise/app/app.dart';
import 'package:setwise/app/router.dart';
import 'package:setwise/core/database/app_database.dart';
import 'package:setwise/core/database/database_providers.dart';
import 'package:setwise/core/design_system/design_system.dart';
import 'package:setwise/core/time/clock.dart';
import 'package:setwise/features/home_widget/application/home_widget_service.dart';
import 'package:setwise/features/home_widget/domain/home_widget_snapshot.dart';
import 'package:setwise/features/workout/data/drift_workout_repository.dart';

import '../../helpers/db.dart';
import 'fake_home_widget_gateway.dart';

/// The whole app over an in-memory database, with the widget's platform side faked. The app
/// starts the widget service after the first frame, as on a phone.
class _App {
  _App._(this.tester, this.db, this.container, this.clock);

  final WidgetTester tester;
  final AppDatabase db;
  final ProviderContainer container;
  final FakeClock clock;

  DriftWorkoutRepository get repo => DriftWorkoutRepository(db, clock);
  GoRouter get router => container.read(routerProvider);
  String get path => router.state.uri.path;

  /// [seed] writes workouts before the app starts.
  static Future<_App> pump(
    WidgetTester tester,
    FakeHomeWidgetGateway gateway, {
    Future<void> Function(DriftWorkoutRepository repo, FakeClock clock)? seed,
  }) async {
    tester.view.physicalSize = const Size(1200, 2700);
    tester.view.devicePixelRatio = 3;
    final clock = testClock();
    final db = (await tester.runAsync(() async {
      final db = await seededDb(clock: clock);
      if (seed != null) await seed(DriftWorkoutRepository(db, clock), clock);
      return db;
    }))!;
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(clock),
        homeWidgetGatewayProvider.overrideWithValue(gateway),
      ],
    );
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const SetwiseApp()));
    final app = _App._(tester, db, container, clock);
    await app.flush();
    return app;
  }

  /// Lets Drift's streams deliver and the service's debounce run out. Frames only: the workout
  /// screen never settles while its clock runs.
  Future<void> flush() async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(milliseconds: 400));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// Runs a database call in the test's fake-async zone, pumping until it completes.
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

  Future<int> sessionCount() async =>
      (await run(() => db.customSelect('SELECT COUNT(*) AS n FROM workout_sessions').getSingle())).read<int>('n');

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

/// One finished bench press workout: a set ticked, finished 48 minutes after it started.
Future<void> _benchWorkout(DriftWorkoutRepository repo, FakeClock clock) async {
  final id = await repo.startSession();
  await repo.addExercise(id, 'wger:bench');
  final set = (await repo.getSession(id))!.exercises.single.sets.first;
  await repo.completeSet(set.id, patch: const SetPatchFixture().patch);
  clock.advance(const Duration(minutes: 48));
  await repo.finishSession(id);
  clock.advance(const Duration(hours: 2));
}

void main() {
  testWidgets('on start, pushes the last finished workout', (tester) async {
    final gateway = FakeHomeWidgetGateway();
    final h = await _App.pump(tester, gateway, seed: _benchWorkout);

    expect(gateway.pushes, isNotEmpty);
    expect(stateOf(gateway.last), 'last');
    expect(gateway.last[HomeWidgetKeys.title], 'Chest');
    expect(gateway.last[HomeWidgetKeys.detail], 'Mon 2 Mar · 1 set · 48 min');
    expect(gateway.last[HomeWidgetKeys.button], 'Start workout');
    expect(gateway.last[HomeWidgetKeys.startedAt], '');
    await h.dispose();
  });

  testWidgets('starting a workout, ticking a set and finishing each push a new snapshot', (tester) async {
    final gateway = FakeHomeWidgetGateway();
    final h = await _App.pump(tester, gateway);
    expect(stateOf(gateway.last), 'empty');
    expect(gateway.last[HomeWidgetKeys.title], 'No workouts yet');

    final started = h.clock.now();
    final id = await h.run(() => h.repo.startSession());
    await h.flush();
    expect(stateOf(gateway.last), 'active');
    expect(gateway.last[HomeWidgetKeys.detail], '0 sets');
    expect(gateway.last[HomeWidgetKeys.button], 'Resume');
    expect(gateway.last[HomeWidgetKeys.startedAt], '${started.millisecondsSinceEpoch}');

    await h.run(() async {
      await h.repo.addExercise(id, 'wger:bench');
      final set = (await h.repo.getSession(id))!.exercises.single.sets.first;
      await h.repo.completeSet(set.id, patch: const SetPatchFixture().patch);
    });
    await h.flush();
    expect(gateway.last[HomeWidgetKeys.title], 'Chest');
    expect(gateway.last[HomeWidgetKeys.detail], '1 set');

    h.clock.advance(const Duration(minutes: 30));
    final before = gateway.pushes.length;
    await h.run(() => h.repo.finishSession(id));
    await h.flush();
    expect(gateway.pushes.length, before + 1, reason: 'one snapshot for the change, not one per signal');
    expect(stateOf(gateway.last), 'last');
    expect(gateway.last[HomeWidgetKeys.detail], 'Mon 2 Mar · 1 set · 30 min');
    await h.dispose();
  });

  testWidgets('the button with no workout starts one and opens it', (tester) async {
    final gateway = FakeHomeWidgetGateway();
    final h = await _App.pump(tester, gateway);
    expect(h.path, Routes.train);

    gateway.tap('workout');
    await h.flush();
    expect(h.path, Routes.workout);
    expect(find.text('Add exercise'), findsOneWidget, reason: 'the empty workout');
    expect(await h.run(() => h.repo.getActive()), isNotNull);
    expect(stateOf(gateway.last), 'active');
    await h.dispose();
  });

  testWidgets('the button with a workout in progress resumes it and never starts another', (tester) async {
    final gateway = FakeHomeWidgetGateway();
    final h = await _App.pump(tester, gateway, seed: (repo, _) => repo.startSession());
    expect(stateOf(gateway.last), 'active');
    h.router.go(Routes.history);
    await h.flush();

    gateway.tap('workout');
    await h.flush();
    expect(h.path, Routes.workout);
    expect(await h.sessionCount(), 1);

    // Tapping again while the workout is open doesn't stack a second copy of it.
    final depth = h.router.routerDelegate.currentConfiguration.matches.length;
    gateway.tap('workout');
    await h.flush();
    expect(h.path, Routes.workout);
    expect(h.router.routerDelegate.currentConfiguration.matches.length, depth);
    expect(await h.sessionCount(), 1);
    await h.dispose();
  });

  testWidgets('the rest of the widget opens Train', (tester) async {
    final gateway = FakeHomeWidgetGateway();
    final h = await _App.pump(tester, gateway);
    h.router.go(Routes.history);
    await h.flush();

    gateway.tap('open');
    await h.flush();
    expect(h.path, Routes.train);
    expect(await h.sessionCount(), 0);
    await h.dispose();
  });

  testWidgets('a cold start from the button starts a workout and opens it', (tester) async {
    final gateway = FakeHomeWidgetGateway(launch: Uri.parse('setwise://widget/workout'));
    final h = await _App.pump(tester, gateway);
    expect(h.path, Routes.workout);
    expect(await h.sessionCount(), 1);
    expect(stateOf(gateway.last), 'active');
    await h.dispose();
  });

  testWidgets('a failing widget never throws out of the service', (tester) async {
    final gateway = _FailingGateway();
    final h = await _App.pump(tester, gateway);
    final service = h.container.read(homeWidgetServiceProvider);
    await h.run(service.resumed);
    gateway.tap('nowhere');
    await h.flush();
    expect(h.path, Routes.train);
    await h.dispose();
  });
}

class _FailingGateway extends FakeHomeWidgetGateway {
  @override
  Future<void> push(Map<String, String> data) async => throw StateError('No launcher');
}
