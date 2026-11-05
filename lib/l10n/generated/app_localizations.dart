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

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsUnitsSection.
  ///
  /// In en, this message translates to:
  /// **'Units'**
  String get settingsUnitsSection;

  /// No description provided for @settingsDefaultUnit.
  ///
  /// In en, this message translates to:
  /// **'Weight unit'**
  String get settingsDefaultUnit;

  /// No description provided for @settingsDefaultUnitHelp.
  ///
  /// In en, this message translates to:
  /// **'Used for new sets, unless a machine has its own unit.'**
  String get settingsDefaultUnitHelp;

  /// No description provided for @settingsIncrementKg.
  ///
  /// In en, this message translates to:
  /// **'Step in kg'**
  String get settingsIncrementKg;

  /// No description provided for @settingsIncrementLb.
  ///
  /// In en, this message translates to:
  /// **'Step in lb'**
  String get settingsIncrementLb;

  /// No description provided for @settingsIncrementHelp.
  ///
  /// In en, this message translates to:
  /// **'How much + and − change a weight, unless a machine sets its own step.'**
  String get settingsIncrementHelp;

  /// No description provided for @settingsIncrementPadTitle.
  ///
  /// In en, this message translates to:
  /// **'Step, {unit}'**
  String settingsIncrementPadTitle(String unit);

  /// No description provided for @settingsIncrementInvalid.
  ///
  /// In en, this message translates to:
  /// **'The step has to be more than zero.'**
  String get settingsIncrementInvalid;

  /// No description provided for @settingsRestSection.
  ///
  /// In en, this message translates to:
  /// **'Rest timer'**
  String get settingsRestSection;

  /// No description provided for @settingsRestDefault.
  ///
  /// In en, this message translates to:
  /// **'Default rest'**
  String get settingsRestDefault;

  /// No description provided for @settingsRestDefaultHelp.
  ///
  /// In en, this message translates to:
  /// **'Exercises can set their own.'**
  String get settingsRestDefaultHelp;

  /// No description provided for @settingsRestPadTitle.
  ///
  /// In en, this message translates to:
  /// **'Default rest, seconds'**
  String get settingsRestPadTitle;

  /// No description provided for @settingsRestRange.
  ///
  /// In en, this message translates to:
  /// **'Rest has to be between {min} seconds and {max} minutes.'**
  String settingsRestRange(int min, int max);

  /// No description provided for @settingsRestAutoStart.
  ///
  /// In en, this message translates to:
  /// **'Start after each set'**
  String get settingsRestAutoStart;

  /// No description provided for @settingsRestAutoStartHelp.
  ///
  /// In en, this message translates to:
  /// **'The timer starts when you tick a set.'**
  String get settingsRestAutoStartHelp;

  /// No description provided for @settingsRestNotify.
  ///
  /// In en, this message translates to:
  /// **'Notify when rest is over'**
  String get settingsRestNotify;

  /// No description provided for @settingsRestNotifyHelp.
  ///
  /// In en, this message translates to:
  /// **'Shows a notification while Setwise is in the background.'**
  String get settingsRestNotifyHelp;

  /// No description provided for @settingsRestNotifyDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for Setwise. Allow them in Android settings to use this.'**
  String get settingsRestNotifyDenied;

  /// No description provided for @settingsWorkoutSection.
  ///
  /// In en, this message translates to:
  /// **'Workout'**
  String get settingsWorkoutSection;

  /// No description provided for @settingsKeepScreenOn.
  ///
  /// In en, this message translates to:
  /// **'Keep the screen on'**
  String get settingsKeepScreenOn;

  /// No description provided for @settingsKeepScreenOnHelp.
  ///
  /// In en, this message translates to:
  /// **'Only while a workout is open.'**
  String get settingsKeepScreenOnHelp;

  /// No description provided for @settingsAppearanceSection.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearanceSection;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// No description provided for @settingsDataSection.
  ///
  /// In en, this message translates to:
  /// **'Your data'**
  String get settingsDataSection;

  /// No description provided for @settingsTrash.
  ///
  /// In en, this message translates to:
  /// **'Deleted workouts'**
  String get settingsTrash;

  /// No description provided for @settingsTrashHelp.
  ///
  /// In en, this message translates to:
  /// **'Kept for 30 days, then removed for good.'**
  String get settingsTrashHelp;

  /// No description provided for @settingsCredits.
  ///
  /// In en, this message translates to:
  /// **'Credits and licences'**
  String get settingsCredits;

  /// No description provided for @backupExport.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get backupExport;

  /// No description provided for @backupExportHelp.
  ///
  /// In en, this message translates to:
  /// **'Saves everything to one file you can keep anywhere.'**
  String get backupExportHelp;

  /// No description provided for @backupRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore from a backup'**
  String get backupRestore;

  /// No description provided for @backupRestoreHelp.
  ///
  /// In en, this message translates to:
  /// **'Replaces everything on this phone with the backup.'**
  String get backupRestoreHelp;

  /// No description provided for @backupConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore this backup?'**
  String get backupConfirmTitle;

  /// No description provided for @backupConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'It holds {count, plural, =0{no workouts} =1{1 workout} other{{count} workouts}}. Replace everything on this phone with this backup? Your current data is saved as a safety copy first.'**
  String backupConfirmMessage(int count);

  /// No description provided for @backupConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get backupConfirmAction;

  /// No description provided for @backupRestored.
  ///
  /// In en, this message translates to:
  /// **'Backup restored.'**
  String get backupRestored;

  /// No description provided for @backupExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t create the backup. Nothing was changed.'**
  String get backupExportFailed;

  /// No description provided for @backupRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t restore the backup. Your data is unchanged.'**
  String get backupRestoreFailed;

  /// No description provided for @backupProblemUnreadable.
  ///
  /// In en, this message translates to:
  /// **'That file isn\'t a zip Setwise can read.'**
  String get backupProblemUnreadable;

  /// No description provided for @backupProblemMissingData.
  ///
  /// In en, this message translates to:
  /// **'That zip isn\'t a Setwise backup.'**
  String get backupProblemMissingData;

  /// No description provided for @backupProblemMalformed.
  ///
  /// In en, this message translates to:
  /// **'The backup file is damaged.'**
  String get backupProblemMalformed;

  /// No description provided for @backupProblemNotSetwise.
  ///
  /// In en, this message translates to:
  /// **'That file comes from another app.'**
  String get backupProblemNotSetwise;

  /// No description provided for @backupProblemNewer.
  ///
  /// In en, this message translates to:
  /// **'This backup comes from a newer version of Setwise. Update the app, then restore it.'**
  String get backupProblemNewer;

  /// No description provided for @backupProblemUnknown.
  ///
  /// In en, this message translates to:
  /// **'This backup holds data this version of Setwise doesn\'t know.'**
  String get backupProblemUnknown;

  /// No description provided for @backupProblemIntegrity.
  ///
  /// In en, this message translates to:
  /// **'The backup\'s records don\'t fit together, so nothing was restored.'**
  String get backupProblemIntegrity;

  /// No description provided for @creditsTitle.
  ///
  /// In en, this message translates to:
  /// **'Credits'**
  String get creditsTitle;

  /// No description provided for @creditsDatasetSection.
  ///
  /// In en, this message translates to:
  /// **'Exercise library'**
  String get creditsDatasetSection;

  /// No description provided for @creditsDatasetPerEntry.
  ///
  /// In en, this message translates to:
  /// **'Each exercise keeps its own licence and author, shown on its page in the library.'**
  String get creditsDatasetPerEntry;

  /// No description provided for @creditsSource.
  ///
  /// In en, this message translates to:
  /// **'Source: {url}'**
  String creditsSource(String url);

  /// No description provided for @creditsDatasetMissing.
  ///
  /// In en, this message translates to:
  /// **'The exercise library hasn\'t been loaded yet.'**
  String get creditsDatasetMissing;

  /// No description provided for @creditsFontSection.
  ///
  /// In en, this message translates to:
  /// **'Typeface'**
  String get creditsFontSection;

  /// No description provided for @creditsFontBody.
  ///
  /// In en, this message translates to:
  /// **'Archivo by Omnibus-Type, used under the SIL Open Font License 1.1.'**
  String get creditsFontBody;

  /// No description provided for @creditsPackages.
  ///
  /// In en, this message translates to:
  /// **'Open-source licences'**
  String get creditsPackages;

  /// No description provided for @creditsPackagesHelp.
  ///
  /// In en, this message translates to:
  /// **'The packages Setwise is built with'**
  String get creditsPackagesHelp;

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
