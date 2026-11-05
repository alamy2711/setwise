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
  String backupConfirmMessage(int photos, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count workouts',
      one: '1 workout',
      zero: 'no workouts',
    );
    String _temp1 = intl.Intl.pluralLogic(
      photos,
      locale: localeName,
      other: '$photos photos',
      one: '1 photo',
      zero: 'no photos',
    );
    return 'It holds $_temp0 and $_temp1. Replace everything on this phone with this backup? Your current data is saved as a safety copy first.';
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

  @override
  String get libraryExercises => 'Exercises';

  @override
  String get libraryEquipment => 'Equipment';

  @override
  String get libraryNewExercise => 'New exercise';

  @override
  String get libraryNewEquipment => 'New equipment';

  @override
  String get libraryFilters => 'Filters';

  @override
  String libraryFiltersActive(int count) {
    return 'Filters, $count on';
  }

  @override
  String get libraryFilterMuscles => 'Muscles';

  @override
  String get libraryFilterEquipment => 'Equipment type';

  @override
  String get libraryShowArchived => 'Show archived';

  @override
  String libraryResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count exercises',
      one: '1 exercise',
    );
    return '$_temp0';
  }

  @override
  String get libraryNoMatchesTitle => 'No matching exercises';

  @override
  String get libraryNoMatchesMessage =>
      'Try another name, or clear the filters. You can also create the exercise yourself.';

  @override
  String get libraryEquipmentEmptyTitle => 'No equipment yet';

  @override
  String get libraryEquipmentEmptyMessage =>
      'Add the machines you train on. Each keeps its own settings, history and records.';

  @override
  String get libraryClearValue => 'Clear';

  @override
  String get libraryNotSet => 'Not set';

  @override
  String get exerciseFavorite => 'Favourite';

  @override
  String get exercisePinned => 'Pin';

  @override
  String get exerciseMusclesPrimary => 'Main muscles';

  @override
  String get exerciseMusclesSecondary => 'Also works';

  @override
  String get exerciseMusclesNone => 'No muscles listed';

  @override
  String get exerciseMachines => 'Machines';

  @override
  String get exerciseMachinesEmpty =>
      'Link the machines you use for this exercise. Each keeps its own history and setup note.';

  @override
  String get exerciseLinkMachine => 'Link a machine';

  @override
  String get exerciseNewMachine => 'New machine';

  @override
  String get exerciseLinkPickerEmpty =>
      'No other machines yet. Create one for this exercise.';

  @override
  String get exerciseSetupNote => 'Setup note';

  @override
  String get exerciseSetupNoteHint => 'Seat 4, back pad 2';

  @override
  String get exerciseSetupNoteHelper =>
      'Shown while you log this exercise on this machine.';

  @override
  String get exerciseOpenMachine => 'Open machine';

  @override
  String get exerciseUnlink => 'Unlink';

  @override
  String get exerciseUnlinked => 'Machine unlinked';

  @override
  String get exerciseVariationOf => 'Variation of';

  @override
  String get exerciseVariations => 'Variations';

  @override
  String get exerciseAliases => 'Also called';

  @override
  String get exerciseInstructions => 'How to do it';

  @override
  String get exerciseRest => 'Rest between sets';

  @override
  String exerciseRestValue(int seconds) {
    return '$seconds s';
  }

  @override
  String get exerciseRestDefault => 'Uses the default from settings';

  @override
  String exerciseAttribution(String license) {
    return 'Exercise data: wger.de · $license';
  }

  @override
  String exerciseAttributionAuthor(String license, String author) {
    return 'Exercise data: wger.de · $license · $author';
  }

  @override
  String get exerciseArchivedNote =>
      'Archived. It\'s hidden from the library and the exercise picker, and its history is kept.';

  @override
  String get exerciseArchivedToast => 'Exercise archived';

  @override
  String get exerciseUnarchivedToast => 'Exercise is back in the library';

  @override
  String get exerciseDeleteTitle => 'Delete this exercise?';

  @override
  String get exerciseDeleteMessage =>
      'It is removed from your library. This can\'t be undone.';

  @override
  String get exerciseDeletedToast => 'Exercise deleted';

  @override
  String get exerciseDeleteBlockedTitle => 'This exercise has workout history';

  @override
  String get exerciseDeleteBlockedMessage =>
      'Exercises you\'ve logged or put in a template can\'t be deleted, so your history and plans stay complete. Archive it to hide it from the library and the picker.';

  @override
  String get exerciseNotFound => 'This exercise no longer exists.';

  @override
  String get exerciseFormNewTitle => 'New exercise';

  @override
  String get exerciseFormEditTitle => 'Edit exercise';

  @override
  String get exerciseFormName => 'Name';

  @override
  String get exerciseFormNameRequired => 'Give the exercise a name.';

  @override
  String get exerciseFormCategory => 'Category';

  @override
  String get exerciseFormCategoryRequired => 'Choose a category.';

  @override
  String get exerciseFormEquipment => 'Equipment type';

  @override
  String get exerciseFormEquipmentHelper => 'Optional. Tap again to clear.';

  @override
  String get exerciseFormTracking => 'What you log';

  @override
  String get exerciseFormAliases => 'Other names';

  @override
  String get exerciseFormAliasesHelper =>
      'Separate with commas. Search finds these too.';

  @override
  String exerciseFormDatasetAliases(String aliases) {
    return 'From the library: $aliases';
  }

  @override
  String get exerciseFormVariationNone => 'Not a variation';

  @override
  String get exerciseFormBundledNote =>
      'This exercise comes with Setwise. You can rename it, add names and set its rest. Everything else stays as shipped.';

  @override
  String get exerciseFormRestPad => 'Rest between sets, seconds';

  @override
  String get equipmentNewTitle => 'New equipment';

  @override
  String get equipmentEditTitle => 'Equipment';

  @override
  String get equipmentName => 'Name';

  @override
  String get equipmentNameHint => 'Chest press, machine A';

  @override
  String get equipmentNameRequired => 'Give it a name.';

  @override
  String get equipmentKind => 'Type';

  @override
  String get equipmentKindRequired => 'Choose a type.';

  @override
  String get equipmentGym => 'Gym';

  @override
  String get equipmentGymNone => 'Any gym';

  @override
  String get equipmentUnit => 'Load unit';

  @override
  String get equipmentUnitHelper =>
      'Pin position is for stacks numbered by plate instead of weight. It never mixes with kg totals.';

  @override
  String get equipmentBaseLoad => 'Starting weight';

  @override
  String get equipmentBaseLoadHelper =>
      'The bar, sled or carriage weight, if it counts.';

  @override
  String get equipmentIncrement => 'Step';

  @override
  String get equipmentIncrementHelper =>
      'How much + and − change the load. Empty uses the default from settings.';

  @override
  String get equipmentIncrementInvalid => 'The step must be more than zero.';

  @override
  String get equipmentBrand => 'Brand';

  @override
  String get equipmentModel => 'Model';

  @override
  String get equipmentNotes => 'Description';

  @override
  String equipmentSetupNoteFor(String exercise) {
    return 'Setup note for $exercise';
  }

  @override
  String get equipmentLinkedExercises => 'Exercises on this machine';

  @override
  String get equipmentLinkedEmpty =>
      'Not linked to an exercise yet. Link it from an exercise\'s page.';

  @override
  String get equipmentArchivedNote =>
      'Archived. It\'s hidden from lists, and its history is kept.';

  @override
  String get equipmentArchivedToast => 'Equipment archived';

  @override
  String get equipmentUnarchivedToast => 'Equipment is back in your list';

  @override
  String get equipmentSavedToast => 'Saved';

  @override
  String get equipmentNotFound => 'This equipment no longer exists.';

  @override
  String get gymNew => 'New gym';

  @override
  String get gymName => 'Gym name';

  @override
  String get gymNameHint => 'Home, City gym';

  @override
  String get progressOverview => 'Overview';

  @override
  String get progressExercises => 'Exercises';

  @override
  String get periodToday => 'Today';

  @override
  String get periodThisWeek => 'This week';

  @override
  String get periodAllTime => 'All time';

  @override
  String get periodPickTitle => 'Show';

  @override
  String get periodWeek => 'Week';

  @override
  String get periodMonth => 'Month';

  @override
  String get periodYear => 'Year';

  @override
  String get periodPickDay => 'A day…';

  @override
  String get periodCustom => 'A date range…';

  @override
  String get periodPrevious => 'Previous period';

  @override
  String get periodNext => 'Next period';

  @override
  String periodChange(String current) {
    return 'Change period, $current';
  }

  @override
  String periodComparedWith(String period) {
    return 'Changes compared with $period.';
  }

  @override
  String get statWorkouts => 'Workouts';

  @override
  String get statVolume => 'Volume';

  @override
  String get statSets => 'Sets';

  @override
  String get statReps => 'Reps';

  @override
  String get statAverageTime => 'Average time';

  @override
  String get statPerWeek => 'Per week';

  @override
  String get statFootnote =>
      'Warm-up sets aren\'t counted. Volume is weight × reps on weighted exercises.';

  @override
  String statChangeSemantic(String label, String value, String change) {
    return '$label: $value, $change from the previous period.';
  }

  @override
  String get chartVolume => 'Volume';

  @override
  String get chartSets => 'Sets';

  @override
  String get chartWorkouts => 'Workouts';

  @override
  String get progressNoWorkoutsInPeriod => 'No workouts in this period.';

  @override
  String get progressNoWorkoutsInPeriodHelp =>
      'Pick another period, or log a workout from Train.';

  @override
  String get consistencyTitle => 'Consistency';

  @override
  String consistencyWeeks(int trained, int total) {
    return '$trained of $total weeks';
  }

  @override
  String consistencyStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count-week streak',
      one: '1-week streak',
      zero: 'No streak right now',
    );
    return '$_temp0';
  }

  @override
  String get consistencyHelp =>
      'Weeks with at least one workout, over the 12 weeks up to the end of this period.';

  @override
  String get musclesTitle => 'Muscles';

  @override
  String get musclesHelp =>
      'Sets per muscle. A set counts fully for the muscles an exercise mainly works and half for the ones that assist.';

  @override
  String get regionUpper => 'Upper body';

  @override
  String get regionLower => 'Lower body';

  @override
  String get regionCore => 'Core';

  @override
  String musclesSets(String value) {
    return '$value sets';
  }

  @override
  String musclesShare(String share) {
    return '$share of sets';
  }

  @override
  String get showAll => 'Show all';

  @override
  String get showLess => 'Show less';

  @override
  String get mostTrainedTitle => 'Most trained';

  @override
  String progressWorkoutsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count workouts',
      one: '1 workout',
    );
    return '$_temp0';
  }

  @override
  String get mostImprovedTitle => 'Most improved';

  @override
  String get mostImprovedHelp =>
      'Change in best e1RM from the first to the last workout of this period, on the same machine.';

  @override
  String get mostImprovedNone =>
      'Needs at least two workouts of the same exercise on the same machine in this period.';

  @override
  String mostImprovedChange(String from, String to) {
    return '$from → $to';
  }

  @override
  String get recordsTitle => 'Records';

  @override
  String get recordsRecentTitle => 'Records, last 90 days';

  @override
  String get recordsEmpty => 'No records in this period.';

  @override
  String get recordsEmptyHelp =>
      'A record is a set or workout that beats everything before it on the same exercise and machine.';

  @override
  String get recordHeaviest => 'Heaviest';

  @override
  String get recordE1rm => 'Best e1RM';

  @override
  String get recordRepsAtLoad => 'Most reps at this weight';

  @override
  String get recordMostReps => 'Most reps';

  @override
  String get recordSessionVolume => 'Best workout volume';

  @override
  String get recordLongestDuration => 'Longest';

  @override
  String get recordLongestDistance => 'Farthest';

  @override
  String get recordBadge => 'PR';

  @override
  String recordSemantic(String kinds) {
    return 'Personal record: $kinds.';
  }

  @override
  String sessionRecords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records',
      one: '1 record',
    );
    return '$_temp0';
  }

  @override
  String get progressSearchHint => 'Search your exercises';

  @override
  String progressLastTrained(String date) {
    return 'Last $date';
  }

  @override
  String get progressExercisesEmpty =>
      'Exercises appear here once a workout with them is finished.';

  @override
  String progressExercisesNoMatch(String query) {
    return 'No logged exercise matches “$query”.';
  }

  @override
  String get exerciseProgressTitle => 'Progress';

  @override
  String get progressAllMachines => 'All machines';

  @override
  String get metricE1rm => 'e1RM';

  @override
  String get metricWeight => 'Weight';

  @override
  String get metricReps => 'Reps';

  @override
  String get metricVolume => 'Volume';

  @override
  String get metricDuration => 'Longest';

  @override
  String get metricDistance => 'Distance';

  @override
  String get range3m => '3M';

  @override
  String get range6m => '6M';

  @override
  String get range1y => '1Y';

  @override
  String get rangeAll => 'All';

  @override
  String get range3mLong => 'Last 3 months';

  @override
  String get range6mLong => 'Last 6 months';

  @override
  String get range1yLong => 'Last 12 months';

  @override
  String get rangeAllLong => 'All time';

  @override
  String progressLatest(String date) {
    return 'Latest, $date';
  }

  @override
  String progressBestOn(String value, String date) {
    return 'Best $value, $date';
  }

  @override
  String get formulaEpley =>
      'e1RM by Epley: weight × (1 + reps ÷ 30), from sets of 12 reps or fewer.';

  @override
  String get formulaBrzycki =>
      'e1RM by Brzycki: weight × 36 ÷ (37 − reps), from sets of 12 reps or fewer.';

  @override
  String get formulaChange => 'Change formula';

  @override
  String get progressLevelExcluded =>
      'Machines loaded by pin position aren\'t shown with weights in kg or lb.';

  @override
  String get progressPickMachineForRecords =>
      'Records are kept per machine. Pick one above to see its records.';

  @override
  String get progressMachineLevelNote =>
      'This machine is loaded by pin position, so weights show as levels.';

  @override
  String get bestSetsTitle => 'Best by reps';

  @override
  String get bestSetsHelp =>
      'The heaviest weight you\'ve lifted for each number of reps.';

  @override
  String bestSetsReps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reps',
      one: '1 rep',
    );
    return '$_temp0';
  }

  @override
  String get progressSessionsTitle => 'Workouts';

  @override
  String progressShowAllCount(int count) {
    return 'Show all $count';
  }

  @override
  String progressChartSemantics(
    String metric,
    int count,
    String first,
    String last,
    String latest,
    String best,
  ) {
    return '$metric over time: $count workouts from $first to $last. Latest $latest, best $best.';
  }

  @override
  String progressBarSemantics(String metric, int count, String total) {
    return '$metric per period: $count bars, total $total.';
  }

  @override
  String progressRingSemantics(String summary) {
    return 'Sets by body region: $summary.';
  }

  @override
  String progressConsistencySemantics(int count) {
    return 'Workouts per week for the last $count weeks.';
  }

  @override
  String get progressOnePoint =>
      'One workout so far. Log another to see a trend.';

  @override
  String get progressNoDataForMetric =>
      'No sets with this measure in the selected range.';

  @override
  String get exerciseProgressNone =>
      'No finished workouts with this exercise yet.';

  @override
  String get exerciseProgressOpen => 'Progress';

  @override
  String exerciseProgressSummary(String workouts, String date) {
    return '$workouts · last $date';
  }

  @override
  String get settingsProgressSection => 'Progress';

  @override
  String get settingsE1rmFormula => 'e1RM formula';

  @override
  String get settingsE1rmHelp =>
      'How estimated one-rep maxes are worked out, for every chart and record.';

  @override
  String get e1rmEpley => 'Epley';

  @override
  String get e1rmBrzycki => 'Brzycki';

  @override
  String get devSampleHistory => 'Fill with 5 years of sample workouts';

  @override
  String get devSampleHistorySubtitle =>
      'Debug builds only, and only while no workouts exist';

  @override
  String devSampleHistoryDone(String summary) {
    return 'Added $summary';
  }

  @override
  String get devSampleHistoryRefused =>
      'There are workouts already. Sample data is only added to an empty log.';

  @override
  String get templatesTitle => 'Templates';

  @override
  String get templateNew => 'New template';

  @override
  String get templateNewFolder => 'New folder';

  @override
  String get templateNameLabel => 'Name';

  @override
  String get templateDefaultName => 'New template';

  @override
  String get templateFolderNameLabel => 'Folder name';

  @override
  String get templateNoFolder => 'No folder';

  @override
  String get templateFolder => 'Folder';

  @override
  String templateFolderOptions(String name) {
    return 'Options for folder $name';
  }

  @override
  String templateOptionsFor(String name) {
    return 'Options for $name';
  }

  @override
  String get templateFolderRename => 'Rename folder';

  @override
  String get templateFolderDelete => 'Delete folder';

  @override
  String templateFolderDeleteTitle(String name) {
    return 'Delete the folder $name?';
  }

  @override
  String get templateFolderDeleteMessage =>
      'Its templates are kept. They move out of the folder.';

  @override
  String get templateFolderEmpty => 'No templates in this folder yet.';

  @override
  String get templateMoveToFolder => 'Move to folder';

  @override
  String get templateEmptyTitle => 'No templates yet';

  @override
  String get templateEmptyMessage =>
      'Build one here, or save a workout as a template from its menu.';

  @override
  String templateExerciseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count exercises',
      one: '1 exercise',
      zero: 'No exercises',
    );
    return '$_temp0';
  }

  @override
  String templateSetCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sets',
      one: '1 set',
      zero: 'no sets',
    );
    return '$_temp0';
  }

  @override
  String templateLastDone(String date) {
    return 'Last done $date';
  }

  @override
  String get templateTrainEmpty => 'Save a workout as a template, or build one';

  @override
  String get templateTrainAll => 'All';

  @override
  String templateStartNamed(String name) {
    return 'Start $name';
  }

  @override
  String get templateActiveTitle => 'A workout is in progress';

  @override
  String templateActiveMessage(String name) {
    return 'Only one workout runs at a time. Resume the one in progress and finish it first, then start $name. Nothing is discarded.';
  }

  @override
  String get templateOptions => 'Template options';

  @override
  String get templateRename => 'Rename template';

  @override
  String get templateNotes => 'Notes';

  @override
  String get templateNotesTitle => 'Template notes';

  @override
  String get templateNotesEmpty => 'Add notes';

  @override
  String get templateDuplicate => 'Duplicate';

  @override
  String templateCopyName(String name) {
    return '$name copy';
  }

  @override
  String get templateDuplicated => 'Template duplicated';

  @override
  String get templateArchivedToast => 'Template archived';

  @override
  String get templateUnarchivedToast => 'Template restored';

  @override
  String get templateDelete => 'Delete template';

  @override
  String templateDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get templateDeleteMessage =>
      'Workouts you logged from it are kept as they are.';

  @override
  String get templateDeleted => 'Template deleted';

  @override
  String get templateNotFound => 'This template no longer exists.';

  @override
  String get templateNoExercisesTitle => 'Add the first exercise';

  @override
  String get templateNoExercisesMessage =>
      'Each one starts with three sets. Targets are optional: empty ones fill from last time.';

  @override
  String get templateRestDefault => 'default';

  @override
  String templateRestLine(String time) {
    return 'Rest $time';
  }

  @override
  String get templateRemoveExercise => 'Remove from template';

  @override
  String templateRemoveExerciseTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get templateRemoveExerciseMessage =>
      'Its sets and targets in this template go too. Logged workouts are not changed.';

  @override
  String get templateRemoveSet => 'Remove set';

  @override
  String get templateClearTargets => 'Clear targets';

  @override
  String templateSetButton(String badge, String type) {
    return 'Set $badge, $type. Change type';
  }

  @override
  String templateTargetSemantic(String badge, String field, String value) {
    return 'Set $badge, $field target: $value';
  }

  @override
  String get templateSaveAs => 'Save as template';

  @override
  String get templateIncludeValues =>
      'Use today\'s weights and reps as targets';

  @override
  String get templateIncludeValuesHelp =>
      'Otherwise the sets start empty and fill from last time.';

  @override
  String get templateSaved => 'Saved as template';

  @override
  String get templateOpen => 'Open';

  @override
  String get templateMachine => 'Machine';

  @override
  String get collectionsTitle => 'Collections';

  @override
  String get collectionNew => 'New collection';

  @override
  String get collectionName => 'Name';

  @override
  String get collectionNameHint => 'Machines I usually use';

  @override
  String collectionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count exercises',
      one: '1 exercise',
      zero: 'No exercises',
    );
    return '$_temp0';
  }

  @override
  String get collectionsEmptyTitle => 'No collections yet';

  @override
  String get collectionsEmptyMessage =>
      'Keep exercises you use together in one list, like the machines at your gym.';

  @override
  String get collectionEmptyTitle => 'Nothing in this collection yet';

  @override
  String get collectionEmptyMessage =>
      'Add the exercises you want to keep together.';

  @override
  String get collectionAddExercise => 'Add exercise';

  @override
  String get collectionRename => 'Rename collection';

  @override
  String get collectionDelete => 'Delete collection';

  @override
  String get collectionDeleteTitle => 'Delete this collection?';

  @override
  String get collectionDeleteMessage =>
      'Only the list goes. The exercises stay in your library.';

  @override
  String get collectionDeletedToast => 'Collection deleted';

  @override
  String get collectionRemovedToast => 'Removed from the collection';

  @override
  String get collectionMoveUp => 'Move up';

  @override
  String get collectionMoveDown => 'Move down';

  @override
  String get collectionRemove => 'Remove from collection';

  @override
  String collectionRowOptions(String name) {
    return 'Options for $name';
  }

  @override
  String get collectionNotFound => 'This collection no longer exists.';

  @override
  String get collectionAddTo => 'Add to collection';

  @override
  String get collectionNoneForExercise => 'Not in any collection yet.';

  @override
  String get collectionPickerEmpty =>
      'No collections yet. Make the first one here.';

  @override
  String get tagsTitle => 'Tags';

  @override
  String get tagAdd => 'Add tag';

  @override
  String get tagNew => 'New tag';

  @override
  String get tagNewHint => 'Home gym, rehab, warm-up';

  @override
  String get tagCreate => 'Add';

  @override
  String get tagManage => 'Manage tags';

  @override
  String get tagName => 'Name';

  @override
  String tagCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count exercises',
      one: '1 exercise',
      zero: 'No exercises',
    );
    return '$_temp0';
  }

  @override
  String get tagsEmptyTitle => 'No tags yet';

  @override
  String get tagsEmptyMessage =>
      'Tag exercises from their page, then filter the library by tag.';

  @override
  String get tagSheetEmpty => 'No tags yet. Type the first one below.';

  @override
  String get tagRename => 'Rename tag';

  @override
  String get tagDelete => 'Delete tag';

  @override
  String tagDeleteTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get tagDeleteMessage =>
      'It comes off every exercise. The exercises stay.';

  @override
  String get tagDeletedToast => 'Tag deleted';

  @override
  String get tagDuplicate => 'Another tag already has this name.';

  @override
  String get librarySortLabel => 'Sort';

  @override
  String get librarySortTitle => 'Sort exercises';

  @override
  String get librarySortName => 'Name';

  @override
  String get librarySortRecent => 'Recently used';

  @override
  String get librarySortFrequent => 'Most used';

  @override
  String get librarySortShortRecent => 'Recent';

  @override
  String get librarySortSearchHelper =>
      'While you search, the best matches come first.';

  @override
  String get noteNotebook => 'Notebook';

  @override
  String get noteFilterAll => 'All';

  @override
  String get noteFilterGeneral => 'General';

  @override
  String get noteFilterExercises => 'Exercises';

  @override
  String get noteFilterMachines => 'Machines';

  @override
  String get noteFilterWorkouts => 'Workouts';

  @override
  String get noteNew => 'New note';

  @override
  String get noteAdd => 'Add note';

  @override
  String get noteEditTitle => 'Note';

  @override
  String get noteBody => 'Note';

  @override
  String get noteBodyHint => 'Seat on 4, grip just outside the rings';

  @override
  String get notePin => 'Pin';

  @override
  String get notePinHelpLogging => 'Pinned notes show while you log it.';

  @override
  String get notePinHelpGeneral => 'Pinned notes stay at the top.';

  @override
  String get notePinned => 'Pinned';

  @override
  String get noteDelete => 'Delete note';

  @override
  String get noteDeletedToast => 'Note deleted';

  @override
  String get noteSectionTitle => 'Notes';

  @override
  String get noteEmptyTitle => 'No notes yet';

  @override
  String get noteEmptyMessage =>
      'Write down settings, cues and anything else you want to remember.';

  @override
  String get noteExercisesEmpty => 'Add notes to an exercise from its page.';

  @override
  String get noteMachinesEmpty =>
      'Add notes to a machine from its page in the library.';

  @override
  String get noteOpenLibrary => 'Open the library';

  @override
  String get noteOpenHistory => 'Open history';

  @override
  String get noteWorkoutsEmpty =>
      'Notes you write on a finished workout show here.';

  @override
  String get noteExerciseEmpty =>
      'Pinned notes show while you log this exercise.';

  @override
  String get noteMachineEmpty =>
      'Pinned notes show while you log on this machine.';
}
