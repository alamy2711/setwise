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

  @override
  String get actionSave => 'Save';

  @override
  String get actionEdit => 'Edit';

  @override
  String get actionAdd => 'Add';

  @override
  String get actionRemove => 'Remove';

  @override
  String get actionRestore => 'Restore';

  @override
  String get actionArchive => 'Archive';

  @override
  String get actionUnarchive => 'Unarchive';

  @override
  String get actionMore => 'More options';

  @override
  String get actionClose => 'Close';

  @override
  String get actionCreate => 'Create';

  @override
  String get actionSettings => 'Settings';

  @override
  String get actionFilter => 'Filters';

  @override
  String get actionClearFilters => 'Clear filters';

  @override
  String get searchExercisesHint => 'Search exercises';

  @override
  String get trackingWeightReps => 'Weight and reps';

  @override
  String get trackingBodyweightReps => 'Bodyweight reps';

  @override
  String get trackingWeightedBodyweight => 'Bodyweight plus weight';

  @override
  String get trackingAssistedBodyweight => 'Assisted bodyweight';

  @override
  String get trackingRepsOnly => 'Reps only';

  @override
  String get trackingDuration => 'Time';

  @override
  String get trackingWeightDuration => 'Weight and time';

  @override
  String get trackingDistanceDuration => 'Distance and time';

  @override
  String get setTypeWarmup => 'Warm-up';

  @override
  String get setTypeWorking => 'Working';

  @override
  String get setTypeDrop => 'Drop set';

  @override
  String get setTypeFailure => 'To failure';

  @override
  String get setTypeBackoff => 'Back-off';

  @override
  String get setBadgeWarmup => 'W';

  @override
  String get setBadgeDrop => 'D';

  @override
  String get setBadgeFailure => 'F';

  @override
  String get setBadgeBackoff => 'B';

  @override
  String get unitLevel => 'level';

  @override
  String get unitLevelLong => 'Pin position';

  @override
  String get unitDefault => 'Default unit';

  @override
  String get unitSeconds => 's';

  @override
  String get unitMeters => 'm';

  @override
  String get unitKm => 'km';

  @override
  String get pickerTitle => 'Add exercise';

  @override
  String get pickerPinned => 'Pinned';

  @override
  String get pickerFavorites => 'Favourites';

  @override
  String get pickerFrequent => 'Often';

  @override
  String get pickerRecent => 'Recent';

  @override
  String get pickerAll => 'All exercises';

  @override
  String get pickerResults => 'Results';

  @override
  String pickerNoResults(String query) {
    return 'No exercise called “$query”';
  }

  @override
  String pickerCreate(String name) {
    return 'Create “$name”';
  }

  @override
  String get exerciseArchived => 'Archived';

  @override
  String get exerciseCustom => 'Your exercise';

  @override
  String get loadingLabel => 'Loading';

  @override
  String get genericError => 'Something went wrong reading your data.';
}
