import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setwise/features/home_widget/application/home_widget_snapshot_builder.dart';
import 'package:setwise/features/home_widget/domain/home_widget_snapshot.dart';
import 'package:setwise/l10n/generated/app_localizations.dart';

void main() {
  final l = lookupAppLocalizations(const Locale('en'));
  final now = DateTime(2026, 11, 5, 9);

  // Sets up intl's date data, as the app's localization delegates do.
  setUpAll(() => GlobalMaterialLocalizations.delegate.load(const Locale('en')));

  /// A workout on Tuesday 3 November 2026, started at 18:05 in UTC+1.
  WidgetWorkout workout({
    String? title,
    List<String> categories = const ['Chest', 'Back'],
    int sets = 12,
    Duration? length = const Duration(minutes: 48, seconds: 40),
    DateTime? startedAt,
  }) {
    final start = startedAt ?? DateTime.utc(2026, 11, 3, 17, 5);
    return WidgetWorkout(
      title: title,
      categoryNames: categories,
      startedAt: start,
      endedAt: length == null ? null : start.add(length),
      utcOffsetMinutes: 60,
      completedSets: sets,
    );
  }

  group('workout in progress', () {
    test('shows the title, the set count and the start time for the live clock', () {
      final w = workout(sets: 8, length: null);
      final s = buildHomeWidgetSnapshot(HomeWidgetData(active: w, last: workout()), l, now: now);
      expect(s.state, HomeWidgetState.active);
      expect(s.label, 'In progress');
      expect(s.title, 'Chest and back');
      expect(s.detail, '8 sets');
      expect(s.button, 'Resume');
      expect(s.buttonDescription, 'Resume the workout');
      // intl puts a narrow no-break space before PM.
      expect(s.description, 'Workout in progress: Chest and back. Started at 6:05\u202fPM, 8 sets.');
      expect(s.startedAt, w.startedAt);
    });

    test('a real zero and a single set', () {
      expect(buildHomeWidgetSnapshot(HomeWidgetData(active: workout(sets: 0)), l, now: now).detail, '0 sets');
      expect(buildHomeWidgetSnapshot(HomeWidgetData(active: workout(sets: 1)), l, now: now).detail, '1 set');
    });

    test('the workout title falls back to "Workout" with no exercises', () {
      final s = buildHomeWidgetSnapshot(HomeWidgetData(active: workout(categories: const [])), l, now: now);
      expect(s.title, 'Workout');
    });
  });

  group('last workout', () {
    test('shows the date, set count and length', () {
      final s = buildHomeWidgetSnapshot(HomeWidgetData(last: workout()), l, now: now);
      expect(s.state, HomeWidgetState.last);
      expect(s.label, 'Last workout');
      expect(s.title, 'Chest and back');
      expect(s.detail, 'Tue 3 Nov · 12 sets · 48 min');
      expect(s.button, 'Start workout');
      expect(s.buttonDescription, 'Start a workout');
      expect(s.description, 'Last workout: Chest and back, Tue 3 Nov, 12 sets, 48 min.');
      expect(s.startedAt, isNull);
    });

    test("the user's own title wins over the categories", () {
      final s = buildHomeWidgetSnapshot(HomeWidgetData(last: workout(title: 'Push day')), l, now: now);
      expect(s.title, 'Push day');
    });

    test('three categories, lower-cased after the first', () {
      final s = buildHomeWidgetSnapshot(
        HomeWidgetData(last: workout(categories: const ['Legs', 'Chest', 'Back'])),
        l,
        now: now,
      );
      expect(s.title, 'Legs, chest and back');
    });

    test('the date is absolute (never "Today") and in the recorded time zone', () {
      // 23:30 UTC on 4 November is 00:30 on Thursday 5 November at UTC+1: today, written as a date.
      final s = buildHomeWidgetSnapshot(
        HomeWidgetData(last: workout(startedAt: DateTime.utc(2026, 11, 4, 23, 30))),
        l,
        now: now,
      );
      expect(s.detail, 'Thu 5 Nov · 12 sets · 48 min');
    });

    test('an earlier year carries the year; long workouts stay in minutes', () {
      final s = buildHomeWidgetSnapshot(
        HomeWidgetData(last: workout(startedAt: DateTime.utc(2025, 12, 30, 17), length: const Duration(minutes: 95))),
        l,
        now: now,
      );
      expect(s.detail, 'Tue 30 Dec 2025 · 12 sets · 95 min');
    });

    test('a workout with no end time leaves the length out', () {
      final s = buildHomeWidgetSnapshot(HomeWidgetData(last: workout(sets: 1, length: null)), l, now: now);
      expect(s.detail, 'Tue 3 Nov · 1 set');
    });
  });

  test('no workouts yet: one line and the start button', () {
    final s = buildHomeWidgetSnapshot(const HomeWidgetData(), l, now: now);
    expect(s.state, HomeWidgetState.empty);
    expect(s.label, '');
    expect(s.title, 'No workouts yet');
    expect(s.detail, 'Your last workout shows here.');
    expect(s.button, 'Start workout');
    expect(s.description, 'No workouts yet. Your last workout shows here.');
  });

  test('the widget data is all strings, with the start time as epoch milliseconds', () {
    final w = workout(sets: 3, length: null);
    final data = buildHomeWidgetSnapshot(HomeWidgetData(active: w), l, now: now).toWidgetData();
    expect(data[HomeWidgetKeys.state], 'active');
    expect(data[HomeWidgetKeys.startedAt], '${w.startedAt.millisecondsSinceEpoch}');
    expect(data[HomeWidgetKeys.detail], '3 sets');
    final empty = buildHomeWidgetSnapshot(const HomeWidgetData(), l, now: now).toWidgetData();
    expect(empty[HomeWidgetKeys.state], 'empty');
    expect(empty[HomeWidgetKeys.startedAt], '');
  });

  test('launch URIs', () {
    expect(HomeWidgetLaunch.fromUri(Uri.parse('setwise://widget/workout')), HomeWidgetLaunch.workout);
    expect(HomeWidgetLaunch.fromUri(Uri.parse('setwise://widget/open')), HomeWidgetLaunch.open);
    expect(HomeWidgetLaunch.fromUri(Uri.parse('setwise://widget/other')), isNull);
    expect(HomeWidgetLaunch.fromUri(Uri.parse('https://widget/workout')), isNull);
    expect(HomeWidgetLaunch.fromUri(Uri()), isNull);
    expect(HomeWidgetLaunch.fromUri(null), isNull);
  });
}
