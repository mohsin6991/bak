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
/// import 'l10n/app_localizations.dart';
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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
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

  /// No description provided for @hello_world.
  ///
  /// In en, this message translates to:
  /// **'Hi! You set up intl!'**
  String get hello_world;

  /// No description provided for @brand.
  ///
  /// In en, this message translates to:
  /// **'BAK'**
  String get brand;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Choose when your apps get your attention.'**
  String get tagline;

  /// No description provided for @intro.
  ///
  /// In en, this message translates to:
  /// **'Less mindless scrolling. More time for what matters.'**
  String get intro;

  /// No description provided for @begin.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get begin;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @focus.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get focus;

  /// No description provided for @limits.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get limits;

  /// No description provided for @progress.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get progress;

  /// No description provided for @greeting.
  ///
  /// In en, this message translates to:
  /// **'Welcome back.'**
  String get greeting;

  /// No description provided for @encourage.
  ///
  /// In en, this message translates to:
  /// **'Ready for a little focus?'**
  String get encourage;

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Start focus'**
  String get start;

  /// No description provided for @pomodoroTitle.
  ///
  /// In en, this message translates to:
  /// **'Pomodoro'**
  String get pomodoroTitle;

  /// No description provided for @pomodoroTimer.
  ///
  /// In en, this message translates to:
  /// **'Single timer'**
  String get pomodoroTimer;

  /// No description provided for @pomodoroExplain.
  ///
  /// In en, this message translates to:
  /// **'Switch automatically between focus and breaks. The last round ends without an extra break.'**
  String get pomodoroExplain;

  /// No description provided for @pomodoroInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter 1 to 45 minutes per round.'**
  String get pomodoroInvalid;

  /// No description provided for @pomodoroBreakLength.
  ///
  /// In en, this message translates to:
  /// **'Break length'**
  String get pomodoroBreakLength;

  /// No description provided for @pomodoroRoundCount.
  ///
  /// In en, this message translates to:
  /// **'Focus rounds'**
  String get pomodoroRoundCount;

  /// No description provided for @pomodoroMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min break'**
  String pomodoroMinutes(int count);

  /// No description provided for @pomodoroRounds.
  ///
  /// In en, this message translates to:
  /// **'{count} rounds'**
  String pomodoroRounds(int count);

  /// No description provided for @pomodoroRound.
  ///
  /// In en, this message translates to:
  /// **'Round {current} of {total}'**
  String pomodoroRound(int current, int total);

  /// No description provided for @pomodoroWork.
  ///
  /// In en, this message translates to:
  /// **'Focus time'**
  String get pomodoroWork;

  /// No description provided for @pomodoroRest.
  ///
  /// In en, this message translates to:
  /// **'Break time'**
  String get pomodoroRest;

  /// No description provided for @pomodoroRestApps.
  ///
  /// In en, this message translates to:
  /// **'Focus blocking takes a break too. Your other rules still apply.'**
  String get pomodoroRestApps;

  /// No description provided for @mode.
  ///
  /// In en, this message translates to:
  /// **'Timer only. Your saved block rules still apply.'**
  String get mode;

  /// No description provided for @appListsTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved app lists'**
  String get appListsTitle;

  /// No description provided for @appListNew.
  ///
  /// In en, this message translates to:
  /// **'New app list'**
  String get appListNew;

  /// No description provided for @appListEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit app list'**
  String get appListEdit;

  /// No description provided for @appListName.
  ///
  /// In en, this message translates to:
  /// **'List name'**
  String get appListName;

  /// No description provided for @appListNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name for your list.'**
  String get appListNameRequired;

  /// No description provided for @appListNameUsed.
  ///
  /// In en, this message translates to:
  /// **'Use a different name. That one is already taken.'**
  String get appListNameUsed;

  /// No description provided for @appListChooseApps.
  ///
  /// In en, this message translates to:
  /// **'Choose apps for the list'**
  String get appListChooseApps;

  /// No description provided for @appListSave.
  ///
  /// In en, this message translates to:
  /// **'Save app list'**
  String get appListSave;

  /// No description provided for @appListDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete list'**
  String get appListDelete;

  /// No description provided for @appListDeleteNamed.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}'**
  String appListDeleteNamed(String name);

  /// No description provided for @appListDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String appListDeleteTitle(String name);

  /// No description provided for @appListNoChanges.
  ///
  /// In en, this message translates to:
  /// **'Editing or deleting a list won’t change rules or sessions already set up.'**
  String get appListNoChanges;

  /// No description provided for @appListEmpty.
  ///
  /// In en, this message translates to:
  /// **'No lists yet. Make one to reuse the same apps in Focus or Block.'**
  String get appListEmpty;

  /// No description provided for @appListLimit.
  ///
  /// In en, this message translates to:
  /// **'You can save up to {count} lists.'**
  String appListLimit(int count);

  /// No description provided for @appListCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 app} other{{count} apps}}'**
  String appListCount(int count);

  /// No description provided for @appListUse.
  ///
  /// In en, this message translates to:
  /// **'Use a saved app list'**
  String get appListUse;

  /// No description provided for @appListAvailable.
  ///
  /// In en, this message translates to:
  /// **'{available} of {total} apps available'**
  String appListAvailable(int available, int total);

  /// No description provided for @appListReplacesDraft.
  ///
  /// In en, this message translates to:
  /// **'Using a list replaces the apps selected here.'**
  String get appListReplacesDraft;

  /// No description provided for @appListWriteError.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t update your saved app lists. Please try again.'**
  String get appListWriteError;

  /// No description provided for @focusBlockPick.
  ///
  /// In en, this message translates to:
  /// **'Choose apps to block'**
  String get focusBlockPick;

  /// No description provided for @focusBlockDone.
  ///
  /// In en, this message translates to:
  /// **'Use selected apps'**
  String get focusBlockDone;

  /// No description provided for @focusBlockConsent.
  ///
  /// In en, this message translates to:
  /// **'Android Accessibility lets BAK notice when a chosen app opens and return you to Home. BAK does not read screen text or send this information off your device.'**
  String get focusBlockConsent;

  /// No description provided for @focusBlockSelected.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 app selected for this session.} other{{count} apps selected for this session.}}'**
  String focusBlockSelected(int count);

  /// No description provided for @focusBlockOn.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Focus blocking is on for 1 app.} other{Focus blocking is on for {count} apps.}}'**
  String focusBlockOn(int count);

  /// No description provided for @focusBlockPaused.
  ///
  /// In en, this message translates to:
  /// **'Focus blocking is paused. Your other rules still apply.'**
  String get focusBlockPaused;

  /// No description provided for @focusBlockPermission.
  ///
  /// In en, this message translates to:
  /// **'The timer is running, but app blocking needs Android Accessibility.'**
  String get focusBlockPermission;

  /// No description provided for @focusBlockMissing.
  ///
  /// In en, this message translates to:
  /// **'One or more selected apps are no longer available. Only available apps can be blocked.'**
  String get focusBlockMissing;

  /// No description provided for @focusBlockError.
  ///
  /// In en, this message translates to:
  /// **'BAK couldn’t confirm app blocking. Your timer still works.'**
  String get focusBlockError;

  /// No description provided for @focusBlockChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking focus blocking…'**
  String get focusBlockChecking;

  /// No description provided for @focusBlockCleanup.
  ///
  /// In en, this message translates to:
  /// **'BAK couldn’t confirm the focus block ended. You can turn off BAK in Android Accessibility if needed.'**
  String get focusBlockCleanup;

  /// No description provided for @length.
  ///
  /// In en, this message translates to:
  /// **'Duration in minutes'**
  String get length;

  /// No description provided for @invalid.
  ///
  /// In en, this message translates to:
  /// **'Choose 1 to 180 whole minutes.'**
  String get invalid;

  /// No description provided for @intent.
  ///
  /// In en, this message translates to:
  /// **'Session intention (optional)'**
  String get intent;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// No description provided for @end.
  ///
  /// In en, this message translates to:
  /// **'End session'**
  String get end;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'End this session early?'**
  String get confirm;

  /// No description provided for @keep.
  ///
  /// In en, this message translates to:
  /// **'Keep session'**
  String get keep;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'Session history'**
  String get history;

  /// No description provided for @empty.
  ///
  /// In en, this message translates to:
  /// **'Your first session will appear here.'**
  String get empty;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Session complete'**
  String get done;

  /// No description provided for @early.
  ///
  /// In en, this message translates to:
  /// **'Ended early'**
  String get early;

  /// No description provided for @another.
  ///
  /// In en, this message translates to:
  /// **'Start another session'**
  String get another;

  /// No description provided for @reflect.
  ///
  /// In en, this message translates to:
  /// **'What would you like to take into the rest of your day?'**
  String get reflect;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'BAK couldn’t access your local sessions. Check available storage and try again.'**
  String get error;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Completed focus minutes today'**
  String get today;

  /// No description provided for @nodata.
  ///
  /// In en, this message translates to:
  /// **'No completed sessions today.'**
  String get nodata;

  /// No description provided for @left.
  ///
  /// In en, this message translates to:
  /// **'Time remaining'**
  String get left;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Delete local data'**
  String get clear;

  /// No description provided for @clearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete your sessions and reset BAK?'**
  String get clearConfirm;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @retention.
  ///
  /// In en, this message translates to:
  /// **'Sessions stay in app storage until you delete them.'**
  String get retention;

  /// No description provided for @mins.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get mins;

  /// No description provided for @actual.
  ///
  /// In en, this message translates to:
  /// **'Recorded focus time'**
  String get actual;

  /// No description provided for @reader.
  ///
  /// In en, this message translates to:
  /// **'BAK’s brain companion reading in a meadow'**
  String get reader;

  /// No description provided for @sessions.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get sessions;

  /// No description provided for @recorded.
  ///
  /// In en, this message translates to:
  /// **'Logged'**
  String get recorded;

  /// No description provided for @timerMode.
  ///
  /// In en, this message translates to:
  /// **'Timer'**
  String get timerMode;

  /// No description provided for @ready.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get ready;

  /// No description provided for @inUse.
  ///
  /// In en, this message translates to:
  /// **'In use'**
  String get inUse;

  /// No description provided for @usageTitle.
  ///
  /// In en, this message translates to:
  /// **'Android usage access'**
  String get usageTitle;

  /// No description provided for @usageExplain.
  ///
  /// In en, this message translates to:
  /// **'To count apps Android recorded entering the foreground in the past hour, BAK reads usage events on this device. App names are neither saved nor sent. You can skip this and still use Focus.'**
  String get usageExplain;

  /// No description provided for @usageRequired.
  ///
  /// In en, this message translates to:
  /// **'Usage access is off.'**
  String get usageRequired;

  /// No description provided for @usageGranted.
  ///
  /// In en, this message translates to:
  /// **'Usage access is on.'**
  String get usageGranted;

  /// No description provided for @usageMissing.
  ///
  /// In en, this message translates to:
  /// **'No foreground activity reported for this hour yet.'**
  String get usageMissing;

  /// No description provided for @usageCount.
  ///
  /// In en, this message translates to:
  /// **'Distinct apps recorded in the past hour'**
  String get usageCount;

  /// No description provided for @usageSettings.
  ///
  /// In en, this message translates to:
  /// **'Open usage access settings'**
  String get usageSettings;

  /// No description provided for @usageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Usage information is temporarily unavailable.'**
  String get usageUnavailable;

  /// No description provided for @usageUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This usage report is available on Android.'**
  String get usageUnsupported;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @manageRules.
  ///
  /// In en, this message translates to:
  /// **'Manage app rules'**
  String get manageRules;

  /// No description provided for @noRule.
  ///
  /// In en, this message translates to:
  /// **'No restriction configured'**
  String get noRule;

  /// No description provided for @ruleUnsupported.
  ///
  /// In en, this message translates to:
  /// **'App restrictions are unavailable on this platform.'**
  String get ruleUnsupported;

  /// No description provided for @ruleError.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t check the opening reminder.'**
  String get ruleError;

  /// No description provided for @checking.
  ///
  /// In en, this message translates to:
  /// **'Checking rule…'**
  String get checking;

  /// No description provided for @onBreak.
  ///
  /// In en, this message translates to:
  /// **'Break until'**
  String get onBreak;

  /// No description provided for @armed.
  ///
  /// In en, this message translates to:
  /// **'Opening reminder configured until'**
  String get armed;

  /// No description provided for @disconnected.
  ///
  /// In en, this message translates to:
  /// **'Service off · rule ends'**
  String get disconnected;

  /// No description provided for @ruleExplain.
  ///
  /// In en, this message translates to:
  /// **'With your permission, BAK uses Android Accessibility to notice window changes from your chosen app and return you to the launcher when it opens. BAK does not read screen text or send events off this device. You can end the rule or disable the service at any time. After a break, the reminder applies on the next opening.'**
  String get ruleExplain;

  /// No description provided for @consentRule.
  ///
  /// In en, this message translates to:
  /// **'I agree · open accessibility settings'**
  String get consentRule;

  /// No description provided for @pickApp.
  ///
  /// In en, this message translates to:
  /// **'Choose an app'**
  String get pickApp;

  /// No description provided for @noApps.
  ///
  /// In en, this message translates to:
  /// **'No eligible launcher apps found.'**
  String get noApps;

  /// No description provided for @restrictNow.
  ///
  /// In en, this message translates to:
  /// **'Restrict now · 15 minutes'**
  String get restrictNow;

  /// No description provided for @breakChoose.
  ///
  /// In en, this message translates to:
  /// **'Take a timed break'**
  String get breakChoose;

  /// No description provided for @breakStopTitle.
  ///
  /// In en, this message translates to:
  /// **'Pause before you open'**
  String get breakStopTitle;

  /// No description provided for @breakStopTarget.
  ///
  /// In en, this message translates to:
  /// **'Your rule still applies to {apps}. Do you need a short exception?'**
  String breakStopTarget(String apps);

  /// No description provided for @breakStopGeneric.
  ///
  /// In en, this message translates to:
  /// **'Your restriction is still in place. Do you need a short exception?'**
  String get breakStopGeneric;

  /// No description provided for @breakContinue.
  ///
  /// In en, this message translates to:
  /// **'Consider a break'**
  String get breakContinue;

  /// No description provided for @breakPickTime.
  ///
  /// In en, this message translates to:
  /// **'How much time would help?'**
  String get breakPickTime;

  /// No description provided for @breakTimeExplain.
  ///
  /// In en, this message translates to:
  /// **'Pause this rule for its apps. Other rules still apply.'**
  String get breakTimeExplain;

  /// No description provided for @breakStayFocused.
  ///
  /// In en, this message translates to:
  /// **'Keep my rule on'**
  String get breakStayFocused;

  /// No description provided for @breakTimeSingle.
  ///
  /// In en, this message translates to:
  /// **'Allow this app only. Other apps stay blocked, and timed rules still end as scheduled.'**
  String get breakTimeSingle;

  /// No description provided for @breakGranted.
  ///
  /// In en, this message translates to:
  /// **'Temporary access is on. Reopen the app when you’re ready.'**
  String get breakGranted;

  /// No description provided for @ruleShowPause.
  ///
  /// In en, this message translates to:
  /// **'Open BAK when a rule kicks in'**
  String get ruleShowPause;

  /// No description provided for @ruleShowPauseExplain.
  ///
  /// In en, this message translates to:
  /// **'When Android Accessibility detects a selected app opening, BAK tries to show a pause after returning you home. Off keeps the return-to-home reminder only.'**
  String get ruleShowPauseExplain;

  /// No description provided for @breakDuration.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{1 minute} other{{minutes} minutes}}'**
  String breakDuration(int minutes);

  /// No description provided for @endRule.
  ///
  /// In en, this message translates to:
  /// **'End restriction'**
  String get endRule;

  /// No description provided for @lastRedirect.
  ///
  /// In en, this message translates to:
  /// **'Last return to Home requested at'**
  String get lastRedirect;

  /// No description provided for @brainReader.
  ///
  /// In en, this message translates to:
  /// **'A cartoon brain that rots the more you doomscroll'**
  String get brainReader;

  /// No description provided for @brainSharp.
  ///
  /// In en, this message translates to:
  /// **'Your brain is sharp today'**
  String get brainSharp;

  /// No description provided for @brainOkay.
  ///
  /// In en, this message translates to:
  /// **'Holding steady'**
  String get brainOkay;

  /// No description provided for @brainFoggy.
  ///
  /// In en, this message translates to:
  /// **'Getting foggy'**
  String get brainFoggy;

  /// No description provided for @brainRotted.
  ///
  /// In en, this message translates to:
  /// **'Brainrot is winning'**
  String get brainRotted;

  /// No description provided for @brainNeedsUsage.
  ///
  /// In en, this message translates to:
  /// **'Turn on usage access so BAK can watch your brainrot time.'**
  String get brainNeedsUsage;

  /// No description provided for @brainFedMinutes.
  ///
  /// In en, this message translates to:
  /// **'You fed the brainrot {minutes} min today.'**
  String brainFedMinutes(int minutes);

  /// No description provided for @brainHealedMinutes.
  ///
  /// In en, this message translates to:
  /// **'Focus healed it {minutes} min today.'**
  String brainHealedMinutes(int minutes);

  /// No description provided for @brainBudget.
  ///
  /// In en, this message translates to:
  /// **'{used} / {budget} min of brainrot today'**
  String brainBudget(int used, int budget);

  /// No description provided for @brainStreak.
  ///
  /// In en, this message translates to:
  /// **'{days,plural, =1{1-day healthy streak} other{{days}-day healthy streak}}'**
  String brainStreak(int days);

  /// No description provided for @brainTrend.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get brainTrend;

  /// No description provided for @budgetTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily brainrot budget'**
  String get budgetTitle;

  /// No description provided for @budgetExplain.
  ///
  /// In en, this message translates to:
  /// **'Stay under this to keep your streak alive.'**
  String get budgetExplain;

  /// No description provided for @budgetValue.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String budgetValue(int minutes);

  /// No description provided for @brainAlertTitle.
  ///
  /// In en, this message translates to:
  /// **'🧠 Brainrot is setting in'**
  String get brainAlertTitle;

  /// No description provided for @brainAlertBody.
  ///
  /// In en, this message translates to:
  /// **'You\'ve passed your {budget}-min brainrot budget today. Give your brain a break.'**
  String brainAlertBody(int budget);

  /// No description provided for @pickApps.
  ///
  /// In en, this message translates to:
  /// **'Apps to limit'**
  String get pickApps;

  /// No description provided for @scheduleOn.
  ///
  /// In en, this message translates to:
  /// **'Block on a daily schedule'**
  String get scheduleOn;

  /// No description provided for @scheduleExplain.
  ///
  /// In en, this message translates to:
  /// **'Return you home whenever a chosen app opens during these hours.'**
  String get scheduleExplain;

  /// No description provided for @fromLabel.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get fromLabel;

  /// No description provided for @toLabel.
  ///
  /// In en, this message translates to:
  /// **'Until'**
  String get toLabel;

  /// No description provided for @dailyLimitTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily time limit'**
  String get dailyLimitTitle;

  /// No description provided for @dailyLimitExplain.
  ///
  /// In en, this message translates to:
  /// **'Block the apps once today\'s time on them passes this.'**
  String get dailyLimitExplain;

  /// No description provided for @unlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily opens'**
  String get unlockTitle;

  /// No description provided for @unlockExplain.
  ///
  /// In en, this message translates to:
  /// **'Allow only this many opens each day before blocking.'**
  String get unlockExplain;

  /// No description provided for @off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get off;

  /// No description provided for @saveRule.
  ///
  /// In en, this message translates to:
  /// **'Save rule'**
  String get saveRule;

  /// No description provided for @ruleScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled block'**
  String get ruleScheduled;

  /// No description provided for @ruleLimited.
  ///
  /// In en, this message translates to:
  /// **'Daily limit active'**
  String get ruleLimited;

  /// No description provided for @ruleConfigured.
  ///
  /// In en, this message translates to:
  /// **'Rule active'**
  String get ruleConfigured;

  /// No description provided for @limitValue.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min/day'**
  String limitValue(int minutes);

  /// No description provided for @opensValue.
  ///
  /// In en, this message translates to:
  /// **'{count,plural, =1{1 open/day} other{{count} opens/day}}'**
  String opensValue(int count);

  /// No description provided for @brainHealth.
  ///
  /// In en, this message translates to:
  /// **'{percent}% healthy'**
  String brainHealth(int percent);

  /// No description provided for @minsToday.
  ///
  /// In en, this message translates to:
  /// **'min today'**
  String get minsToday;

  /// No description provided for @rulesSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'App rules'**
  String get rulesSectionTitle;

  /// No description provided for @ruleNone.
  ///
  /// In en, this message translates to:
  /// **'No app rule set yet. Set one up in Block.'**
  String get ruleNone;

  /// No description provided for @ruleImmediate.
  ///
  /// In en, this message translates to:
  /// **'Blocking now · 15-minute timer'**
  String get ruleImmediate;

  /// No description provided for @ruleEveryDay.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get ruleEveryDay;

  /// No description provided for @ruleScheduleLine.
  ///
  /// In en, this message translates to:
  /// **'Blocked {days} · {from}–{to}'**
  String ruleScheduleLine(String days, String from, String to);

  /// No description provided for @ruleServiceOff.
  ///
  /// In en, this message translates to:
  /// **'Accessibility service is off — the rule isn\'t enforcing.'**
  String get ruleServiceOff;

  /// No description provided for @blockCurrent.
  ///
  /// In en, this message translates to:
  /// **'Saved rules'**
  String get blockCurrent;

  /// No description provided for @blockTogether.
  ///
  /// In en, this message translates to:
  /// **'Daily Limit and Bedtime can run together, with different apps in each.'**
  String get blockTogether;

  /// No description provided for @blockCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 saved rule} other{{count} saved rules}}'**
  String blockCount(int count);

  /// No description provided for @blockEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit {rule}'**
  String blockEdit(String rule);

  /// No description provided for @blockReplaceOnly.
  ///
  /// In en, this message translates to:
  /// **'This changes only this rule. Your other rules stay on.'**
  String get blockReplaceOnly;

  /// No description provided for @blockInstant.
  ///
  /// In en, this message translates to:
  /// **'Block now'**
  String get blockInstant;

  /// No description provided for @blockInstantHint.
  ///
  /// In en, this message translates to:
  /// **'Take 15 minutes away from the apps you choose.'**
  String get blockInstantHint;

  /// No description provided for @blockDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily Limit'**
  String get blockDaily;

  /// No description provided for @blockDailyHint.
  ///
  /// In en, this message translates to:
  /// **'Set a daily time budget for each selected app.'**
  String get blockDailyHint;

  /// No description provided for @blockBedtime.
  ///
  /// In en, this message translates to:
  /// **'Bedtime'**
  String get blockBedtime;

  /// No description provided for @blockBedtimeHint.
  ///
  /// In en, this message translates to:
  /// **'Keep selected apps out of reach overnight.'**
  String get blockBedtimeHint;

  /// No description provided for @blockCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom rule'**
  String get blockCustom;

  /// No description provided for @blockCustomHint.
  ///
  /// In en, this message translates to:
  /// **'Set a schedule, a usage limit or a cap on opens.'**
  String get blockCustomHint;

  /// No description provided for @blockReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace this rule?'**
  String get blockReplace;

  /// No description provided for @blockReplaceAction.
  ///
  /// In en, this message translates to:
  /// **'Replace rule'**
  String get blockReplaceAction;

  /// No description provided for @blockNeedsUsage.
  ///
  /// In en, this message translates to:
  /// **'Daily time limits need Android usage access.'**
  String get blockNeedsUsage;

  /// No description provided for @blockDistinctTimes.
  ///
  /// In en, this message translates to:
  /// **'Choose different start and end times.'**
  String get blockDistinctTimes;

  /// No description provided for @weeklyTitle.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get weeklyTitle;

  /// No description provided for @recapGrade.
  ///
  /// In en, this message translates to:
  /// **'Brain grade'**
  String get recapGrade;

  /// No description provided for @recapNoData.
  ///
  /// In en, this message translates to:
  /// **'Not enough data yet — check back in a day or two.'**
  String get recapNoData;

  /// No description provided for @recapFocusTotal.
  ///
  /// In en, this message translates to:
  /// **'{minutes} focus min'**
  String recapFocusTotal(int minutes);

  /// No description provided for @recapRotTotal.
  ///
  /// In en, this message translates to:
  /// **'{minutes} brainrot min'**
  String recapRotTotal(int minutes);

  /// No description provided for @recapUnderBudget.
  ///
  /// In en, this message translates to:
  /// **'{days} of {total} days under budget'**
  String recapUnderBudget(int days, int total);

  /// No description provided for @recapWorst.
  ///
  /// In en, this message translates to:
  /// **'Toughest day: {day}'**
  String recapWorst(String day);

  /// No description provided for @guardAlertTitle.
  ///
  /// In en, this message translates to:
  /// **'⚠️ BAK isn\'t enforcing your rules'**
  String get guardAlertTitle;

  /// No description provided for @guardAlertBody.
  ///
  /// In en, this message translates to:
  /// **'Reopen BAK and re-enable its accessibility service to resume blocking your chosen apps.'**
  String get guardAlertBody;

  /// No description provided for @brainPoke1.
  ///
  /// In en, this message translates to:
  /// **'Keep going — I believe in you!'**
  String get brainPoke1;

  /// No description provided for @brainPoke2.
  ///
  /// In en, this message translates to:
  /// **'Every focused minute heals me.'**
  String get brainPoke2;

  /// No description provided for @brainPoke3.
  ///
  /// In en, this message translates to:
  /// **'Put the phone down — let\'s grow 🌱'**
  String get brainPoke3;

  /// No description provided for @greetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get greetingMorning;

  /// No description provided for @greetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get greetingAfternoon;

  /// No description provided for @greetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get greetingEvening;

  /// No description provided for @welcomeBody.
  ///
  /// In en, this message translates to:
  /// **'A calmer phone starts with one small choice. Grow your brain back, one focused minute at a time.'**
  String get welcomeBody;

  /// No description provided for @statsDistracting.
  ///
  /// In en, this message translates to:
  /// **'Distracting time'**
  String get statsDistracting;

  /// No description provided for @statsFocus.
  ///
  /// In en, this message translates to:
  /// **'Focus time'**
  String get statsFocus;

  /// No description provided for @statsNotRecorded.
  ///
  /// In en, this message translates to:
  /// **'Not recorded'**
  String get statsNotRecorded;

  /// No description provided for @statsWeek.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get statsWeek;

  /// No description provided for @statsDuration.
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =0{{minutes}m} other{{hours}h {minutes}m}}'**
  String statsDuration(int hours, int minutes);

  /// No description provided for @statsAverage.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Average: {duration} across 1 recorded day} other{Average: {duration} across {count} recorded days}}'**
  String statsAverage(String duration, int count);

  /// No description provided for @statsCoverage.
  ///
  /// In en, this message translates to:
  /// **'Recorded use of distracting apps only. Missing days are not zero.'**
  String get statsCoverage;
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
