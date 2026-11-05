import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Setwise'**
  String get appName;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Every set, remembered.'**
  String get tagline;

  /// No description provided for @navTrain.
  ///
  /// In en, this message translates to:
  /// **'Train'**
  String get navTrain;

  /// No description provided for @navHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get navHistory;

  /// No description provided for @navProgress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get navProgress;

  /// No description provided for @navLibrary.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get navLibrary;

  /// No description provided for @trainTitle.
  ///
  /// In en, this message translates to:
  /// **'Train'**
  String get trainTitle;

  /// No description provided for @trainEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing logged yet'**
  String get trainEmptyTitle;

  /// No description provided for @trainEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Start a workout whenever you like. Every set you log is remembered for next time.'**
  String get trainEmptyMessage;

  /// No description provided for @startWorkout.
  ///
  /// In en, this message translates to:
  /// **'Start workout'**
  String get startWorkout;

  /// No description provided for @notBuiltYet.
  ///
  /// In en, this message translates to:
  /// **'Workout logging arrives in the next build.'**
  String get notBuiltYet;

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyTitle;

  /// No description provided for @historyEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No workouts yet'**
  String get historyEmptyTitle;

  /// No description provided for @historyEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Finished workouts appear here, newest first. Two in one day is fine.'**
  String get historyEmptyMessage;

  /// No description provided for @progressTitle.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progressTitle;

  /// No description provided for @progressEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Progress starts with your first workout'**
  String get progressEmptyTitle;

  /// No description provided for @progressEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Charts and records are calculated from the sets you log, per exercise and per machine.'**
  String get progressEmptyMessage;

  /// No description provided for @libraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get libraryTitle;

  /// No description provided for @libraryEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Exercises, machines and routines'**
  String get libraryEmptyTitle;

  /// No description provided for @libraryEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Your exercise library, gym machines and saved routines will live here.'**
  String get libraryEmptyMessage;

  /// No description provided for @designSystem.
  ///
  /// In en, this message translates to:
  /// **'Design system'**
  String get designSystem;

  /// No description provided for @designSystemSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Components and screen previews (debug builds only)'**
  String get designSystemSubtitle;

  /// No description provided for @actionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// No description provided for @actionDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get actionDone;

  /// No description provided for @actionUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get actionUndo;

  /// No description provided for @actionRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get actionRetry;

  /// No description provided for @actionClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get actionClear;

  /// No description provided for @actionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get actionDelete;

  /// No description provided for @actionBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get actionBack;

  /// No description provided for @actionIncrease.
  ///
  /// In en, this message translates to:
  /// **'Increase'**
  String get actionIncrease;

  /// No description provided for @actionDecrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease'**
  String get actionDecrease;

  /// No description provided for @actionBackspace.
  ///
  /// In en, this message translates to:
  /// **'Delete digit'**
  String get actionBackspace;

  /// No description provided for @setLabel.
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get setLabel;

  /// No description provided for @lastTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Last time'**
  String get lastTimeLabel;

  /// No description provided for @repsLabel.
  ///
  /// In en, this message translates to:
  /// **'Reps'**
  String get repsLabel;

  /// No description provided for @completeSet.
  ///
  /// In en, this message translates to:
  /// **'Complete set'**
  String get completeSet;

  /// No description provided for @setCompleted.
  ///
  /// In en, this message translates to:
  /// **'Set {number} done'**
  String setCompleted(String number);

  /// No description provided for @unitKg.
  ///
  /// In en, this message translates to:
  /// **'kg'**
  String get unitKg;

  /// No description provided for @unitLb.
  ///
  /// In en, this message translates to:
  /// **'lb'**
  String get unitLb;

  /// No description provided for @actionSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get actionSave;

  /// No description provided for @actionEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get actionEdit;

  /// No description provided for @actionAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get actionAdd;

  /// No description provided for @actionRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get actionRemove;

  /// No description provided for @actionRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get actionRestore;

  /// No description provided for @actionArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get actionArchive;

  /// No description provided for @actionUnarchive.
  ///
  /// In en, this message translates to:
  /// **'Unarchive'**
  String get actionUnarchive;

  /// No description provided for @actionMore.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get actionMore;

  /// No description provided for @actionClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get actionClose;

  /// No description provided for @actionCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get actionCreate;

  /// No description provided for @actionSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get actionSettings;

  /// No description provided for @actionFilter.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get actionFilter;

  /// No description provided for @actionClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get actionClearFilters;

  /// No description provided for @searchExercisesHint.
  ///
  /// In en, this message translates to:
  /// **'Search exercises'**
  String get searchExercisesHint;

  /// No description provided for @trackingWeightReps.
  ///
  /// In en, this message translates to:
  /// **'Weight and reps'**
  String get trackingWeightReps;

  /// No description provided for @trackingBodyweightReps.
  ///
  /// In en, this message translates to:
  /// **'Bodyweight reps'**
  String get trackingBodyweightReps;

  /// No description provided for @trackingWeightedBodyweight.
  ///
  /// In en, this message translates to:
  /// **'Bodyweight plus weight'**
  String get trackingWeightedBodyweight;

  /// No description provided for @trackingAssistedBodyweight.
  ///
  /// In en, this message translates to:
  /// **'Assisted bodyweight'**
  String get trackingAssistedBodyweight;

  /// No description provided for @trackingRepsOnly.
  ///
  /// In en, this message translates to:
  /// **'Reps only'**
  String get trackingRepsOnly;

  /// No description provided for @trackingDuration.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get trackingDuration;

  /// No description provided for @trackingWeightDuration.
  ///
  /// In en, this message translates to:
  /// **'Weight and time'**
  String get trackingWeightDuration;

  /// No description provided for @trackingDistanceDuration.
  ///
  /// In en, this message translates to:
  /// **'Distance and time'**
  String get trackingDistanceDuration;

  /// No description provided for @setTypeWarmup.
  ///
  /// In en, this message translates to:
  /// **'Warm-up'**
  String get setTypeWarmup;

  /// No description provided for @setTypeWorking.
  ///
  /// In en, this message translates to:
  /// **'Working'**
  String get setTypeWorking;

  /// No description provided for @setTypeDrop.
  ///
  /// In en, this message translates to:
  /// **'Drop set'**
  String get setTypeDrop;

  /// No description provided for @setTypeFailure.
  ///
  /// In en, this message translates to:
  /// **'To failure'**
  String get setTypeFailure;

  /// No description provided for @setTypeBackoff.
  ///
  /// In en, this message translates to:
  /// **'Back-off'**
  String get setTypeBackoff;

  /// No description provided for @setBadgeWarmup.
  ///
  /// In en, this message translates to:
  /// **'W'**
  String get setBadgeWarmup;

  /// No description provided for @setBadgeDrop.
  ///
  /// In en, this message translates to:
  /// **'D'**
  String get setBadgeDrop;

  /// No description provided for @setBadgeFailure.
  ///
  /// In en, this message translates to:
  /// **'F'**
  String get setBadgeFailure;

  /// No description provided for @setBadgeBackoff.
  ///
  /// In en, this message translates to:
  /// **'B'**
  String get setBadgeBackoff;

  /// No description provided for @unitLevel.
  ///
  /// In en, this message translates to:
  /// **'level'**
  String get unitLevel;

  /// No description provided for @unitLevelLong.
  ///
  /// In en, this message translates to:
  /// **'Pin position'**
  String get unitLevelLong;

  /// No description provided for @unitDefault.
  ///
  /// In en, this message translates to:
  /// **'Default unit'**
  String get unitDefault;

  /// No description provided for @unitSeconds.
  ///
  /// In en, this message translates to:
  /// **'s'**
  String get unitSeconds;

  /// No description provided for @unitMeters.
  ///
  /// In en, this message translates to:
  /// **'m'**
  String get unitMeters;

  /// No description provided for @unitKm.
  ///
  /// In en, this message translates to:
  /// **'km'**
  String get unitKm;

  /// No description provided for @pickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Add exercise'**
  String get pickerTitle;

  /// No description provided for @pickerPinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get pickerPinned;

  /// No description provided for @pickerFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favourites'**
  String get pickerFavorites;

  /// No description provided for @pickerFrequent.
  ///
  /// In en, this message translates to:
  /// **'Often'**
  String get pickerFrequent;

  /// No description provided for @pickerRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get pickerRecent;

  /// No description provided for @pickerAll.
  ///
  /// In en, this message translates to:
  /// **'All exercises'**
  String get pickerAll;

  /// No description provided for @pickerResults.
  ///
  /// In en, this message translates to:
  /// **'Results'**
  String get pickerResults;

  /// No description provided for @pickerNoResults.
  ///
  /// In en, this message translates to:
  /// **'No exercise called “{query}”'**
  String pickerNoResults(String query);

  /// No description provided for @pickerCreate.
  ///
  /// In en, this message translates to:
  /// **'Create “{name}”'**
  String pickerCreate(String name);

  /// No description provided for @exerciseArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get exerciseArchived;

  /// No description provided for @exerciseCustom.
  ///
  /// In en, this message translates to:
  /// **'Your exercise'**
  String get exerciseCustom;

  /// No description provided for @loadingLabel.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loadingLabel;

  /// No description provided for @genericError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong reading your data.'**
  String get genericError;

  /// No description provided for @libraryExercises.
  ///
  /// In en, this message translates to:
  /// **'Exercises'**
  String get libraryExercises;

  /// No description provided for @libraryEquipment.
  ///
  /// In en, this message translates to:
  /// **'Equipment'**
  String get libraryEquipment;

  /// No description provided for @libraryNewExercise.
  ///
  /// In en, this message translates to:
  /// **'New exercise'**
  String get libraryNewExercise;

  /// No description provided for @libraryNewEquipment.
  ///
  /// In en, this message translates to:
  /// **'New equipment'**
  String get libraryNewEquipment;

  /// No description provided for @libraryFilters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get libraryFilters;

  /// No description provided for @libraryFiltersActive.
  ///
  /// In en, this message translates to:
  /// **'Filters, {count} on'**
  String libraryFiltersActive(int count);

  /// No description provided for @libraryFilterMuscles.
  ///
  /// In en, this message translates to:
  /// **'Muscles'**
  String get libraryFilterMuscles;

  /// No description provided for @libraryFilterEquipment.
  ///
  /// In en, this message translates to:
  /// **'Equipment type'**
  String get libraryFilterEquipment;

  /// No description provided for @libraryShowArchived.
  ///
  /// In en, this message translates to:
  /// **'Show archived'**
  String get libraryShowArchived;

  /// No description provided for @libraryResultCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 exercise} other{{count} exercises}}'**
  String libraryResultCount(int count);

  /// No description provided for @libraryNoMatchesTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching exercises'**
  String get libraryNoMatchesTitle;

  /// No description provided for @libraryNoMatchesMessage.
  ///
  /// In en, this message translates to:
  /// **'Try another name, or clear the filters. You can also create the exercise yourself.'**
  String get libraryNoMatchesMessage;

  /// No description provided for @libraryEquipmentEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No equipment yet'**
  String get libraryEquipmentEmptyTitle;

  /// No description provided for @libraryEquipmentEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Add the machines you train on. Each keeps its own settings, history and records.'**
  String get libraryEquipmentEmptyMessage;

  /// No description provided for @libraryClearValue.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get libraryClearValue;

  /// No description provided for @libraryNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get libraryNotSet;

  /// No description provided for @exerciseFavorite.
  ///
  /// In en, this message translates to:
  /// **'Favourite'**
  String get exerciseFavorite;

  /// No description provided for @exercisePinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get exercisePinned;

  /// No description provided for @exerciseMusclesPrimary.
  ///
  /// In en, this message translates to:
  /// **'Main muscles'**
  String get exerciseMusclesPrimary;

  /// No description provided for @exerciseMusclesSecondary.
  ///
  /// In en, this message translates to:
  /// **'Also works'**
  String get exerciseMusclesSecondary;

  /// No description provided for @exerciseMusclesNone.
  ///
  /// In en, this message translates to:
  /// **'No muscles listed'**
  String get exerciseMusclesNone;

  /// No description provided for @exerciseMachines.
  ///
  /// In en, this message translates to:
  /// **'Machines'**
  String get exerciseMachines;

  /// No description provided for @exerciseMachinesEmpty.
  ///
  /// In en, this message translates to:
  /// **'Link the machines you use for this exercise. Each keeps its own history and setup note.'**
  String get exerciseMachinesEmpty;

  /// No description provided for @exerciseLinkMachine.
  ///
  /// In en, this message translates to:
  /// **'Link a machine'**
  String get exerciseLinkMachine;

  /// No description provided for @exerciseNewMachine.
  ///
  /// In en, this message translates to:
  /// **'New machine'**
  String get exerciseNewMachine;

  /// No description provided for @exerciseLinkPickerEmpty.
  ///
  /// In en, this message translates to:
  /// **'No other machines yet. Create one for this exercise.'**
  String get exerciseLinkPickerEmpty;

  /// No description provided for @exerciseSetupNote.
  ///
  /// In en, this message translates to:
  /// **'Setup note'**
  String get exerciseSetupNote;

  /// No description provided for @exerciseSetupNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Seat 4, back pad 2'**
  String get exerciseSetupNoteHint;

  /// No description provided for @exerciseSetupNoteHelper.
  ///
  /// In en, this message translates to:
  /// **'Shown while you log this exercise on this machine.'**
  String get exerciseSetupNoteHelper;

  /// No description provided for @exerciseOpenMachine.
  ///
  /// In en, this message translates to:
  /// **'Open machine'**
  String get exerciseOpenMachine;

  /// No description provided for @exerciseUnlink.
  ///
  /// In en, this message translates to:
  /// **'Unlink'**
  String get exerciseUnlink;

  /// No description provided for @exerciseUnlinked.
  ///
  /// In en, this message translates to:
  /// **'Machine unlinked'**
  String get exerciseUnlinked;

  /// No description provided for @exerciseVariationOf.
  ///
  /// In en, this message translates to:
  /// **'Variation of'**
  String get exerciseVariationOf;

  /// No description provided for @exerciseVariations.
  ///
  /// In en, this message translates to:
  /// **'Variations'**
  String get exerciseVariations;

  /// No description provided for @exerciseAliases.
  ///
  /// In en, this message translates to:
  /// **'Also called'**
  String get exerciseAliases;

  /// No description provided for @exerciseInstructions.
  ///
  /// In en, this message translates to:
  /// **'How to do it'**
  String get exerciseInstructions;

  /// No description provided for @exerciseRest.
  ///
  /// In en, this message translates to:
  /// **'Rest between sets'**
  String get exerciseRest;

  /// No description provided for @exerciseRestValue.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s'**
  String exerciseRestValue(int seconds);

  /// No description provided for @exerciseRestDefault.
  ///
  /// In en, this message translates to:
  /// **'Uses the default from settings'**
  String get exerciseRestDefault;

  /// No description provided for @exerciseAttribution.
  ///
  /// In en, this message translates to:
  /// **'Exercise data: wger.de · {license}'**
  String exerciseAttribution(String license);

  /// No description provided for @exerciseAttributionAuthor.
  ///
  /// In en, this message translates to:
  /// **'Exercise data: wger.de · {license} · {author}'**
  String exerciseAttributionAuthor(String license, String author);

  /// No description provided for @exerciseArchivedNote.
  ///
  /// In en, this message translates to:
  /// **'Archived. It\'s hidden from the library and the exercise picker, and its history is kept.'**
  String get exerciseArchivedNote;

  /// No description provided for @exerciseArchivedToast.
  ///
  /// In en, this message translates to:
  /// **'Exercise archived'**
  String get exerciseArchivedToast;

  /// No description provided for @exerciseUnarchivedToast.
  ///
  /// In en, this message translates to:
  /// **'Exercise is back in the library'**
  String get exerciseUnarchivedToast;

  /// No description provided for @exerciseDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this exercise?'**
  String get exerciseDeleteTitle;

  /// No description provided for @exerciseDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'It is removed from your library. This can\'t be undone.'**
  String get exerciseDeleteMessage;

  /// No description provided for @exerciseDeletedToast.
  ///
  /// In en, this message translates to:
  /// **'Exercise deleted'**
  String get exerciseDeletedToast;

  /// No description provided for @exerciseDeleteBlockedTitle.
  ///
  /// In en, this message translates to:
  /// **'This exercise has workout history'**
  String get exerciseDeleteBlockedTitle;

  /// No description provided for @exerciseDeleteBlockedMessage.
  ///
  /// In en, this message translates to:
  /// **'Exercises you\'ve logged can\'t be deleted, so your history stays complete. Archive it to hide it from the library and the picker.'**
  String get exerciseDeleteBlockedMessage;

  /// No description provided for @exerciseNotFound.
  ///
  /// In en, this message translates to:
  /// **'This exercise no longer exists.'**
  String get exerciseNotFound;

  /// No description provided for @exerciseFormNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New exercise'**
  String get exerciseFormNewTitle;

  /// No description provided for @exerciseFormEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit exercise'**
  String get exerciseFormEditTitle;

  /// No description provided for @exerciseFormName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get exerciseFormName;

  /// No description provided for @exerciseFormNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Give the exercise a name.'**
  String get exerciseFormNameRequired;

  /// No description provided for @exerciseFormCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get exerciseFormCategory;

  /// No description provided for @exerciseFormCategoryRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a category.'**
  String get exerciseFormCategoryRequired;

  /// No description provided for @exerciseFormEquipment.
  ///
  /// In en, this message translates to:
  /// **'Equipment type'**
  String get exerciseFormEquipment;

  /// No description provided for @exerciseFormEquipmentHelper.
  ///
  /// In en, this message translates to:
  /// **'Optional. Tap again to clear.'**
  String get exerciseFormEquipmentHelper;

  /// No description provided for @exerciseFormTracking.
  ///
  /// In en, this message translates to:
  /// **'What you log'**
  String get exerciseFormTracking;

  /// No description provided for @exerciseFormAliases.
  ///
  /// In en, this message translates to:
  /// **'Other names'**
  String get exerciseFormAliases;

  /// No description provided for @exerciseFormAliasesHelper.
  ///
  /// In en, this message translates to:
  /// **'Separate with commas. Search finds these too.'**
  String get exerciseFormAliasesHelper;

  /// No description provided for @exerciseFormDatasetAliases.
  ///
  /// In en, this message translates to:
  /// **'From the library: {aliases}'**
  String exerciseFormDatasetAliases(String aliases);

  /// No description provided for @exerciseFormVariationNone.
  ///
  /// In en, this message translates to:
  /// **'Not a variation'**
  String get exerciseFormVariationNone;

  /// No description provided for @exerciseFormBundledNote.
  ///
  /// In en, this message translates to:
  /// **'This exercise comes with Setwise. You can rename it, add names and set its rest. Everything else stays as shipped.'**
  String get exerciseFormBundledNote;

  /// No description provided for @exerciseFormRestPad.
  ///
  /// In en, this message translates to:
  /// **'Rest between sets, seconds'**
  String get exerciseFormRestPad;

  /// No description provided for @equipmentNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New equipment'**
  String get equipmentNewTitle;

  /// No description provided for @equipmentEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Equipment'**
  String get equipmentEditTitle;

  /// No description provided for @equipmentName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get equipmentName;

  /// No description provided for @equipmentNameHint.
  ///
  /// In en, this message translates to:
  /// **'Chest press, machine A'**
  String get equipmentNameHint;

  /// No description provided for @equipmentNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Give it a name.'**
  String get equipmentNameRequired;

  /// No description provided for @equipmentKind.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get equipmentKind;

  /// No description provided for @equipmentKindRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a type.'**
  String get equipmentKindRequired;

  /// No description provided for @equipmentGym.
  ///
  /// In en, this message translates to:
  /// **'Gym'**
  String get equipmentGym;

  /// No description provided for @equipmentGymNone.
  ///
  /// In en, this message translates to:
  /// **'Any gym'**
  String get equipmentGymNone;

  /// No description provided for @equipmentUnit.
  ///
  /// In en, this message translates to:
  /// **'Load unit'**
  String get equipmentUnit;

  /// No description provided for @equipmentUnitHelper.
  ///
  /// In en, this message translates to:
  /// **'Pin position is for stacks numbered by plate instead of weight. It never mixes with kg totals.'**
  String get equipmentUnitHelper;

  /// No description provided for @equipmentBaseLoad.
  ///
  /// In en, this message translates to:
  /// **'Starting weight'**
  String get equipmentBaseLoad;

  /// No description provided for @equipmentBaseLoadHelper.
  ///
  /// In en, this message translates to:
  /// **'The bar, sled or carriage weight, if it counts.'**
  String get equipmentBaseLoadHelper;

  /// No description provided for @equipmentIncrement.
  ///
  /// In en, this message translates to:
  /// **'Step'**
  String get equipmentIncrement;

  /// No description provided for @equipmentIncrementHelper.
  ///
  /// In en, this message translates to:
  /// **'How much + and − change the load. Empty uses the default from settings.'**
  String get equipmentIncrementHelper;

  /// No description provided for @equipmentIncrementInvalid.
  ///
  /// In en, this message translates to:
  /// **'The step must be more than zero.'**
  String get equipmentIncrementInvalid;

  /// No description provided for @equipmentBrand.
  ///
  /// In en, this message translates to:
  /// **'Brand'**
  String get equipmentBrand;

  /// No description provided for @equipmentModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get equipmentModel;

  /// No description provided for @equipmentNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get equipmentNotes;

  /// No description provided for @equipmentSetupNoteFor.
  ///
  /// In en, this message translates to:
  /// **'Setup note for {exercise}'**
  String equipmentSetupNoteFor(String exercise);

  /// No description provided for @equipmentLinkedExercises.
  ///
  /// In en, this message translates to:
  /// **'Exercises on this machine'**
  String get equipmentLinkedExercises;

  /// No description provided for @equipmentLinkedEmpty.
  ///
  /// In en, this message translates to:
  /// **'Not linked to an exercise yet. Link it from an exercise\'s page.'**
  String get equipmentLinkedEmpty;

  /// No description provided for @equipmentArchivedNote.
  ///
  /// In en, this message translates to:
  /// **'Archived. It\'s hidden from lists, and its history is kept.'**
  String get equipmentArchivedNote;

  /// No description provided for @equipmentArchivedToast.
  ///
  /// In en, this message translates to:
  /// **'Equipment archived'**
  String get equipmentArchivedToast;

  /// No description provided for @equipmentUnarchivedToast.
  ///
  /// In en, this message translates to:
  /// **'Equipment is back in your list'**
  String get equipmentUnarchivedToast;

  /// No description provided for @equipmentSavedToast.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get equipmentSavedToast;

  /// No description provided for @equipmentNotFound.
  ///
  /// In en, this message translates to:
  /// **'This equipment no longer exists.'**
  String get equipmentNotFound;

  /// No description provided for @gymNew.
  ///
  /// In en, this message translates to:
  /// **'New gym'**
  String get gymNew;

  /// No description provided for @gymName.
  ///
  /// In en, this message translates to:
  /// **'Gym name'**
  String get gymName;

  /// No description provided for @gymNameHint.
  ///
  /// In en, this message translates to:
  /// **'Home, City gym'**
  String get gymNameHint;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
