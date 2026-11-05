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
  String get exercisePinned => 'Pinned';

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
      'Exercises you\'ve logged can\'t be deleted, so your history stays complete. Archive it to hide it from the library and the picker.';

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
  String get equipmentNotes => 'Notes';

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
}
