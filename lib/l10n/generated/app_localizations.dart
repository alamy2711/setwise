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
