// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Setwise';

  @override
  String get tagline => 'Every set, remembered.';

  @override
  String get navTrain => 'Train';

  @override
  String get navHistory => 'History';

  @override
  String get navProgress => 'Progress';

  @override
  String get navLibrary => 'Library';

  @override
  String get trainTitle => 'Train';

  @override
  String get trainEmptyTitle => 'Nothing logged yet';

  @override
  String get trainEmptyMessage =>
      'Start a workout whenever you like. Every set you log is remembered for next time.';

  @override
  String get startWorkout => 'Start workout';

  @override
  String get notBuiltYet => 'Workout logging arrives in the next build.';

  @override
  String get historyTitle => 'History';

  @override
  String get historyEmptyTitle => 'No workouts yet';

  @override
  String get historyEmptyMessage =>
      'Finished workouts appear here, newest first. Two in one day is fine.';

  @override
  String get progressTitle => 'Progress';

  @override
  String get progressEmptyTitle => 'Progress starts with your first workout';

  @override
  String get progressEmptyMessage =>
      'Charts and records are calculated from the sets you log, per exercise and per machine.';

  @override
  String get libraryTitle => 'Library';

  @override
  String get libraryEmptyTitle => 'Exercises, machines and routines';

  @override
  String get libraryEmptyMessage =>
      'Your exercise library, gym machines and saved routines will live here.';

  @override
  String get designSystem => 'Design system';

  @override
  String get designSystemSubtitle =>
      'Components and screen previews (debug builds only)';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionDone => 'Done';

  @override
  String get actionUndo => 'Undo';

  @override
  String get actionRetry => 'Retry';

  @override
  String get actionClear => 'Clear search';

  @override
  String get actionDelete => 'Delete';

  @override
  String get actionBack => 'Back';

  @override
  String get actionIncrease => 'Increase';

  @override
  String get actionDecrease => 'Decrease';

  @override
  String get actionBackspace => 'Delete digit';

  @override
  String get setLabel => 'Set';

  @override
  String get lastTimeLabel => 'Last time';

  @override
  String get repsLabel => 'Reps';

  @override
  String get completeSet => 'Complete set';

  @override
  String setCompleted(String number) {
    return 'Set $number done';
  }

  @override
  String get unitKg => 'kg';

  @override
  String get unitLb => 'lb';
}
