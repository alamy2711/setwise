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

  /// No description provided for @workoutTitleFallback.
  ///
  /// In en, this message translates to:
  /// **'Workout'**
  String get workoutTitleFallback;

  /// No description provided for @workoutTitleTwo.
  ///
  /// In en, this message translates to:
  /// **'{a} and {b}'**
  String workoutTitleTwo(String a, String b);

  /// No description provided for @workoutTitleThree.
  ///
  /// In en, this message translates to:
  /// **'{a}, {b} and {c}'**
  String workoutTitleThree(String a, String b, String c);

  /// No description provided for @workoutElapsed.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min in'**
  String workoutElapsed(int minutes);

  /// No description provided for @workoutFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get workoutFinish;

  /// No description provided for @workoutAddExercise.
  ///
  /// In en, this message translates to:
  /// **'Add exercise'**
  String get workoutAddExercise;

  /// No description provided for @workoutAddSet.
  ///
  /// In en, this message translates to:
  /// **'Add set'**
  String get workoutAddSet;

  /// No description provided for @workoutEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Add your first exercise'**
  String get workoutEmptyTitle;

  /// No description provided for @workoutEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Pick from your pinned and recent exercises, or search the library.'**
  String get workoutEmptyMessage;

  /// No description provided for @workoutNoneActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'No workout in progress'**
  String get workoutNoneActiveTitle;

  /// No description provided for @workoutNoneActiveMessage.
  ///
  /// In en, this message translates to:
  /// **'Start one from the Train tab whenever you\'re ready.'**
  String get workoutNoneActiveMessage;

  /// No description provided for @workoutFinishTitle.
  ///
  /// In en, this message translates to:
  /// **'Finish workout?'**
  String get workoutFinishTitle;

  /// No description provided for @workoutFinishMessage.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 set ticked.} other{{count} sets ticked.}}'**
  String workoutFinishMessage(int count);

  /// No description provided for @workoutFinishUnticked.
  ///
  /// In en, this message translates to:
  /// **'Sets you didn\'t tick stay as not done if they have values, and empty ones are removed.'**
  String get workoutFinishUnticked;

  /// No description provided for @workoutFinishNothingTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing ticked yet'**
  String get workoutFinishNothingTitle;

  /// No description provided for @workoutFinishNothingMessage.
  ///
  /// In en, this message translates to:
  /// **'No set was ticked, so there is nothing to save. Discard this workout?'**
  String get workoutFinishNothingMessage;

  /// No description provided for @workoutDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard workout'**
  String get workoutDiscard;

  /// No description provided for @workoutDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard this workout?'**
  String get workoutDiscardTitle;

  /// No description provided for @workoutDiscardEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing was ticked, so it will be deleted.'**
  String get workoutDiscardEmpty;

  /// No description provided for @workoutDiscardTrash.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{It moves to the trash with its 1 ticked set.} other{It moves to the trash with its {count} ticked sets.}} You can restore it for 30 days.'**
  String workoutDiscardTrash(int count);

  /// No description provided for @workoutRename.
  ///
  /// In en, this message translates to:
  /// **'Rename workout'**
  String get workoutRename;

  /// No description provided for @workoutNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get workoutNameLabel;

  /// No description provided for @workoutNameHelper.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to name it after what you trained.'**
  String get workoutNameHelper;

  /// No description provided for @workoutNotes.
  ///
  /// In en, this message translates to:
  /// **'Workout notes'**
  String get workoutNotes;

  /// No description provided for @workoutNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get workoutNotesLabel;

  /// No description provided for @workoutMinimize.
  ///
  /// In en, this message translates to:
  /// **'Back to tabs'**
  String get workoutMinimize;

  /// No description provided for @workoutInProgress.
  ///
  /// In en, this message translates to:
  /// **'Workout in progress'**
  String get workoutInProgress;

  /// No description provided for @workoutResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get workoutResume;

  /// No description provided for @workoutSetsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No sets yet} =1{1 set} other{{count} sets}}'**
  String workoutSetsCount(int count);

  /// No description provided for @workoutOptions.
  ///
  /// In en, this message translates to:
  /// **'Workout options'**
  String get workoutOptions;

  /// No description provided for @lastTimeOn.
  ///
  /// In en, this message translates to:
  /// **'Last time on {machine}, {date}'**
  String lastTimeOn(String machine, String date);

  /// No description provided for @lastTimeDate.
  ///
  /// In en, this message translates to:
  /// **'Last time {date}'**
  String lastTimeDate(String date);

  /// No description provided for @lastTimeNone.
  ///
  /// In en, this message translates to:
  /// **'No history yet'**
  String get lastTimeNone;

  /// No description provided for @noMachine.
  ///
  /// In en, this message translates to:
  /// **'No machine'**
  String get noMachine;

  /// No description provided for @exerciseOptions.
  ///
  /// In en, this message translates to:
  /// **'Exercise options'**
  String get exerciseOptions;

  /// No description provided for @exerciseMenuChangeMachine.
  ///
  /// In en, this message translates to:
  /// **'Change machine'**
  String get exerciseMenuChangeMachine;

  /// No description provided for @exerciseMenuNewMachine.
  ///
  /// In en, this message translates to:
  /// **'New machine'**
  String get exerciseMenuNewMachine;

  /// No description provided for @exerciseMenuCopyLast.
  ///
  /// In en, this message translates to:
  /// **'Copy last time'**
  String get exerciseMenuCopyLast;

  /// No description provided for @exerciseMenuRest.
  ///
  /// In en, this message translates to:
  /// **'Rest time'**
  String get exerciseMenuRest;

  /// No description provided for @exerciseMenuNotes.
  ///
  /// In en, this message translates to:
  /// **'Note for this exercise'**
  String get exerciseMenuNotes;

  /// No description provided for @exerciseMenuSuperset.
  ///
  /// In en, this message translates to:
  /// **'Superset with next'**
  String get exerciseMenuSuperset;

  /// No description provided for @exerciseMenuLeaveSuperset.
  ///
  /// In en, this message translates to:
  /// **'Leave superset'**
  String get exerciseMenuLeaveSuperset;

  /// No description provided for @exerciseMenuMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get exerciseMenuMoveUp;

  /// No description provided for @exerciseMenuMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get exerciseMenuMoveDown;

  /// No description provided for @exerciseMenuDetails.
  ///
  /// In en, this message translates to:
  /// **'Exercise details'**
  String get exerciseMenuDetails;

  /// No description provided for @exerciseMenuRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from workout'**
  String get exerciseMenuRemove;

  /// No description provided for @exerciseRemoved.
  ///
  /// In en, this message translates to:
  /// **'{name} removed'**
  String exerciseRemoved(String name);

  /// No description provided for @copiedLastTime.
  ///
  /// In en, this message translates to:
  /// **'Copied last time\'s sets'**
  String get copiedLastTime;

  /// No description provided for @supersetLabel.
  ///
  /// In en, this message translates to:
  /// **'Superset'**
  String get supersetLabel;

  /// No description provided for @setRemoved.
  ///
  /// In en, this message translates to:
  /// **'Set removed'**
  String get setRemoved;

  /// No description provided for @setMenuTitle.
  ///
  /// In en, this message translates to:
  /// **'Set {badge}'**
  String setMenuTitle(String badge);

  /// No description provided for @setMenuType.
  ///
  /// In en, this message translates to:
  /// **'Set type'**
  String get setMenuType;

  /// No description provided for @setMenuRpe.
  ///
  /// In en, this message translates to:
  /// **'RPE'**
  String get setMenuRpe;

  /// No description provided for @setMenuRir.
  ///
  /// In en, this message translates to:
  /// **'Reps in reserve'**
  String get setMenuRir;

  /// No description provided for @setMenuUnit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get setMenuUnit;

  /// No description provided for @setMenuNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get setMenuNote;

  /// No description provided for @setMenuDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate set'**
  String get setMenuDuplicate;

  /// No description provided for @setMenuDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete set'**
  String get setMenuDelete;

  /// No description provided for @setMenuNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get setMenuNone;

  /// No description provided for @timeLabel.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get timeLabel;

  /// No description provided for @timeSecondsTitle.
  ///
  /// In en, this message translates to:
  /// **'{name}, seconds'**
  String timeSecondsTitle(String name);

  /// No description provided for @distanceLabel.
  ///
  /// In en, this message translates to:
  /// **'km'**
  String get distanceLabel;

  /// No description provided for @restLabel.
  ///
  /// In en, this message translates to:
  /// **'Rest'**
  String get restLabel;

  /// No description provided for @restSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get restSkip;

  /// No description provided for @restLess.
  ///
  /// In en, this message translates to:
  /// **'15 seconds less'**
  String get restLess;

  /// No description provided for @restMore.
  ///
  /// In en, this message translates to:
  /// **'15 seconds more'**
  String get restMore;

  /// No description provided for @restOver.
  ///
  /// In en, this message translates to:
  /// **'Rest over'**
  String get restOver;

  /// No description provided for @restChannelRunning.
  ///
  /// In en, this message translates to:
  /// **'Rest timer'**
  String get restChannelRunning;

  /// No description provided for @restChannelDone.
  ///
  /// In en, this message translates to:
  /// **'Rest finished'**
  String get restChannelDone;

  /// No description provided for @restRunningTitle.
  ///
  /// In en, this message translates to:
  /// **'Resting'**
  String get restRunningTitle;

  /// No description provided for @restDoneBody.
  ///
  /// In en, this message translates to:
  /// **'Time for your next set.'**
  String get restDoneBody;

  /// No description provided for @restSecondsTitle.
  ///
  /// In en, this message translates to:
  /// **'Rest, seconds'**
  String get restSecondsTitle;

  /// No description provided for @restUseDefault.
  ///
  /// In en, this message translates to:
  /// **'Use default ({seconds} s)'**
  String restUseDefault(int seconds);

  /// No description provided for @setSemantic.
  ///
  /// In en, this message translates to:
  /// **'Set {badge}. Last time {last}. Today {today}. {state}'**
  String setSemantic(String badge, String last, String today, String state);

  /// No description provided for @semanticsDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get semanticsDone;

  /// No description provided for @semanticsNotDone.
  ///
  /// In en, this message translates to:
  /// **'Not done'**
  String get semanticsNotDone;

  /// No description provided for @semanticsNone.
  ///
  /// In en, this message translates to:
  /// **'none'**
  String get semanticsNone;

  /// No description provided for @historyTrash.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get historyTrash;

  /// No description provided for @historyToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get historyToday;

  /// No description provided for @historyYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get historyYesterday;

  /// No description provided for @historyMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String historyMinutes(int minutes);

  /// No description provided for @volumeKg.
  ///
  /// In en, this message translates to:
  /// **'{value} kg'**
  String volumeKg(String value);

  /// No description provided for @sessionEditTimes.
  ///
  /// In en, this message translates to:
  /// **'Times'**
  String get sessionEditTimes;

  /// No description provided for @sessionStarted.
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get sessionStarted;

  /// No description provided for @sessionEnded.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get sessionEnded;

  /// No description provided for @sessionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete workout'**
  String get sessionDelete;

  /// No description provided for @sessionDeleted.
  ///
  /// In en, this message translates to:
  /// **'Workout moved to trash'**
  String get sessionDeleted;

  /// No description provided for @sessionNotFound.
  ///
  /// In en, this message translates to:
  /// **'This workout no longer exists.'**
  String get sessionNotFound;

  /// No description provided for @sessionNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get sessionNotes;

  /// No description provided for @trashTitle.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get trashTitle;

  /// No description provided for @trashEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Trash is empty'**
  String get trashEmptyTitle;

  /// No description provided for @trashEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Deleted workouts stay here for 30 days, then they\'re removed for good.'**
  String get trashEmptyMessage;

  /// No description provided for @trashRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get trashRestore;

  /// No description provided for @trashDeleteForever.
  ///
  /// In en, this message translates to:
  /// **'Delete for good'**
  String get trashDeleteForever;

  /// No description provided for @trashDeleteForeverTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete for good?'**
  String get trashDeleteForeverTitle;

  /// No description provided for @trashDeleteForeverMessage.
  ///
  /// In en, this message translates to:
  /// **'This workout can\'t be restored afterwards.'**
  String get trashDeleteForeverMessage;

  /// No description provided for @trashDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Removed today} =1{1 day left} other{{count} days left}}'**
  String trashDaysLeft(int count);

  /// No description provided for @trashRestored.
  ///
  /// In en, this message translates to:
  /// **'Workout restored'**
  String get trashRestored;

  /// No description provided for @trainPinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get trainPinned;

  /// No description provided for @trainRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent workouts'**
  String get trainRecent;

  /// No description provided for @trainSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get trainSeeAll;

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
  /// **'It holds {count, plural, =0{no workouts} =1{1 workout} other{{count} workouts}} and {photos, plural, =0{no photos} =1{1 photo} other{{photos} photos}}. Replace everything on this phone with this backup? Your current data is saved as a safety copy first.'**
  String backupConfirmMessage(int photos, int count);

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

  /// No description provided for @creditsArtSection.
  ///
  /// In en, this message translates to:
  /// **'Body map and icons'**
  String get creditsArtSection;

  /// No description provided for @creditsArtBody.
  ///
  /// In en, this message translates to:
  /// **'Anatomy illustrations by Ryan Graves, used under CC BY 4.0 (figma.com/community/file/1320468164820924031), via the flutter_body_atlas package. Icons from Hugeicons (MIT), plus Setwise\'s own drawn in the same style.'**
  String get creditsArtBody;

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
  /// **'Pin'**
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
  /// **'Exercises you\'ve logged or put in a template can\'t be deleted, so your history and plans stay complete. Archive it to hide it from the library and the picker.'**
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
  /// **'Description'**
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

  /// No description provided for @progressOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get progressOverview;

  /// No description provided for @progressExercises.
  ///
  /// In en, this message translates to:
  /// **'Exercises'**
  String get progressExercises;

  /// No description provided for @periodToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get periodToday;

  /// No description provided for @periodThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get periodThisWeek;

  /// No description provided for @periodAllTime.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get periodAllTime;

  /// No description provided for @periodPickTitle.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get periodPickTitle;

  /// No description provided for @periodWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get periodWeek;

  /// No description provided for @periodMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get periodMonth;

  /// No description provided for @periodYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get periodYear;

  /// No description provided for @periodPickDay.
  ///
  /// In en, this message translates to:
  /// **'A day…'**
  String get periodPickDay;

  /// No description provided for @periodCustom.
  ///
  /// In en, this message translates to:
  /// **'A date range…'**
  String get periodCustom;

  /// No description provided for @periodPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous period'**
  String get periodPrevious;

  /// No description provided for @periodNext.
  ///
  /// In en, this message translates to:
  /// **'Next period'**
  String get periodNext;

  /// No description provided for @periodChange.
  ///
  /// In en, this message translates to:
  /// **'Change period, {current}'**
  String periodChange(String current);

  /// No description provided for @statWorkouts.
  ///
  /// In en, this message translates to:
  /// **'Workouts'**
  String get statWorkouts;

  /// No description provided for @statVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get statVolume;

  /// No description provided for @statSets.
  ///
  /// In en, this message translates to:
  /// **'Sets'**
  String get statSets;

  /// No description provided for @statReps.
  ///
  /// In en, this message translates to:
  /// **'Reps'**
  String get statReps;

  /// No description provided for @statAverageTime.
  ///
  /// In en, this message translates to:
  /// **'Average time'**
  String get statAverageTime;

  /// No description provided for @statPerWeek.
  ///
  /// In en, this message translates to:
  /// **'Per week'**
  String get statPerWeek;

  /// No description provided for @statFootnote.
  ///
  /// In en, this message translates to:
  /// **'Warm-up sets aren\'t counted. Volume is weight × reps on weighted exercises.'**
  String get statFootnote;

  /// No description provided for @chartVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get chartVolume;

  /// No description provided for @chartSets.
  ///
  /// In en, this message translates to:
  /// **'Sets'**
  String get chartSets;

  /// No description provided for @chartWorkouts.
  ///
  /// In en, this message translates to:
  /// **'Workouts'**
  String get chartWorkouts;

  /// No description provided for @progressNoWorkoutsInPeriod.
  ///
  /// In en, this message translates to:
  /// **'No workouts in this period.'**
  String get progressNoWorkoutsInPeriod;

  /// No description provided for @progressNoWorkoutsInPeriodHelp.
  ///
  /// In en, this message translates to:
  /// **'Pick another period, or log a workout from Train.'**
  String get progressNoWorkoutsInPeriodHelp;

  /// No description provided for @consistencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Consistency'**
  String get consistencyTitle;

  /// No description provided for @consistencyWeeks.
  ///
  /// In en, this message translates to:
  /// **'{trained} of {total} weeks'**
  String consistencyWeeks(int trained, int total);

  /// No description provided for @consistencyStreak.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No streak right now} =1{1-week streak} other{{count}-week streak}}'**
  String consistencyStreak(int count);

  /// No description provided for @musclesTitle.
  ///
  /// In en, this message translates to:
  /// **'Muscles'**
  String get musclesTitle;

  /// No description provided for @regionUpper.
  ///
  /// In en, this message translates to:
  /// **'Upper body'**
  String get regionUpper;

  /// No description provided for @regionLower.
  ///
  /// In en, this message translates to:
  /// **'Lower body'**
  String get regionLower;

  /// No description provided for @regionCore.
  ///
  /// In en, this message translates to:
  /// **'Core'**
  String get regionCore;

  /// No description provided for @musclesSets.
  ///
  /// In en, this message translates to:
  /// **'{value} sets'**
  String musclesSets(String value);

  /// No description provided for @showAll.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get showAll;

  /// No description provided for @showLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get showLess;

  /// No description provided for @mostTrainedTitle.
  ///
  /// In en, this message translates to:
  /// **'Most trained'**
  String get mostTrainedTitle;

  /// No description provided for @progressWorkoutsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 workout} other{{count} workouts}}'**
  String progressWorkoutsCount(int count);

  /// No description provided for @mostImprovedTitle.
  ///
  /// In en, this message translates to:
  /// **'Most improved'**
  String get mostImprovedTitle;

  /// No description provided for @mostImprovedChange.
  ///
  /// In en, this message translates to:
  /// **'{from} → {to}'**
  String mostImprovedChange(String from, String to);

  /// No description provided for @recordsTitle.
  ///
  /// In en, this message translates to:
  /// **'Records'**
  String get recordsTitle;

  /// No description provided for @recordsRecentTitle.
  ///
  /// In en, this message translates to:
  /// **'Records, last 90 days'**
  String get recordsRecentTitle;

  /// No description provided for @recordsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No records in this period.'**
  String get recordsEmpty;

  /// No description provided for @recordHeaviest.
  ///
  /// In en, this message translates to:
  /// **'Heaviest'**
  String get recordHeaviest;

  /// No description provided for @recordE1rm.
  ///
  /// In en, this message translates to:
  /// **'Best e1RM'**
  String get recordE1rm;

  /// No description provided for @recordRepsAtLoad.
  ///
  /// In en, this message translates to:
  /// **'Most reps at this weight'**
  String get recordRepsAtLoad;

  /// No description provided for @recordMostReps.
  ///
  /// In en, this message translates to:
  /// **'Most reps'**
  String get recordMostReps;

  /// No description provided for @recordSessionVolume.
  ///
  /// In en, this message translates to:
  /// **'Best workout volume'**
  String get recordSessionVolume;

  /// No description provided for @recordLongestDuration.
  ///
  /// In en, this message translates to:
  /// **'Longest'**
  String get recordLongestDuration;

  /// No description provided for @recordLongestDistance.
  ///
  /// In en, this message translates to:
  /// **'Farthest'**
  String get recordLongestDistance;

  /// No description provided for @recordBadge.
  ///
  /// In en, this message translates to:
  /// **'PR'**
  String get recordBadge;

  /// No description provided for @recordSemantic.
  ///
  /// In en, this message translates to:
  /// **'Personal record: {kinds}.'**
  String recordSemantic(String kinds);

  /// No description provided for @sessionRecords.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 record} other{{count} records}}'**
  String sessionRecords(int count);

  /// No description provided for @progressSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search your exercises'**
  String get progressSearchHint;

  /// No description provided for @progressLastTrained.
  ///
  /// In en, this message translates to:
  /// **'Last {date}'**
  String progressLastTrained(String date);

  /// No description provided for @progressExercisesEmpty.
  ///
  /// In en, this message translates to:
  /// **'Exercises appear here once a workout with them is finished.'**
  String get progressExercisesEmpty;

  /// No description provided for @progressExercisesNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No logged exercise matches “{query}”.'**
  String progressExercisesNoMatch(String query);

  /// No description provided for @exerciseProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get exerciseProgressTitle;

  /// No description provided for @progressAllMachines.
  ///
  /// In en, this message translates to:
  /// **'All machines'**
  String get progressAllMachines;

  /// No description provided for @metricE1rm.
  ///
  /// In en, this message translates to:
  /// **'e1RM'**
  String get metricE1rm;

  /// No description provided for @metricWeight.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get metricWeight;

  /// No description provided for @metricReps.
  ///
  /// In en, this message translates to:
  /// **'Reps'**
  String get metricReps;

  /// No description provided for @metricVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get metricVolume;

  /// No description provided for @metricDuration.
  ///
  /// In en, this message translates to:
  /// **'Longest'**
  String get metricDuration;

  /// No description provided for @metricDistance.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get metricDistance;

  /// No description provided for @range3m.
  ///
  /// In en, this message translates to:
  /// **'3M'**
  String get range3m;

  /// No description provided for @range6m.
  ///
  /// In en, this message translates to:
  /// **'6M'**
  String get range6m;

  /// No description provided for @range1y.
  ///
  /// In en, this message translates to:
  /// **'1Y'**
  String get range1y;

  /// No description provided for @rangeAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get rangeAll;

  /// No description provided for @range3mLong.
  ///
  /// In en, this message translates to:
  /// **'Last 3 months'**
  String get range3mLong;

  /// No description provided for @range6mLong.
  ///
  /// In en, this message translates to:
  /// **'Last 6 months'**
  String get range6mLong;

  /// No description provided for @range1yLong.
  ///
  /// In en, this message translates to:
  /// **'Last 12 months'**
  String get range1yLong;

  /// No description provided for @rangeAllLong.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get rangeAllLong;

  /// No description provided for @progressLatest.
  ///
  /// In en, this message translates to:
  /// **'Latest, {date}'**
  String progressLatest(String date);

  /// No description provided for @formulaEpley.
  ///
  /// In en, this message translates to:
  /// **'e1RM by Epley: weight × (1 + reps ÷ 30), from sets of 12 reps or fewer.'**
  String get formulaEpley;

  /// No description provided for @formulaBrzycki.
  ///
  /// In en, this message translates to:
  /// **'e1RM by Brzycki: weight × 36 ÷ (37 − reps), from sets of 12 reps or fewer.'**
  String get formulaBrzycki;

  /// No description provided for @formulaChange.
  ///
  /// In en, this message translates to:
  /// **'Change formula'**
  String get formulaChange;

  /// No description provided for @progressLevelExcluded.
  ///
  /// In en, this message translates to:
  /// **'Machines loaded by pin position aren\'t shown with weights in kg or lb.'**
  String get progressLevelExcluded;

  /// No description provided for @progressPickMachineForRecords.
  ///
  /// In en, this message translates to:
  /// **'Records are kept per machine. Pick one above to see its records.'**
  String get progressPickMachineForRecords;

  /// No description provided for @progressMachineLevelNote.
  ///
  /// In en, this message translates to:
  /// **'This machine is loaded by pin position, so weights show as levels.'**
  String get progressMachineLevelNote;

  /// No description provided for @bestSetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Best by reps'**
  String get bestSetsTitle;

  /// No description provided for @bestSetsReps.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 rep} other{{count} reps}}'**
  String bestSetsReps(int count);

  /// No description provided for @progressSessionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Workouts'**
  String get progressSessionsTitle;

  /// No description provided for @progressShowAllCount.
  ///
  /// In en, this message translates to:
  /// **'Show all {count}'**
  String progressShowAllCount(int count);

  /// No description provided for @progressChartSemantics.
  ///
  /// In en, this message translates to:
  /// **'{metric} over time: {count} workouts from {first} to {last}. Latest {latest}, best {best}.'**
  String progressChartSemantics(
    String metric,
    int count,
    String first,
    String last,
    String latest,
    String best,
  );

  /// No description provided for @progressBarSemantics.
  ///
  /// In en, this message translates to:
  /// **'{metric} per period: {count} bars, total {total}.'**
  String progressBarSemantics(String metric, int count, String total);

  /// No description provided for @progressConsistencySemantics.
  ///
  /// In en, this message translates to:
  /// **'Workouts per week for the last {count} weeks.'**
  String progressConsistencySemantics(int count);

  /// No description provided for @progressOnePoint.
  ///
  /// In en, this message translates to:
  /// **'One workout so far. Log another to see a trend.'**
  String get progressOnePoint;

  /// No description provided for @progressNoDataForMetric.
  ///
  /// In en, this message translates to:
  /// **'No sets with this measure in the selected range.'**
  String get progressNoDataForMetric;

  /// No description provided for @exerciseProgressNone.
  ///
  /// In en, this message translates to:
  /// **'No finished workouts with this exercise yet.'**
  String get exerciseProgressNone;

  /// No description provided for @exerciseProgressOpen.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get exerciseProgressOpen;

  /// No description provided for @exerciseProgressSummary.
  ///
  /// In en, this message translates to:
  /// **'{workouts} · last {date}'**
  String exerciseProgressSummary(String workouts, String date);

  /// No description provided for @settingsProgressSection.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get settingsProgressSection;

  /// No description provided for @settingsE1rmFormula.
  ///
  /// In en, this message translates to:
  /// **'e1RM formula'**
  String get settingsE1rmFormula;

  /// No description provided for @settingsE1rmHelp.
  ///
  /// In en, this message translates to:
  /// **'How estimated one-rep maxes are worked out, for every chart and record.'**
  String get settingsE1rmHelp;

  /// No description provided for @settingsInsights.
  ///
  /// In en, this message translates to:
  /// **'Show insights'**
  String get settingsInsights;

  /// No description provided for @settingsInsightsHelp.
  ///
  /// In en, this message translates to:
  /// **'Patterns spotted in your own log, such as a lift that has stopped moving. Worked out on this phone from rules you can read.'**
  String get settingsInsightsHelp;

  /// No description provided for @e1rmEpley.
  ///
  /// In en, this message translates to:
  /// **'Epley'**
  String get e1rmEpley;

  /// No description provided for @e1rmBrzycki.
  ///
  /// In en, this message translates to:
  /// **'Brzycki'**
  String get e1rmBrzycki;

  /// No description provided for @devSampleHistory.
  ///
  /// In en, this message translates to:
  /// **'Fill with 5 years of sample workouts'**
  String get devSampleHistory;

  /// No description provided for @devSampleHistorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Debug builds only, and only while no workouts exist'**
  String get devSampleHistorySubtitle;

  /// No description provided for @devSampleHistoryDone.
  ///
  /// In en, this message translates to:
  /// **'Added {summary}'**
  String devSampleHistoryDone(String summary);

  /// No description provided for @devSampleHistoryRefused.
  ///
  /// In en, this message translates to:
  /// **'There are workouts already. Sample data is only added to an empty log.'**
  String get devSampleHistoryRefused;

  /// No description provided for @templatesTitle.
  ///
  /// In en, this message translates to:
  /// **'Templates'**
  String get templatesTitle;

  /// No description provided for @templateNew.
  ///
  /// In en, this message translates to:
  /// **'New template'**
  String get templateNew;

  /// No description provided for @templateNewFolder.
  ///
  /// In en, this message translates to:
  /// **'New folder'**
  String get templateNewFolder;

  /// No description provided for @templateNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get templateNameLabel;

  /// No description provided for @templateDefaultName.
  ///
  /// In en, this message translates to:
  /// **'New template'**
  String get templateDefaultName;

  /// No description provided for @templateFolderNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Folder name'**
  String get templateFolderNameLabel;

  /// No description provided for @templateNoFolder.
  ///
  /// In en, this message translates to:
  /// **'No folder'**
  String get templateNoFolder;

  /// No description provided for @templateFolder.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get templateFolder;

  /// No description provided for @templateFolderOptions.
  ///
  /// In en, this message translates to:
  /// **'Options for folder {name}'**
  String templateFolderOptions(String name);

  /// No description provided for @templateOptionsFor.
  ///
  /// In en, this message translates to:
  /// **'Options for {name}'**
  String templateOptionsFor(String name);

  /// No description provided for @templateFolderRename.
  ///
  /// In en, this message translates to:
  /// **'Rename folder'**
  String get templateFolderRename;

  /// No description provided for @templateFolderDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete folder'**
  String get templateFolderDelete;

  /// No description provided for @templateFolderDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the folder {name}?'**
  String templateFolderDeleteTitle(String name);

  /// No description provided for @templateFolderDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'Its templates are kept. They move out of the folder.'**
  String get templateFolderDeleteMessage;

  /// No description provided for @templateFolderEmpty.
  ///
  /// In en, this message translates to:
  /// **'No templates in this folder yet.'**
  String get templateFolderEmpty;

  /// No description provided for @templateMoveToFolder.
  ///
  /// In en, this message translates to:
  /// **'Move to folder'**
  String get templateMoveToFolder;

  /// No description provided for @templateEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No templates yet'**
  String get templateEmptyTitle;

  /// No description provided for @templateEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Build one here, or save a workout as a template from its menu.'**
  String get templateEmptyMessage;

  /// No description provided for @templateExerciseCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No exercises} =1{1 exercise} other{{count} exercises}}'**
  String templateExerciseCount(int count);

  /// No description provided for @templateSetCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{no sets} =1{1 set} other{{count} sets}}'**
  String templateSetCount(int count);

  /// No description provided for @templateLastDone.
  ///
  /// In en, this message translates to:
  /// **'Last done {date}'**
  String templateLastDone(String date);

  /// No description provided for @templateTrainEmpty.
  ///
  /// In en, this message translates to:
  /// **'Save a workout as a template, or build one'**
  String get templateTrainEmpty;

  /// No description provided for @templateTrainAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get templateTrainAll;

  /// No description provided for @templateStartNamed.
  ///
  /// In en, this message translates to:
  /// **'Start {name}'**
  String templateStartNamed(String name);

  /// No description provided for @templateActiveTitle.
  ///
  /// In en, this message translates to:
  /// **'A workout is in progress'**
  String get templateActiveTitle;

  /// No description provided for @templateActiveMessage.
  ///
  /// In en, this message translates to:
  /// **'Only one workout runs at a time. Resume the one in progress and finish it first, then start {name}. Nothing is discarded.'**
  String templateActiveMessage(String name);

  /// No description provided for @templateOptions.
  ///
  /// In en, this message translates to:
  /// **'Template options'**
  String get templateOptions;

  /// No description provided for @templateRename.
  ///
  /// In en, this message translates to:
  /// **'Rename template'**
  String get templateRename;

  /// No description provided for @templateNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get templateNotes;

  /// No description provided for @templateNotesTitle.
  ///
  /// In en, this message translates to:
  /// **'Template notes'**
  String get templateNotesTitle;

  /// No description provided for @templateNotesEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add notes'**
  String get templateNotesEmpty;

  /// No description provided for @templateDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get templateDuplicate;

  /// No description provided for @templateCopyName.
  ///
  /// In en, this message translates to:
  /// **'{name} copy'**
  String templateCopyName(String name);

  /// No description provided for @templateDuplicated.
  ///
  /// In en, this message translates to:
  /// **'Template duplicated'**
  String get templateDuplicated;

  /// No description provided for @templateArchivedToast.
  ///
  /// In en, this message translates to:
  /// **'Template archived'**
  String get templateArchivedToast;

  /// No description provided for @templateUnarchivedToast.
  ///
  /// In en, this message translates to:
  /// **'Template restored'**
  String get templateUnarchivedToast;

  /// No description provided for @templateDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete template'**
  String get templateDelete;

  /// No description provided for @templateDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String templateDeleteTitle(String name);

  /// No description provided for @templateDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'Workouts you logged from it are kept as they are.'**
  String get templateDeleteMessage;

  /// No description provided for @templateDeleted.
  ///
  /// In en, this message translates to:
  /// **'Template deleted'**
  String get templateDeleted;

  /// No description provided for @templateNotFound.
  ///
  /// In en, this message translates to:
  /// **'This template no longer exists.'**
  String get templateNotFound;

  /// No description provided for @templateNoExercisesTitle.
  ///
  /// In en, this message translates to:
  /// **'Add the first exercise'**
  String get templateNoExercisesTitle;

  /// No description provided for @templateNoExercisesMessage.
  ///
  /// In en, this message translates to:
  /// **'Each one starts with three sets. Targets are optional: empty ones fill from last time.'**
  String get templateNoExercisesMessage;

  /// No description provided for @templateRestDefault.
  ///
  /// In en, this message translates to:
  /// **'default'**
  String get templateRestDefault;

  /// No description provided for @templateRestLine.
  ///
  /// In en, this message translates to:
  /// **'Rest {time}'**
  String templateRestLine(String time);

  /// No description provided for @templateRemoveExercise.
  ///
  /// In en, this message translates to:
  /// **'Remove from template'**
  String get templateRemoveExercise;

  /// No description provided for @templateRemoveExerciseTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String templateRemoveExerciseTitle(String name);

  /// No description provided for @templateRemoveExerciseMessage.
  ///
  /// In en, this message translates to:
  /// **'Its sets and targets in this template go too. Logged workouts are not changed.'**
  String get templateRemoveExerciseMessage;

  /// No description provided for @templateRemoveSet.
  ///
  /// In en, this message translates to:
  /// **'Remove set'**
  String get templateRemoveSet;

  /// No description provided for @templateClearTargets.
  ///
  /// In en, this message translates to:
  /// **'Clear targets'**
  String get templateClearTargets;

  /// No description provided for @templateSetButton.
  ///
  /// In en, this message translates to:
  /// **'Set {badge}, {type}. Change type'**
  String templateSetButton(String badge, String type);

  /// No description provided for @templateTargetSemantic.
  ///
  /// In en, this message translates to:
  /// **'Set {badge}, {field} target: {value}'**
  String templateTargetSemantic(String badge, String field, String value);

  /// No description provided for @templateSaveAs.
  ///
  /// In en, this message translates to:
  /// **'Save as template'**
  String get templateSaveAs;

  /// No description provided for @templateIncludeValues.
  ///
  /// In en, this message translates to:
  /// **'Use today\'s weights and reps as targets'**
  String get templateIncludeValues;

  /// No description provided for @templateIncludeValuesHelp.
  ///
  /// In en, this message translates to:
  /// **'Otherwise the sets start empty and fill from last time.'**
  String get templateIncludeValuesHelp;

  /// No description provided for @templateSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved as template'**
  String get templateSaved;

  /// No description provided for @templateOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get templateOpen;

  /// No description provided for @templateMachine.
  ///
  /// In en, this message translates to:
  /// **'Machine'**
  String get templateMachine;

  /// No description provided for @collectionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Collections'**
  String get collectionsTitle;

  /// No description provided for @collectionNew.
  ///
  /// In en, this message translates to:
  /// **'New collection'**
  String get collectionNew;

  /// No description provided for @collectionName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get collectionName;

  /// No description provided for @collectionNameHint.
  ///
  /// In en, this message translates to:
  /// **'Machines I usually use'**
  String get collectionNameHint;

  /// No description provided for @collectionCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No exercises} =1{1 exercise} other{{count} exercises}}'**
  String collectionCount(int count);

  /// No description provided for @collectionsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No collections yet'**
  String get collectionsEmptyTitle;

  /// No description provided for @collectionsEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Keep exercises you use together in one list, like the machines at your gym.'**
  String get collectionsEmptyMessage;

  /// No description provided for @collectionEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing in this collection yet'**
  String get collectionEmptyTitle;

  /// No description provided for @collectionEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Add the exercises you want to keep together.'**
  String get collectionEmptyMessage;

  /// No description provided for @collectionAddExercise.
  ///
  /// In en, this message translates to:
  /// **'Add exercise'**
  String get collectionAddExercise;

  /// No description provided for @collectionRename.
  ///
  /// In en, this message translates to:
  /// **'Rename collection'**
  String get collectionRename;

  /// No description provided for @collectionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete collection'**
  String get collectionDelete;

  /// No description provided for @collectionDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this collection?'**
  String get collectionDeleteTitle;

  /// No description provided for @collectionDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'Only the list goes. The exercises stay in your library.'**
  String get collectionDeleteMessage;

  /// No description provided for @collectionDeletedToast.
  ///
  /// In en, this message translates to:
  /// **'Collection deleted'**
  String get collectionDeletedToast;

  /// No description provided for @collectionRemovedToast.
  ///
  /// In en, this message translates to:
  /// **'Removed from the collection'**
  String get collectionRemovedToast;

  /// No description provided for @collectionMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get collectionMoveUp;

  /// No description provided for @collectionMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get collectionMoveDown;

  /// No description provided for @collectionRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from collection'**
  String get collectionRemove;

  /// No description provided for @collectionRowOptions.
  ///
  /// In en, this message translates to:
  /// **'Options for {name}'**
  String collectionRowOptions(String name);

  /// No description provided for @collectionNotFound.
  ///
  /// In en, this message translates to:
  /// **'This collection no longer exists.'**
  String get collectionNotFound;

  /// No description provided for @collectionAddTo.
  ///
  /// In en, this message translates to:
  /// **'Add to collection'**
  String get collectionAddTo;

  /// No description provided for @collectionNoneForExercise.
  ///
  /// In en, this message translates to:
  /// **'Not in any collection yet.'**
  String get collectionNoneForExercise;

  /// No description provided for @collectionPickerEmpty.
  ///
  /// In en, this message translates to:
  /// **'No collections yet. Make the first one here.'**
  String get collectionPickerEmpty;

  /// No description provided for @tagsTitle.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tagsTitle;

  /// No description provided for @tagAdd.
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get tagAdd;

  /// No description provided for @tagNew.
  ///
  /// In en, this message translates to:
  /// **'New tag'**
  String get tagNew;

  /// No description provided for @tagNewHint.
  ///
  /// In en, this message translates to:
  /// **'Home gym, rehab, warm-up'**
  String get tagNewHint;

  /// No description provided for @tagCreate.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get tagCreate;

  /// No description provided for @tagManage.
  ///
  /// In en, this message translates to:
  /// **'Manage tags'**
  String get tagManage;

  /// No description provided for @tagName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get tagName;

  /// No description provided for @tagCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No exercises} =1{1 exercise} other{{count} exercises}}'**
  String tagCount(int count);

  /// No description provided for @tagsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No tags yet'**
  String get tagsEmptyTitle;

  /// No description provided for @tagsEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Tag exercises from their page, then filter the library by tag.'**
  String get tagsEmptyMessage;

  /// No description provided for @tagSheetEmpty.
  ///
  /// In en, this message translates to:
  /// **'No tags yet. Type the first one below.'**
  String get tagSheetEmpty;

  /// No description provided for @tagRename.
  ///
  /// In en, this message translates to:
  /// **'Rename tag'**
  String get tagRename;

  /// No description provided for @tagDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete tag'**
  String get tagDelete;

  /// No description provided for @tagDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String tagDeleteTitle(String name);

  /// No description provided for @tagDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'It comes off every exercise. The exercises stay.'**
  String get tagDeleteMessage;

  /// No description provided for @tagDeletedToast.
  ///
  /// In en, this message translates to:
  /// **'Tag deleted'**
  String get tagDeletedToast;

  /// No description provided for @tagDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Another tag already has this name.'**
  String get tagDuplicate;

  /// No description provided for @librarySortLabel.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get librarySortLabel;

  /// No description provided for @librarySortTitle.
  ///
  /// In en, this message translates to:
  /// **'Sort exercises'**
  String get librarySortTitle;

  /// No description provided for @librarySortName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get librarySortName;

  /// No description provided for @librarySortRecent.
  ///
  /// In en, this message translates to:
  /// **'Recently used'**
  String get librarySortRecent;

  /// No description provided for @librarySortFrequent.
  ///
  /// In en, this message translates to:
  /// **'Most used'**
  String get librarySortFrequent;

  /// No description provided for @librarySortShortRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get librarySortShortRecent;

  /// No description provided for @librarySortSearchHelper.
  ///
  /// In en, this message translates to:
  /// **'While you search, the best matches come first.'**
  String get librarySortSearchHelper;

  /// No description provided for @noteNotebook.
  ///
  /// In en, this message translates to:
  /// **'Notebook'**
  String get noteNotebook;

  /// No description provided for @noteFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get noteFilterAll;

  /// No description provided for @noteFilterGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get noteFilterGeneral;

  /// No description provided for @noteFilterExercises.
  ///
  /// In en, this message translates to:
  /// **'Exercises'**
  String get noteFilterExercises;

  /// No description provided for @noteFilterMachines.
  ///
  /// In en, this message translates to:
  /// **'Machines'**
  String get noteFilterMachines;

  /// No description provided for @noteFilterWorkouts.
  ///
  /// In en, this message translates to:
  /// **'Workouts'**
  String get noteFilterWorkouts;

  /// No description provided for @noteNew.
  ///
  /// In en, this message translates to:
  /// **'New note'**
  String get noteNew;

  /// No description provided for @noteAdd.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get noteAdd;

  /// No description provided for @noteEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get noteEditTitle;

  /// No description provided for @noteBody.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get noteBody;

  /// No description provided for @noteBodyHint.
  ///
  /// In en, this message translates to:
  /// **'Seat on 4, grip just outside the rings'**
  String get noteBodyHint;

  /// No description provided for @notePin.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get notePin;

  /// No description provided for @notePinHelpLogging.
  ///
  /// In en, this message translates to:
  /// **'Pinned notes show while you log it.'**
  String get notePinHelpLogging;

  /// No description provided for @notePinHelpGeneral.
  ///
  /// In en, this message translates to:
  /// **'Pinned notes stay at the top.'**
  String get notePinHelpGeneral;

  /// No description provided for @notePinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get notePinned;

  /// No description provided for @noteDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete note'**
  String get noteDelete;

  /// No description provided for @noteDeletedToast.
  ///
  /// In en, this message translates to:
  /// **'Note deleted'**
  String get noteDeletedToast;

  /// No description provided for @noteSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get noteSectionTitle;

  /// No description provided for @noteEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No notes yet'**
  String get noteEmptyTitle;

  /// No description provided for @noteEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Write down settings, cues and anything else you want to remember.'**
  String get noteEmptyMessage;

  /// No description provided for @noteExercisesEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add notes to an exercise from its page.'**
  String get noteExercisesEmpty;

  /// No description provided for @noteMachinesEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add notes to a machine from its page in the library.'**
  String get noteMachinesEmpty;

  /// No description provided for @noteOpenLibrary.
  ///
  /// In en, this message translates to:
  /// **'Open the library'**
  String get noteOpenLibrary;

  /// No description provided for @noteOpenHistory.
  ///
  /// In en, this message translates to:
  /// **'Open history'**
  String get noteOpenHistory;

  /// No description provided for @noteWorkoutsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Notes you write on a finished workout show here.'**
  String get noteWorkoutsEmpty;

  /// No description provided for @noteExerciseEmpty.
  ///
  /// In en, this message translates to:
  /// **'Pinned notes show while you log this exercise.'**
  String get noteExerciseEmpty;

  /// No description provided for @noteMachineEmpty.
  ///
  /// In en, this message translates to:
  /// **'Pinned notes show while you log on this machine.'**
  String get noteMachineEmpty;

  /// No description provided for @bodySegment.
  ///
  /// In en, this message translates to:
  /// **'Body'**
  String get bodySegment;

  /// No description provided for @bodyMeasurementsTitle.
  ///
  /// In en, this message translates to:
  /// **'Measurements'**
  String get bodyMeasurementsTitle;

  /// No description provided for @bodyLog.
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get bodyLog;

  /// No description provided for @bodyLogType.
  ///
  /// In en, this message translates to:
  /// **'Log {name}'**
  String bodyLogType(String name);

  /// No description provided for @bodyLogTitle.
  ///
  /// In en, this message translates to:
  /// **'Log a measurement'**
  String get bodyLogTitle;

  /// No description provided for @bodyEditReadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit reading'**
  String get bodyEditReadingTitle;

  /// No description provided for @bodyFieldType.
  ///
  /// In en, this message translates to:
  /// **'Measurement'**
  String get bodyFieldType;

  /// No description provided for @bodyFieldValue.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get bodyFieldValue;

  /// No description provided for @bodyFieldDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get bodyFieldDate;

  /// No description provided for @bodyFieldNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get bodyFieldNote;

  /// No description provided for @bodyNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get bodyNoteHint;

  /// No description provided for @bodyNoValue.
  ///
  /// In en, this message translates to:
  /// **'—'**
  String get bodyNoValue;

  /// No description provided for @bodyNoValueLabel.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get bodyNoValueLabel;

  /// No description provided for @bodyNoReadings.
  ///
  /// In en, this message translates to:
  /// **'No readings yet'**
  String get bodyNoReadings;

  /// No description provided for @bodyNoChange.
  ///
  /// In en, this message translates to:
  /// **'No change'**
  String get bodyNoChange;

  /// No description provided for @bodyChangeSincePrevious.
  ///
  /// In en, this message translates to:
  /// **'{change} since the reading before'**
  String bodyChangeSincePrevious(String change);

  /// No description provided for @bodyRowSemantics.
  ///
  /// In en, this message translates to:
  /// **'{name}: {value}, {date}'**
  String bodyRowSemantics(String name, String value, String date);

  /// No description provided for @bodyRowSemanticsChange.
  ///
  /// In en, this message translates to:
  /// **'{name}: {value}, {change} since the reading before, {date}'**
  String bodyRowSemanticsChange(
    String name,
    String value,
    String change,
    String date,
  );

  /// No description provided for @bodyRowSemanticsEmpty.
  ///
  /// In en, this message translates to:
  /// **'{name}: no readings yet'**
  String bodyRowSemanticsEmpty(String name);

  /// No description provided for @bodyReadingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Readings'**
  String get bodyReadingsTitle;

  /// No description provided for @bodyReadingOptions.
  ///
  /// In en, this message translates to:
  /// **'edit or delete'**
  String get bodyReadingOptions;

  /// No description provided for @bodyReadingDeleted.
  ///
  /// In en, this message translates to:
  /// **'Reading deleted'**
  String get bodyReadingDeleted;

  /// No description provided for @bodyMeasurementEmpty.
  ///
  /// In en, this message translates to:
  /// **'No readings yet. Log one to start the line.'**
  String get bodyMeasurementEmpty;

  /// No description provided for @bodyMeasurementOnePoint.
  ///
  /// In en, this message translates to:
  /// **'One reading so far. The line starts with the next.'**
  String get bodyMeasurementOnePoint;

  /// No description provided for @bodyChartSemantics.
  ///
  /// In en, this message translates to:
  /// **'{name} over time: {count, plural, =1{1 reading} other{{count} readings}} from {first} to {last}. Latest {latest}.'**
  String bodyChartSemantics(
    String name,
    int count,
    String first,
    String last,
    String latest,
  );

  /// No description provided for @bodyTypeMissing.
  ///
  /// In en, this message translates to:
  /// **'This measurement type no longer exists.'**
  String get bodyTypeMissing;

  /// No description provided for @bodyTypeBodyWeight.
  ///
  /// In en, this message translates to:
  /// **'Body weight'**
  String get bodyTypeBodyWeight;

  /// No description provided for @bodyTypeBodyFat.
  ///
  /// In en, this message translates to:
  /// **'Body fat'**
  String get bodyTypeBodyFat;

  /// No description provided for @bodyTypeWaist.
  ///
  /// In en, this message translates to:
  /// **'Waist'**
  String get bodyTypeWaist;

  /// No description provided for @bodyTypeChest.
  ///
  /// In en, this message translates to:
  /// **'Chest'**
  String get bodyTypeChest;

  /// No description provided for @bodyTypeHips.
  ///
  /// In en, this message translates to:
  /// **'Hips'**
  String get bodyTypeHips;

  /// No description provided for @bodyTypeArms.
  ///
  /// In en, this message translates to:
  /// **'Arms'**
  String get bodyTypeArms;

  /// No description provided for @bodyTypeThighs.
  ///
  /// In en, this message translates to:
  /// **'Thighs'**
  String get bodyTypeThighs;

  /// No description provided for @bodyKindMass.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get bodyKindMass;

  /// No description provided for @bodyKindLength.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get bodyKindLength;

  /// No description provided for @bodyKindPercent.
  ///
  /// In en, this message translates to:
  /// **'Percent'**
  String get bodyKindPercent;

  /// No description provided for @bodyTypesTitle.
  ///
  /// In en, this message translates to:
  /// **'Measurement types'**
  String get bodyTypesTitle;

  /// No description provided for @bodyTypesHelp.
  ///
  /// In en, this message translates to:
  /// **'Archived types are hidden from Body. Their readings are kept.'**
  String get bodyTypesHelp;

  /// No description provided for @bodyTypeAdd.
  ///
  /// In en, this message translates to:
  /// **'Add type'**
  String get bodyTypeAdd;

  /// No description provided for @bodyTypeNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New measurement type'**
  String get bodyTypeNewTitle;

  /// No description provided for @bodyTypeRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get bodyTypeRename;

  /// No description provided for @bodyTypeRenameTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename type'**
  String get bodyTypeRenameTitle;

  /// No description provided for @bodyTypeNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get bodyTypeNameLabel;

  /// No description provided for @bodyTypeNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Give it a name.'**
  String get bodyTypeNameRequired;

  /// No description provided for @bodyTypeKindLabel.
  ///
  /// In en, this message translates to:
  /// **'Measures'**
  String get bodyTypeKindLabel;

  /// No description provided for @bodyTypeMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get bodyTypeMoveUp;

  /// No description provided for @bodyTypeMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get bodyTypeMoveDown;

  /// No description provided for @bodyTypeBuiltIn.
  ///
  /// In en, this message translates to:
  /// **'Built in'**
  String get bodyTypeBuiltIn;

  /// No description provided for @bodyTypeArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get bodyTypeArchived;

  /// No description provided for @bodyTypeDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String bodyTypeDeleteTitle(String name);

  /// No description provided for @bodyTypeDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'Only a type with no readings can be deleted.'**
  String get bodyTypeDeleteMessage;

  /// No description provided for @bodyTypeInUseTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} has readings'**
  String bodyTypeInUseTitle(String name);

  /// No description provided for @bodyTypeInUseMessage.
  ///
  /// In en, this message translates to:
  /// **'Archive it instead: it leaves Body and its readings are kept.'**
  String get bodyTypeInUseMessage;

  /// No description provided for @bodyLengthUnit.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get bodyLengthUnit;

  /// No description provided for @bodyLengthUnitHelp.
  ///
  /// In en, this message translates to:
  /// **'For body measurements such as waist and arms. Body weight follows the default unit.'**
  String get bodyLengthUnitHelp;

  /// No description provided for @bodyUnitCm.
  ///
  /// In en, this message translates to:
  /// **'cm'**
  String get bodyUnitCm;

  /// No description provided for @bodyUnitIn.
  ///
  /// In en, this message translates to:
  /// **'in'**
  String get bodyUnitIn;

  /// No description provided for @photoSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get photoSectionTitle;

  /// No description provided for @photoAll.
  ///
  /// In en, this message translates to:
  /// **'All photos'**
  String get photoAll;

  /// No description provided for @photoAdd.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get photoAdd;

  /// No description provided for @photoCompare.
  ///
  /// In en, this message translates to:
  /// **'Compare'**
  String get photoCompare;

  /// No description provided for @photoEmpty.
  ///
  /// In en, this message translates to:
  /// **'Progress photos stay on this phone and go into your backups.'**
  String get photoEmpty;

  /// No description provided for @photoSourceTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a photo'**
  String get photoSourceTitle;

  /// No description provided for @photoSourceCamera.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get photoSourceCamera;

  /// No description provided for @photoSourceGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get photoSourceGallery;

  /// No description provided for @photoAddFailed.
  ///
  /// In en, this message translates to:
  /// **'The photo couldn\'t be added.'**
  String get photoAddFailed;

  /// No description provided for @photoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Photos can\'t be stored on this device.'**
  String get photoUnavailable;

  /// No description provided for @photoMissing.
  ///
  /// In en, this message translates to:
  /// **'The photo file is missing'**
  String get photoMissing;

  /// No description provided for @photoSemantics.
  ///
  /// In en, this message translates to:
  /// **'Photo, {date}'**
  String photoSemantics(String date);

  /// No description provided for @photoSemanticsPose.
  ///
  /// In en, this message translates to:
  /// **'Photo, {date}, {pose}'**
  String photoSemanticsPose(String date, String pose);

  /// No description provided for @photoTitle.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get photoTitle;

  /// No description provided for @photoNotFound.
  ///
  /// In en, this message translates to:
  /// **'This photo was deleted.'**
  String get photoNotFound;

  /// No description provided for @photoPose.
  ///
  /// In en, this message translates to:
  /// **'Pose'**
  String get photoPose;

  /// No description provided for @photoPoseFront.
  ///
  /// In en, this message translates to:
  /// **'Front'**
  String get photoPoseFront;

  /// No description provided for @photoPoseSide.
  ///
  /// In en, this message translates to:
  /// **'Side'**
  String get photoPoseSide;

  /// No description provided for @photoPoseBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get photoPoseBack;

  /// No description provided for @photoPoseOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get photoPoseOther;

  /// No description provided for @photoNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get photoNote;

  /// No description provided for @photoNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Add a note'**
  String get photoNoteHint;

  /// No description provided for @photoDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete photo'**
  String get photoDelete;

  /// No description provided for @photoDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this photo?'**
  String get photoDeleteTitle;

  /// No description provided for @photoDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'It is removed from this phone. Backups made before keep it.'**
  String get photoDeleteMessage;

  /// No description provided for @photoDeleted.
  ///
  /// In en, this message translates to:
  /// **'Photo deleted'**
  String get photoDeleted;

  /// No description provided for @photoCompareTitle.
  ///
  /// In en, this message translates to:
  /// **'Compare'**
  String get photoCompareTitle;

  /// No description provided for @photoCompareNeedTwo.
  ///
  /// In en, this message translates to:
  /// **'Add at least two photos to compare them.'**
  String get photoCompareNeedTwo;

  /// No description provided for @photoCompareBefore.
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get photoCompareBefore;

  /// No description provided for @photoCompareAfter.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get photoCompareAfter;

  /// No description provided for @photoCompareSideBySide.
  ///
  /// In en, this message translates to:
  /// **'Side by side'**
  String get photoCompareSideBySide;

  /// No description provided for @photoCompareSlider.
  ///
  /// In en, this message translates to:
  /// **'Slider'**
  String get photoCompareSlider;

  /// No description provided for @photoWeeksApart.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 week apart} other{{count} weeks apart}}'**
  String photoWeeksApart(int count);

  /// No description provided for @photoDaysApart.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Same day} =1{1 day apart} other{{count} days apart}}'**
  String photoDaysApart(int count);

  /// No description provided for @photoDividerLabel.
  ///
  /// In en, this message translates to:
  /// **'Comparison divider'**
  String get photoDividerLabel;

  /// No description provided for @photoDividerValue.
  ///
  /// In en, this message translates to:
  /// **'{percent} before'**
  String photoDividerValue(String percent);

  /// No description provided for @checkinToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get checkinToday;

  /// No description provided for @checkinPrompt.
  ///
  /// In en, this message translates to:
  /// **'How do you feel today?'**
  String get checkinPrompt;

  /// No description provided for @checkinAction.
  ///
  /// In en, this message translates to:
  /// **'Check in'**
  String get checkinAction;

  /// No description provided for @checkinEditToday.
  ///
  /// In en, this message translates to:
  /// **'Edit today\'s check-in'**
  String get checkinEditToday;

  /// No description provided for @checkinTodaySemantics.
  ///
  /// In en, this message translates to:
  /// **'Today\'s check-in: {summary}. Edit'**
  String checkinTodaySemantics(String summary);

  /// No description provided for @checkinSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Check-in, {day}'**
  String checkinSheetTitle(String day);

  /// No description provided for @checkinSleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep'**
  String get checkinSleep;

  /// No description provided for @checkinSleepPadTitle.
  ///
  /// In en, this message translates to:
  /// **'Hours slept'**
  String get checkinSleepPadTitle;

  /// No description provided for @checkinHoursUnit.
  ///
  /// In en, this message translates to:
  /// **'h'**
  String get checkinHoursUnit;

  /// No description provided for @checkinHoursValue.
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String checkinHoursValue(String hours);

  /// No description provided for @checkinEnergy.
  ///
  /// In en, this message translates to:
  /// **'Energy'**
  String get checkinEnergy;

  /// No description provided for @checkinEnergyHelp.
  ///
  /// In en, this message translates to:
  /// **'From 1, drained, to 5, great.'**
  String get checkinEnergyHelp;

  /// No description provided for @checkinEnergy1.
  ///
  /// In en, this message translates to:
  /// **'Drained'**
  String get checkinEnergy1;

  /// No description provided for @checkinEnergy2.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get checkinEnergy2;

  /// No description provided for @checkinEnergy3.
  ///
  /// In en, this message translates to:
  /// **'Okay'**
  String get checkinEnergy3;

  /// No description provided for @checkinEnergy4.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get checkinEnergy4;

  /// No description provided for @checkinEnergy5.
  ///
  /// In en, this message translates to:
  /// **'Great'**
  String get checkinEnergy5;

  /// No description provided for @checkinEnergySemantics.
  ///
  /// In en, this message translates to:
  /// **'Energy {value} of 5, {label}'**
  String checkinEnergySemantics(int value, String label);

  /// No description provided for @checkinEnergyOutOf.
  ///
  /// In en, this message translates to:
  /// **'{value}/5'**
  String checkinEnergyOutOf(String value);

  /// No description provided for @checkinRestDay.
  ///
  /// In en, this message translates to:
  /// **'Rest day'**
  String get checkinRestDay;

  /// No description provided for @checkinRestDayHelp.
  ///
  /// In en, this message translates to:
  /// **'A day off training, planned or not.'**
  String get checkinRestDayHelp;

  /// No description provided for @checkinSoreness.
  ///
  /// In en, this message translates to:
  /// **'Soreness'**
  String get checkinSoreness;

  /// No description provided for @checkinSorenessHelp.
  ///
  /// In en, this message translates to:
  /// **'Tap a muscle to step through a little, sore and very sore.'**
  String get checkinSorenessHelp;

  /// No description provided for @checkinSoreMild.
  ///
  /// In en, this message translates to:
  /// **'a little'**
  String get checkinSoreMild;

  /// No description provided for @checkinSoreSore.
  ///
  /// In en, this message translates to:
  /// **'sore'**
  String get checkinSoreSore;

  /// No description provided for @checkinSoreVery.
  ///
  /// In en, this message translates to:
  /// **'very sore'**
  String get checkinSoreVery;

  /// No description provided for @checkinMuscleLevel.
  ///
  /// In en, this message translates to:
  /// **'{muscle}: {level}'**
  String checkinMuscleLevel(String muscle, String level);

  /// No description provided for @checkinNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get checkinNote;

  /// No description provided for @checkinSummarySlept.
  ///
  /// In en, this message translates to:
  /// **'Slept {time}'**
  String checkinSummarySlept(String time);

  /// No description provided for @checkinSummaryEnergy.
  ///
  /// In en, this message translates to:
  /// **'Energy {value}/5'**
  String checkinSummaryEnergy(int value);

  /// No description provided for @checkinSummarySore.
  ///
  /// In en, this message translates to:
  /// **'Sore: {muscles}'**
  String checkinSummarySore(String muscles);

  /// No description provided for @checkinRecoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Recovery'**
  String get checkinRecoveryTitle;

  /// No description provided for @checkinAll.
  ///
  /// In en, this message translates to:
  /// **'All check-ins'**
  String get checkinAll;

  /// No description provided for @checkinListTitle.
  ///
  /// In en, this message translates to:
  /// **'Check-ins'**
  String get checkinListTitle;

  /// No description provided for @checkinListEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No check-ins yet'**
  String get checkinListEmptyTitle;

  /// No description provided for @checkinListEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'A check-in takes a few seconds: sleep, energy and anything sore.'**
  String get checkinListEmptyMessage;

  /// No description provided for @checkinRecentEmpty.
  ///
  /// In en, this message translates to:
  /// **'No check-ins in the last two weeks.'**
  String get checkinRecentEmpty;

  /// No description provided for @checkinSleepAverage.
  ///
  /// In en, this message translates to:
  /// **'Sleep, 7-day average'**
  String get checkinSleepAverage;

  /// No description provided for @checkinEnergyAverage.
  ///
  /// In en, this message translates to:
  /// **'Energy, 7-day average'**
  String get checkinEnergyAverage;

  /// No description provided for @checkinSleepChartTitle.
  ///
  /// In en, this message translates to:
  /// **'Sleep, last 14 days'**
  String get checkinSleepChartTitle;

  /// No description provided for @checkinSleepChartSemantics.
  ///
  /// In en, this message translates to:
  /// **'Sleep over the last {days} days: {nights, plural, =0{no nights logged} =1{1 night logged} other{{nights} nights logged}}.'**
  String checkinSleepChartSemantics(int days, int nights);

  /// No description provided for @checkinNoSleep.
  ///
  /// In en, this message translates to:
  /// **'No sleep logged'**
  String get checkinNoSleep;

  /// No description provided for @reminderSection.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get reminderSection;

  /// No description provided for @reminderWorkout.
  ///
  /// In en, this message translates to:
  /// **'Workout reminder'**
  String get reminderWorkout;

  /// No description provided for @reminderWorkoutTimeTitle.
  ///
  /// In en, this message translates to:
  /// **'Workout reminder time'**
  String get reminderWorkoutTimeTitle;

  /// No description provided for @reminderCheckin.
  ///
  /// In en, this message translates to:
  /// **'Check-in reminder'**
  String get reminderCheckin;

  /// No description provided for @reminderCheckinTimeTitle.
  ///
  /// In en, this message translates to:
  /// **'Check-in reminder time'**
  String get reminderCheckinTimeTitle;

  /// No description provided for @reminderTimeSemantics.
  ///
  /// In en, this message translates to:
  /// **'Time, {time}'**
  String reminderTimeSemantics(String time);

  /// No description provided for @reminderHelp.
  ///
  /// In en, this message translates to:
  /// **'Skips days already done. Stops after two weeks without opening Setwise.'**
  String get reminderHelp;

  /// No description provided for @reminderDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off. Allow them in Android settings.'**
  String get reminderDenied;

  /// No description provided for @reminderChannel.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get reminderChannel;

  /// No description provided for @reminderWorkoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Training day'**
  String get reminderWorkoutTitle;

  /// No description provided for @reminderWorkoutBody.
  ///
  /// In en, this message translates to:
  /// **'Your log is ready.'**
  String get reminderWorkoutBody;

  /// No description provided for @reminderCheckinTitle.
  ///
  /// In en, this message translates to:
  /// **'Check-in'**
  String get reminderCheckinTitle;

  /// No description provided for @reminderCheckinBody.
  ///
  /// In en, this message translates to:
  /// **'How did you sleep?'**
  String get reminderCheckinBody;

  /// No description provided for @healthSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Health Connect'**
  String get healthSettingsTitle;

  /// No description provided for @healthSyncSwitch.
  ///
  /// In en, this message translates to:
  /// **'Sync with Health Connect'**
  String get healthSyncSwitch;

  /// No description provided for @healthSyncHelp.
  ///
  /// In en, this message translates to:
  /// **'Body weight both ways, steps read only.'**
  String get healthSyncHelp;

  /// No description provided for @healthSyncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get healthSyncNow;

  /// No description provided for @healthStatusSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get healthStatusSyncing;

  /// No description provided for @healthStatusNever.
  ///
  /// In en, this message translates to:
  /// **'Not synced yet'**
  String get healthStatusNever;

  /// No description provided for @healthStatusJustNow.
  ///
  /// In en, this message translates to:
  /// **'Synced just now'**
  String get healthStatusJustNow;

  /// No description provided for @healthStatusMinutes.
  ///
  /// In en, this message translates to:
  /// **'Synced {minutes} min ago'**
  String healthStatusMinutes(int minutes);

  /// No description provided for @healthStatusHours.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{Synced 1 hour ago} other{Synced {hours} hours ago}}'**
  String healthStatusHours(int hours);

  /// No description provided for @healthStatusDate.
  ///
  /// In en, this message translates to:
  /// **'Synced {date}'**
  String healthStatusDate(String date);

  /// No description provided for @healthProblemPermission.
  ///
  /// In en, this message translates to:
  /// **'Permission needed'**
  String get healthProblemPermission;

  /// No description provided for @healthProblemNotInstalled.
  ///
  /// In en, this message translates to:
  /// **'Health Connect isn\'t installed'**
  String get healthProblemNotInstalled;

  /// No description provided for @healthProblemNeedsUpdate.
  ///
  /// In en, this message translates to:
  /// **'Health Connect needs an update'**
  String get healthProblemNeedsUpdate;

  /// No description provided for @healthProblemUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Health Connect isn\'t available on this phone'**
  String get healthProblemUnsupported;

  /// No description provided for @healthProblemFailed.
  ///
  /// In en, this message translates to:
  /// **'Last sync failed'**
  String get healthProblemFailed;

  /// No description provided for @healthFixPermission.
  ///
  /// In en, this message translates to:
  /// **'Tap to allow access'**
  String get healthFixPermission;

  /// No description provided for @healthFixInstall.
  ///
  /// In en, this message translates to:
  /// **'Tap to get it from Google Play'**
  String get healthFixInstall;

  /// No description provided for @healthFixRetry.
  ///
  /// In en, this message translates to:
  /// **'Tap to try again'**
  String get healthFixRetry;

  /// No description provided for @healthPrivacyRow.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get healthPrivacyRow;

  /// No description provided for @healthEnabledToast.
  ///
  /// In en, this message translates to:
  /// **'Sync is on'**
  String get healthEnabledToast;

  /// No description provided for @healthDeniedToast.
  ///
  /// In en, this message translates to:
  /// **'Permission needed to sync'**
  String get healthDeniedToast;

  /// No description provided for @healthStillDenied.
  ///
  /// In en, this message translates to:
  /// **'Allow Setwise in Health Connect, App permissions'**
  String get healthStillDenied;

  /// No description provided for @healthDisabledToast.
  ///
  /// In en, this message translates to:
  /// **'Sync is off. Imported weights stay.'**
  String get healthDisabledToast;

  /// No description provided for @healthSyncedToast.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get healthSyncedToast;

  /// No description provided for @healthStepsTitle.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get healthStepsTitle;

  /// No description provided for @healthStepsToday.
  ///
  /// In en, this message translates to:
  /// **'steps today'**
  String get healthStepsToday;

  /// No description provided for @healthStepsAverage.
  ///
  /// In en, this message translates to:
  /// **'7-day average {steps}'**
  String healthStepsAverage(String steps);

  /// No description provided for @healthStepsCount.
  ///
  /// In en, this message translates to:
  /// **'{steps} steps'**
  String healthStepsCount(String steps);

  /// No description provided for @healthStepsChartSemantics.
  ///
  /// In en, this message translates to:
  /// **'Steps, last {days} days. Today {today}, 7-day average {average}.'**
  String healthStepsChartSemantics(int days, String today, String average);

  /// No description provided for @healthStepsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No steps in the last 30 days.'**
  String get healthStepsEmpty;

  /// No description provided for @healthStepsFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read steps.'**
  String get healthStepsFailed;

  /// No description provided for @healthOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get healthOpenSettings;

  /// No description provided for @healthPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Health Connect'**
  String get healthPrivacyTitle;

  /// No description provided for @healthPrivacyReadsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reads'**
  String get healthPrivacyReadsTitle;

  /// No description provided for @healthPrivacyReads.
  ///
  /// In en, this message translates to:
  /// **'Body weight and steps from the last 30 days. Weights from other apps are read-only here. Steps are never stored.'**
  String get healthPrivacyReads;

  /// No description provided for @healthPrivacyWritesTitle.
  ///
  /// In en, this message translates to:
  /// **'Writes'**
  String get healthPrivacyWritesTitle;

  /// No description provided for @healthPrivacyWrites.
  ///
  /// In en, this message translates to:
  /// **'Only the body weight you log in Setwise, with your edits and deletions.'**
  String get healthPrivacyWrites;

  /// No description provided for @healthPrivacyWhereTitle.
  ///
  /// In en, this message translates to:
  /// **'Stays on your phone'**
  String get healthPrivacyWhereTitle;

  /// No description provided for @healthPrivacyWhere.
  ///
  /// In en, this message translates to:
  /// **'Nothing leaves your phone. Setwise has no account and no server.'**
  String get healthPrivacyWhere;

  /// No description provided for @healthPrivacyRevokeTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn it off'**
  String get healthPrivacyRevokeTitle;

  /// No description provided for @healthPrivacyRevoke.
  ///
  /// In en, this message translates to:
  /// **'Switch off sync in Settings. To revoke access, open Health Connect, then App permissions, then Setwise.'**
  String get healthPrivacyRevoke;

  /// No description provided for @healthImportedLabel.
  ///
  /// In en, this message translates to:
  /// **'From Health Connect'**
  String get healthImportedLabel;

  /// No description provided for @healthImportedMessage.
  ///
  /// In en, this message translates to:
  /// **'Read-only. Change it in the app that recorded it.'**
  String get healthImportedMessage;

  /// No description provided for @healthImportedOrigin.
  ///
  /// In en, this message translates to:
  /// **'Recorded by {app}'**
  String healthImportedOrigin(String app);

  /// No description provided for @healthImportedSemantics.
  ///
  /// In en, this message translates to:
  /// **'from Health Connect, read-only'**
  String get healthImportedSemantics;

  /// No description provided for @homeWidgetInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get homeWidgetInProgress;

  /// No description provided for @homeWidgetLastWorkout.
  ///
  /// In en, this message translates to:
  /// **'Last workout'**
  String get homeWidgetLastWorkout;

  /// No description provided for @homeWidgetEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No workouts yet'**
  String get homeWidgetEmptyTitle;

  /// No description provided for @homeWidgetEmptyDetail.
  ///
  /// In en, this message translates to:
  /// **'Your last workout shows here.'**
  String get homeWidgetEmptyDetail;

  /// No description provided for @homeWidgetEmptySummary.
  ///
  /// In en, this message translates to:
  /// **'No workouts yet. Your last workout shows here.'**
  String get homeWidgetEmptySummary;

  /// No description provided for @homeWidgetSets.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 set} other{{count} sets}}'**
  String homeWidgetSets(int count);

  /// No description provided for @homeWidgetActiveSummary.
  ///
  /// In en, this message translates to:
  /// **'Workout in progress: {title}. Started at {time}, {sets}.'**
  String homeWidgetActiveSummary(String title, String time, String sets);

  /// No description provided for @homeWidgetLastSummary.
  ///
  /// In en, this message translates to:
  /// **'Last workout: {title}, {details}.'**
  String homeWidgetLastSummary(String title, String details);

  /// No description provided for @homeWidgetResumeDescription.
  ///
  /// In en, this message translates to:
  /// **'Resume the workout'**
  String get homeWidgetResumeDescription;

  /// No description provided for @homeWidgetStartDescription.
  ///
  /// In en, this message translates to:
  /// **'Start a workout'**
  String get homeWidgetStartDescription;

  /// No description provided for @homeWidgetSettingsSection.
  ///
  /// In en, this message translates to:
  /// **'Home screen'**
  String get homeWidgetSettingsSection;

  /// No description provided for @homeWidgetAdd.
  ///
  /// In en, this message translates to:
  /// **'Add the widget'**
  String get homeWidgetAdd;

  /// No description provided for @homeWidgetAddHelp.
  ///
  /// In en, this message translates to:
  /// **'Start a workout from your home screen.'**
  String get homeWidgetAddHelp;

  /// No description provided for @homeWidgetAddSteps.
  ///
  /// In en, this message translates to:
  /// **'Long-press your home screen, then tap Widgets.'**
  String get homeWidgetAddSteps;

  /// No description provided for @insightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Insights'**
  String get insightsTitle;

  /// No description provided for @insightAll.
  ///
  /// In en, this message translates to:
  /// **'All insights'**
  String get insightAll;

  /// No description provided for @insightWhy.
  ///
  /// In en, this message translates to:
  /// **'Why am I seeing this?'**
  String get insightWhy;

  /// No description provided for @insightDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get insightDismiss;

  /// No description provided for @insightRestore.
  ///
  /// In en, this message translates to:
  /// **'Show again'**
  String get insightRestore;

  /// No description provided for @insightDismissedToast.
  ///
  /// In en, this message translates to:
  /// **'Insight dismissed'**
  String get insightDismissedToast;

  /// No description provided for @insightShowDismissed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Show 1 dismissed} other{Show {count} dismissed}}'**
  String insightShowDismissed(int count);

  /// No description provided for @insightHideDismissed.
  ///
  /// In en, this message translates to:
  /// **'Hide dismissed'**
  String get insightHideDismissed;

  /// No description provided for @insightDismissedTitle.
  ///
  /// In en, this message translates to:
  /// **'Dismissed'**
  String get insightDismissedTitle;

  /// No description provided for @insightDismissedHelp.
  ///
  /// In en, this message translates to:
  /// **'A dismissed insight comes back by itself when the data behind it changes.'**
  String get insightDismissedHelp;

  /// No description provided for @insightEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing to point out right now'**
  String get insightEmptyTitle;

  /// No description provided for @insightEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Insights appear when your log shows a pattern, such as a lift that has levelled off. Each one shows the rule and the data behind it.'**
  String get insightEmptyMessage;

  /// No description provided for @insightOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Insights are off'**
  String get insightOffTitle;

  /// No description provided for @insightOffMessage.
  ///
  /// In en, this message translates to:
  /// **'They can be turned on in Settings, under Progress.'**
  String get insightOffMessage;

  /// No description provided for @insightOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get insightOpenSettings;

  /// No description provided for @insightRuleTitle.
  ///
  /// In en, this message translates to:
  /// **'The rule'**
  String get insightRuleTitle;

  /// No description provided for @insightDataTitle.
  ///
  /// In en, this message translates to:
  /// **'The data'**
  String get insightDataTitle;

  /// No description provided for @insightFootnote.
  ///
  /// In en, this message translates to:
  /// **'Worked out on this phone from your own log. Nothing is sent anywhere.'**
  String get insightFootnote;

  /// No description provided for @insightOpenProgress.
  ///
  /// In en, this message translates to:
  /// **'Open progress for {exercise}'**
  String insightOpenProgress(String exercise);

  /// No description provided for @insightAndMore.
  ///
  /// In en, this message translates to:
  /// **'{names} and {count} more'**
  String insightAndMore(String names, int count);

  /// No description provided for @insightWeekOf.
  ///
  /// In en, this message translates to:
  /// **'Week of {date}'**
  String insightWeekOf(String date);

  /// No description provided for @insightLastDays.
  ///
  /// In en, this message translates to:
  /// **'Last {days} days'**
  String insightLastDays(int days);

  /// No description provided for @insightDaysBefore.
  ///
  /// In en, this message translates to:
  /// **'The {days} days before'**
  String insightDaysBefore(int days);

  /// No description provided for @insightLastWeeks.
  ///
  /// In en, this message translates to:
  /// **'Last {weeks} weeks'**
  String insightLastWeeks(int weeks);

  /// No description provided for @insightWeeksBefore.
  ///
  /// In en, this message translates to:
  /// **'Best in the {weeks} weeks before'**
  String insightWeeksBefore(int weeks);

  /// No description provided for @insightAverage.
  ///
  /// In en, this message translates to:
  /// **'Average'**
  String get insightAverage;

  /// No description provided for @insightTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get insightTotal;

  /// No description provided for @insightRecordsTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 record this week} other{{count} records this week}}'**
  String insightRecordsTitle(int count);

  /// No description provided for @insightRecordsRule.
  ///
  /// In en, this message translates to:
  /// **'Shown when a set since {day} beats your earlier best for the same exercise on the same machine. The first workout on a machine sets the baseline, and warm-ups don\'t count.'**
  String insightRecordsRule(String day);

  /// No description provided for @insightPlateauTitle.
  ///
  /// In en, this message translates to:
  /// **'{exercise} has levelled off'**
  String insightPlateauTitle(String exercise);

  /// No description provided for @insightPlateauBody.
  ///
  /// In en, this message translates to:
  /// **'Best e1RM {value} for {weeks} weeks'**
  String insightPlateauBody(String value, int weeks);

  /// No description provided for @insightPlateauRule.
  ///
  /// In en, this message translates to:
  /// **'Shown when an exercise on one machine has at least {minRecent} workouts in the last {recentWeeks} weeks and at least {minTotal} counting the {baselineWeeks} weeks before, and its best e1RM in the last {recentWeeks} weeks is not above its best in the {baselineWeeks} weeks before. Warm-ups and loads set by pin position are left out.'**
  String insightPlateauRule(
    int minRecent,
    int recentWeeks,
    int minTotal,
    int baselineWeeks,
  );

  /// No description provided for @insightVolumeTitle.
  ///
  /// In en, this message translates to:
  /// **'Volume up {percent}'**
  String insightVolumeTitle(String percent);

  /// No description provided for @insightVolumeBody.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days against the {weeks}-week average'**
  String insightVolumeBody(int weeks);

  /// No description provided for @insightVolumeRule.
  ///
  /// In en, this message translates to:
  /// **'Shown when the last 7 days\' volume is at least {percent} above the average of the {weeks} weeks before, with workouts in at least {minWeeks} of those weeks. Volume is weight × reps of work sets; warm-ups and loads set by pin position are left out. Weeks are 7-day spans ending today, and the average includes weeks without workouts.'**
  String insightVolumeRule(String percent, int weeks, int minWeeks);

  /// No description provided for @insightSleepTitle.
  ///
  /// In en, this message translates to:
  /// **'Sleep {minutes} min below usual'**
  String insightSleepTitle(int minutes);

  /// No description provided for @insightSleepBody.
  ///
  /// In en, this message translates to:
  /// **'{average} a night over the last {days} days'**
  String insightSleepBody(String average, int days);

  /// No description provided for @insightSleepRule.
  ///
  /// In en, this message translates to:
  /// **'Shown when at least {minRecent} nights are logged in the last {recentDays} days and at least {minBaseline} in the {baselineDays} days before, and the recent average is at least {minDrop} min below the earlier one. Sleep comes from your check-ins.'**
  String insightSleepRule(
    int minRecent,
    int recentDays,
    int minBaseline,
    int baselineDays,
    int minDrop,
  );

  /// No description provided for @insightGapTitle.
  ///
  /// In en, this message translates to:
  /// **'{muscle}: no sets in {days} days'**
  String insightGapTitle(String muscle, int days);

  /// No description provided for @insightGapBody.
  ///
  /// In en, this message translates to:
  /// **'Trained in {trained} of the {weeks} weeks before'**
  String insightGapBody(int trained, int weeks);

  /// No description provided for @insightGapRule.
  ///
  /// In en, this message translates to:
  /// **'Shown when a muscle had sets in at least {minWeeks} of the {weeks} weeks before the last {days} days and none in those days. Only when at least {minWorkouts} workouts were logged in those days, so it stays quiet during a break. Primary muscles count a set fully, secondary ones half.'**
  String insightGapRule(int minWeeks, int weeks, int days, int minWorkouts);

  /// No description provided for @insightLastTrained.
  ///
  /// In en, this message translates to:
  /// **'Last trained'**
  String get insightLastTrained;

  /// No description provided for @insightRecentWorkouts.
  ///
  /// In en, this message translates to:
  /// **'Workouts in the last {days} days'**
  String insightRecentWorkouts(int days);

  /// No description provided for @insightBalancePushTitle.
  ///
  /// In en, this message translates to:
  /// **'More push than pull'**
  String get insightBalancePushTitle;

  /// No description provided for @insightBalancePullTitle.
  ///
  /// In en, this message translates to:
  /// **'More pull than push'**
  String get insightBalancePullTitle;

  /// No description provided for @insightBalanceBody.
  ///
  /// In en, this message translates to:
  /// **'{push} push and {pull} pull sets in {days} days'**
  String insightBalanceBody(String push, String pull, int days);

  /// No description provided for @insightBalanceRule.
  ///
  /// In en, this message translates to:
  /// **'Shown when, over the last {days} days, one side has at least {ratio} times the sets of the other and the two together have at least {minSets} sets. Push: {push}. Pull: {pull}. Primary muscles count a set fully, secondary ones half.'**
  String insightBalanceRule(
    int days,
    String ratio,
    int minSets,
    String push,
    String pull,
  );

  /// No description provided for @insightPush.
  ///
  /// In en, this message translates to:
  /// **'Push'**
  String get insightPush;

  /// No description provided for @insightPull.
  ///
  /// In en, this message translates to:
  /// **'Pull'**
  String get insightPull;

  /// No description provided for @insightAverageOfWeeks.
  ///
  /// In en, this message translates to:
  /// **'Average of the {weeks} weeks before'**
  String insightAverageOfWeeks(int weeks);

  /// No description provided for @progressV2ChangeFromPrevious.
  ///
  /// In en, this message translates to:
  /// **'{change} from the previous period'**
  String progressV2ChangeFromPrevious(String change);

  /// No description provided for @progressV2VsPeriod.
  ///
  /// In en, this message translates to:
  /// **'vs {period}'**
  String progressV2VsPeriod(String period);

  /// No description provided for @progressV2Minutes.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get progressV2Minutes;

  /// No description provided for @progressV2AboutFigures.
  ///
  /// In en, this message translates to:
  /// **'About these figures'**
  String get progressV2AboutFigures;

  /// No description provided for @progressV2Activity.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get progressV2Activity;

  /// No description provided for @progressV2WeekStreak.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{week in a row} other{weeks in a row}}'**
  String progressV2WeekStreak(int count);

  /// No description provided for @progressV2MusclesSemantics.
  ///
  /// In en, this message translates to:
  /// **'Body map of sets per muscle. Most sets: {muscles}.'**
  String progressV2MusclesSemantics(String muscles);

  /// No description provided for @progressV2SetsUnit.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{set} other{sets}}'**
  String progressV2SetsUnit(int count);

  /// No description provided for @progressV2RepsUnit.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{rep} other{reps}}'**
  String progressV2RepsUnit(int count);

  /// No description provided for @progressV2BestOn.
  ///
  /// In en, this message translates to:
  /// **'Best {metric} · {date}'**
  String progressV2BestOn(String metric, String date);

  /// No description provided for @progressV2Latest.
  ///
  /// In en, this message translates to:
  /// **'Latest {value} · {date}'**
  String progressV2Latest(String value, String date);

  /// No description provided for @progressV2AboutChart.
  ///
  /// In en, this message translates to:
  /// **'About this chart'**
  String get progressV2AboutChart;

  /// No description provided for @progressV2EnergySemantics.
  ///
  /// In en, this message translates to:
  /// **'Energy over the last {days} days, out of 5: {values}.'**
  String progressV2EnergySemantics(int days, String values);

  /// No description provided for @periodComparedWith.
  ///
  /// In en, this message translates to:
  /// **'Changes compared with {period}.'**
  String periodComparedWith(String period);

  /// No description provided for @statChangeSemantic.
  ///
  /// In en, this message translates to:
  /// **'{label}: {value}, {change} from the previous period.'**
  String statChangeSemantic(String label, String value, String change);

  /// No description provided for @consistencyHelp.
  ///
  /// In en, this message translates to:
  /// **'Weeks with at least one workout, over the 12 weeks up to the end of this period.'**
  String get consistencyHelp;

  /// No description provided for @musclesHelp.
  ///
  /// In en, this message translates to:
  /// **'Sets per muscle. A set counts fully for the muscles an exercise mainly works and half for the ones that assist.'**
  String get musclesHelp;

  /// No description provided for @musclesShare.
  ///
  /// In en, this message translates to:
  /// **'{share} of sets'**
  String musclesShare(String share);

  /// No description provided for @mostImprovedHelp.
  ///
  /// In en, this message translates to:
  /// **'Change in best e1RM from the first to the last workout of this period, on the same machine.'**
  String get mostImprovedHelp;

  /// No description provided for @mostImprovedNone.
  ///
  /// In en, this message translates to:
  /// **'Needs at least two workouts of the same exercise on the same machine in this period.'**
  String get mostImprovedNone;

  /// No description provided for @recordsEmptyHelp.
  ///
  /// In en, this message translates to:
  /// **'A record is a set or workout that beats everything before it on the same exercise and machine.'**
  String get recordsEmptyHelp;

  /// No description provided for @progressBestOn.
  ///
  /// In en, this message translates to:
  /// **'Best {value}, {date}'**
  String progressBestOn(String value, String date);

  /// No description provided for @bestSetsHelp.
  ///
  /// In en, this message translates to:
  /// **'The heaviest weight you\'ve lifted for each number of reps.'**
  String get bestSetsHelp;

  /// No description provided for @progressRingSemantics.
  ///
  /// In en, this message translates to:
  /// **'Sets by body region: {summary}.'**
  String progressRingSemantics(String summary);

  /// No description provided for @workoutV2Done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get workoutV2Done;

  /// No description provided for @workoutV2NotDone.
  ///
  /// In en, this message translates to:
  /// **'Not done'**
  String get workoutV2NotDone;

  /// No description provided for @workoutV2NextExercise.
  ///
  /// In en, this message translates to:
  /// **'Next exercise'**
  String get workoutV2NextExercise;

  /// No description provided for @workoutV2PreviousExercise.
  ///
  /// In en, this message translates to:
  /// **'Previous exercise'**
  String get workoutV2PreviousExercise;

  /// No description provided for @workoutV2FinishWorkout.
  ///
  /// In en, this message translates to:
  /// **'Finish workout'**
  String get workoutV2FinishWorkout;

  /// No description provided for @workoutV2Position.
  ///
  /// In en, this message translates to:
  /// **'Exercise {index} of {count}'**
  String workoutV2Position(int index, int count);

  /// No description provided for @workoutV2SetNumber.
  ///
  /// In en, this message translates to:
  /// **'Set {number}'**
  String workoutV2SetNumber(String number);

  /// No description provided for @workoutV2UseLast.
  ///
  /// In en, this message translates to:
  /// **'Use last time, {value}'**
  String workoutV2UseLast(String value);

  /// No description provided for @workoutV2Weight.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get workoutV2Weight;

  /// No description provided for @workoutV2Distance.
  ///
  /// In en, this message translates to:
  /// **'Distance'**
  String get workoutV2Distance;

  /// No description provided for @workoutV2BodyMap.
  ///
  /// In en, this message translates to:
  /// **'Muscles worked'**
  String get workoutV2BodyMap;

  /// No description provided for @workoutV2NewRecord.
  ///
  /// In en, this message translates to:
  /// **'New record'**
  String get workoutV2NewRecord;

  /// No description provided for @workoutV2Exercises.
  ///
  /// In en, this message translates to:
  /// **'Exercises'**
  String get workoutV2Exercises;

  /// No description provided for @workoutV2SetsDone.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} sets done'**
  String workoutV2SetsDone(int done, int total);

  /// No description provided for @workoutV2Reorder.
  ///
  /// In en, this message translates to:
  /// **'Drag to reorder'**
  String get workoutV2Reorder;

  /// No description provided for @libraryV2ThumbLabel.
  ///
  /// In en, this message translates to:
  /// **'{muscles} · {equipment}'**
  String libraryV2ThumbLabel(String muscles, String equipment);

  /// No description provided for @libraryV2TapMuscles.
  ///
  /// In en, this message translates to:
  /// **'Tap muscles to filter'**
  String get libraryV2TapMuscles;

  /// No description provided for @libraryV2ShowResults.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No matches} =1{Show 1 exercise} other{Show {count} exercises}}'**
  String libraryV2ShowResults(int count);

  /// No description provided for @libraryV2Last.
  ///
  /// In en, this message translates to:
  /// **'Last'**
  String get libraryV2Last;

  /// No description provided for @libraryV2Best.
  ///
  /// In en, this message translates to:
  /// **'Best'**
  String get libraryV2Best;

  /// No description provided for @libraryV2AddToWorkout.
  ///
  /// In en, this message translates to:
  /// **'Add to workout'**
  String get libraryV2AddToWorkout;

  /// No description provided for @libraryV2AddedToWorkout.
  ///
  /// In en, this message translates to:
  /// **'Added to your workout'**
  String get libraryV2AddedToWorkout;

  /// No description provided for @libraryV2OpenWorkout.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get libraryV2OpenWorkout;

  /// No description provided for @libraryV2Steps.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 step} other{{count} steps}}'**
  String libraryV2Steps(int count);

  /// No description provided for @libraryV2MoreDetails.
  ///
  /// In en, this message translates to:
  /// **'More details'**
  String get libraryV2MoreDetails;

  /// No description provided for @libraryV2PickerAdd.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Add 1 exercise} other{Add {count} exercises}}'**
  String libraryV2PickerAdd(int count);

  /// No description provided for @libraryV2FormMusclesHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the figure to mark muscles'**
  String get libraryV2FormMusclesHint;

  /// No description provided for @libraryV2NoMuscles.
  ///
  /// In en, this message translates to:
  /// **'No muscles marked'**
  String get libraryV2NoMuscles;

  /// No description provided for @homeV2ThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get homeV2ThisWeek;

  /// No description provided for @homeV2LastWeek.
  ///
  /// In en, this message translates to:
  /// **'Last week'**
  String get homeV2LastWeek;

  /// No description provided for @homeV2WeekSemantics.
  ///
  /// In en, this message translates to:
  /// **'This week, {count, plural, =0{no workouts} =1{1 workout} other{{count} workouts}}. Open history'**
  String homeV2WeekSemantics(int count);

  /// No description provided for @homeV2WorkoutsWord.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{workout} other{workouts}}'**
  String homeV2WorkoutsWord(int count);

  /// No description provided for @homeV2WorkoutsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No workouts} =1{1 workout} other{{count} workouts}}'**
  String homeV2WorkoutsCount(int count);

  /// No description provided for @homeV2SetsWord.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{set} other{sets}}'**
  String homeV2SetsWord(int count);

  /// No description provided for @homeV2ExercisesWord.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{exercise} other{exercises}}'**
  String homeV2ExercisesWord(int count);

  /// No description provided for @homeV2Trained.
  ///
  /// In en, this message translates to:
  /// **'trained'**
  String get homeV2Trained;

  /// No description provided for @homeV2SleepLess.
  ///
  /// In en, this message translates to:
  /// **'Less sleep'**
  String get homeV2SleepLess;

  /// No description provided for @homeV2SleepMore.
  ///
  /// In en, this message translates to:
  /// **'More sleep'**
  String get homeV2SleepMore;

  /// No description provided for @homeV2CheckinMore.
  ///
  /// In en, this message translates to:
  /// **'Soreness, rest day and note'**
  String get homeV2CheckinMore;

  /// No description provided for @homeV2PreviousMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get homeV2PreviousMonth;

  /// No description provided for @homeV2NextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get homeV2NextMonth;

  /// No description provided for @homeV2UnitMin.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get homeV2UnitMin;

  /// No description provided for @homeV2UnitTonnes.
  ///
  /// In en, this message translates to:
  /// **'t'**
  String get homeV2UnitTonnes;

  /// No description provided for @homeV2TemplateBuild.
  ///
  /// In en, this message translates to:
  /// **'Build a template'**
  String get homeV2TemplateBuild;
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
