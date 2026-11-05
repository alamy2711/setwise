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
  String get workoutTitleFallback => 'Workout';

  @override
  String workoutTitleTwo(String a, String b) {
    return '$a and $b';
  }

  @override
  String workoutTitleThree(String a, String b, String c) {
    return '$a, $b and $c';
  }

  @override
  String workoutElapsed(int minutes) {
    return '$minutes min in';
  }

  @override
  String get workoutFinish => 'Finish';

  @override
  String get workoutAddExercise => 'Add exercise';

  @override
  String get workoutAddSet => 'Add set';

  @override
  String get workoutEmptyTitle => 'Add your first exercise';

  @override
  String get workoutEmptyMessage =>
      'Pick from your pinned and recent exercises, or search the library.';

  @override
  String get workoutNoneActiveTitle => 'No workout in progress';

  @override
  String get workoutNoneActiveMessage =>
      'Start one from the Train tab whenever you\'re ready.';

  @override
  String get workoutFinishTitle => 'Finish workout?';

  @override
  String workoutFinishMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sets ticked.',
      one: '1 set ticked.',
    );
    return '$_temp0';
  }

  @override
  String get workoutFinishUnticked =>
      'Sets you didn\'t tick stay as not done if they have values, and empty ones are removed.';

  @override
  String get workoutFinishNothingTitle => 'Nothing ticked yet';

  @override
  String get workoutFinishNothingMessage =>
      'No set was ticked, so there is nothing to save. Discard this workout?';

  @override
  String get workoutDiscard => 'Discard workout';

  @override
  String get workoutDiscardTitle => 'Discard this workout?';

  @override
  String get workoutDiscardEmpty =>
      'Nothing was ticked, so it will be deleted.';

  @override
  String workoutDiscardTrash(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'It moves to the trash with its $count ticked sets.',
      one: 'It moves to the trash with its 1 ticked set.',
    );
    return '$_temp0 You can restore it for 30 days.';
  }

  @override
  String get workoutRename => 'Rename workout';

  @override
  String get workoutNameLabel => 'Name';

  @override
  String get workoutNameHelper =>
      'Leave empty to name it after what you trained.';

  @override
  String get workoutNotes => 'Workout notes';

  @override
  String get workoutNotesLabel => 'Notes';

  @override
  String get workoutMinimize => 'Back to tabs';

  @override
  String get workoutInProgress => 'Workout in progress';

  @override
  String get workoutResume => 'Resume';

  @override
  String workoutSetsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sets',
      one: '1 set',
      zero: 'No sets yet',
    );
    return '$_temp0';
  }

  @override
  String get workoutOptions => 'Workout options';

  @override
  String lastTimeOn(String machine, String date) {
    return 'Last time on $machine, $date';
  }

  @override
  String lastTimeDate(String date) {
    return 'Last time $date';
  }

  @override
  String get lastTimeNone => 'No history yet';

  @override
  String get noMachine => 'No machine';

  @override
  String get exerciseOptions => 'Exercise options';

  @override
  String get exerciseMenuChangeMachine => 'Change machine';

  @override
  String get exerciseMenuNewMachine => 'New machine';

  @override
  String get exerciseMenuCopyLast => 'Copy last time';

  @override
  String get exerciseMenuRest => 'Rest time';

  @override
  String get exerciseMenuNotes => 'Note for this exercise';

  @override
  String get exerciseMenuSuperset => 'Superset with next';

  @override
  String get exerciseMenuLeaveSuperset => 'Leave superset';

  @override
  String get exerciseMenuMoveUp => 'Move up';

  @override
  String get exerciseMenuMoveDown => 'Move down';

  @override
  String get exerciseMenuDetails => 'Exercise details';

  @override
  String get exerciseMenuRemove => 'Remove from workout';

  @override
  String exerciseRemoved(String name) {
    return '$name removed';
  }

  @override
  String get copiedLastTime => 'Copied last time\'s sets';

  @override
  String get supersetLabel => 'Superset';

  @override
  String get setRemoved => 'Set removed';

  @override
  String setMenuTitle(String badge) {
    return 'Set $badge';
  }

  @override
  String get setMenuType => 'Set type';

  @override
  String get setMenuRpe => 'RPE';

  @override
  String get setMenuRir => 'Reps in reserve';

  @override
  String get setMenuUnit => 'Unit';

  @override
  String get setMenuNote => 'Note';

  @override
  String get setMenuDuplicate => 'Duplicate set';

  @override
  String get setMenuDelete => 'Delete set';

  @override
  String get setMenuNone => 'None';

  @override
  String get timeLabel => 'Time';

  @override
  String timeSecondsTitle(String name) {
    return '$name, seconds';
  }

  @override
  String get distanceLabel => 'km';

  @override
  String get restLabel => 'Rest';

  @override
  String get restSkip => 'Skip';

  @override
  String get restLess => '15 seconds less';

  @override
  String get restMore => '15 seconds more';

  @override
  String get restOver => 'Rest over';

  @override
  String get restChannelRunning => 'Rest timer';

  @override
  String get restChannelDone => 'Rest finished';

  @override
  String get restRunningTitle => 'Resting';

  @override
  String get restDoneBody => 'Time for your next set.';

  @override
  String get restSecondsTitle => 'Rest, seconds';

  @override
  String restUseDefault(int seconds) {
    return 'Use default ($seconds s)';
  }

  @override
  String setSemantic(String badge, String last, String today, String state) {
    return 'Set $badge. Last time $last. Today $today. $state';
  }

  @override
  String get semanticsDone => 'Done';

  @override
  String get semanticsNotDone => 'Not done';

  @override
  String get semanticsNone => 'none';

  @override
  String get historyTrash => 'Trash';

  @override
  String get historyToday => 'Today';

  @override
  String get historyYesterday => 'Yesterday';

  @override
  String historyMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String volumeKg(String value) {
    return '$value kg';
  }

  @override
  String get sessionEditTimes => 'Times';

  @override
  String get sessionStarted => 'Started';

  @override
  String get sessionEnded => 'Ended';

  @override
  String get sessionDelete => 'Delete workout';

  @override
  String get sessionDeleted => 'Workout moved to trash';

  @override
  String get sessionNotFound => 'This workout no longer exists.';

  @override
  String get sessionNotes => 'Notes';

  @override
  String get trashTitle => 'Trash';

  @override
  String get trashEmptyTitle => 'Trash is empty';

  @override
  String get trashEmptyMessage =>
      'Deleted workouts stay here for 30 days, then they\'re removed for good.';

  @override
  String get trashRestore => 'Restore';

  @override
  String get trashDeleteForever => 'Delete for good';

  @override
  String get trashDeleteForeverTitle => 'Delete for good?';

  @override
  String get trashDeleteForeverMessage =>
      'This workout can\'t be restored afterwards.';

  @override
  String trashDaysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days left',
      one: '1 day left',
      zero: 'Removed today',
    );
    return '$_temp0';
  }

  @override
  String get trashRestored => 'Workout restored';

  @override
  String get trainPinned => 'Pinned';

  @override
  String get trainRecent => 'Recent workouts';

  @override
  String get trainSeeAll => 'See all';

  @override
  String get unitKg => 'kg';

  @override
  String get unitLb => 'lb';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsUnitsSection => 'Units';

  @override
  String get settingsDefaultUnit => 'Weight unit';

  @override
  String get settingsDefaultUnitHelp =>
      'Used for new sets, unless a machine has its own unit.';

  @override
  String get settingsIncrementKg => 'Step in kg';

  @override
  String get settingsIncrementLb => 'Step in lb';

  @override
  String get settingsIncrementHelp =>
      'How much + and − change a weight, unless a machine sets its own step.';

  @override
  String settingsIncrementPadTitle(String unit) {
    return 'Step, $unit';
  }

  @override
  String get settingsIncrementInvalid => 'The step has to be more than zero.';

  @override
  String get settingsRestSection => 'Rest timer';

  @override
  String get settingsRestDefault => 'Default rest';

  @override
  String get settingsRestDefaultHelp => 'Exercises can set their own.';

  @override
  String get settingsRestPadTitle => 'Default rest, seconds';

  @override
  String settingsRestRange(int min, int max) {
    return 'Rest has to be between $min seconds and $max minutes.';
  }

  @override
  String get settingsRestAutoStart => 'Start after each set';

  @override
  String get settingsRestAutoStartHelp =>
      'The timer starts when you tick a set.';

  @override
  String get settingsRestNotify => 'Notify when rest is over';

  @override
  String get settingsRestNotifyHelp =>
      'Shows a notification while Setwise is in the background.';

  @override
  String get settingsRestNotifyDenied =>
      'Notifications are off for Setwise. Allow them in Android settings to use this.';

  @override
  String get settingsWorkoutSection => 'Workout';

  @override
  String get settingsKeepScreenOn => 'Keep the screen on';

  @override
  String get settingsKeepScreenOnHelp => 'Only while a workout is open.';

  @override
  String get settingsAppearanceSection => 'Appearance';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsDataSection => 'Your data';

  @override
  String get settingsTrash => 'Deleted workouts';

  @override
  String get settingsTrashHelp => 'Kept for 30 days, then removed for good.';

  @override
  String get settingsCredits => 'Credits and licences';

  @override
  String get backupExport => 'Back up now';

  @override
  String get backupExportHelp =>
      'Saves everything to one file you can keep anywhere.';

  @override
  String get backupRestore => 'Restore from a backup';

  @override
  String get backupRestoreHelp =>
      'Replaces everything on this phone with the backup.';

  @override
  String get backupConfirmTitle => 'Restore this backup?';

  @override
  String backupConfirmMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count workouts',
      one: '1 workout',
      zero: 'no workouts',
    );
    return 'It holds $_temp0. Replace everything on this phone with this backup? Your current data is saved as a safety copy first.';
  }

  @override
  String get backupConfirmAction => 'Restore';

  @override
  String get backupRestored => 'Backup restored.';

  @override
  String get backupExportFailed =>
      'Couldn\'t create the backup. Nothing was changed.';

  @override
  String get backupRestoreFailed =>
      'Couldn\'t restore the backup. Your data is unchanged.';

  @override
  String get backupProblemUnreadable =>
      'That file isn\'t a zip Setwise can read.';

  @override
  String get backupProblemMissingData => 'That zip isn\'t a Setwise backup.';

  @override
  String get backupProblemMalformed => 'The backup file is damaged.';

  @override
  String get backupProblemNotSetwise => 'That file comes from another app.';

  @override
  String get backupProblemNewer =>
      'This backup comes from a newer version of Setwise. Update the app, then restore it.';

  @override
  String get backupProblemUnknown =>
      'This backup holds data this version of Setwise doesn\'t know.';

  @override
  String get backupProblemIntegrity =>
      'The backup\'s records don\'t fit together, so nothing was restored.';

  @override
  String get creditsTitle => 'Credits';

  @override
  String get creditsDatasetSection => 'Exercise library';

  @override
  String get creditsDatasetPerEntry =>
      'Each exercise keeps its own licence and author, shown on its page in the library.';

  @override
  String creditsSource(String url) {
    return 'Source: $url';
  }

  @override
  String get creditsDatasetMissing =>
      'The exercise library hasn\'t been loaded yet.';

  @override
  String get creditsFontSection => 'Typeface';

  @override
  String get creditsFontBody =>
      'Archivo by Omnibus-Type, used under the SIL Open Font License 1.1.';

  @override
  String get creditsPackages => 'Open-source licences';

  @override
  String get creditsPackagesHelp => 'The packages Setwise is built with';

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
