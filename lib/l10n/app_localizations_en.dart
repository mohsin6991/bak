// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get hello_world => 'Hi! You set up intl!';

  @override
  String get brand => 'BAK';

  @override
  String get tagline => 'Choose when your apps get your attention.';

  @override
  String get intro => 'Less mindless scrolling. More time for what matters.';

  @override
  String get begin => 'Get started';

  @override
  String get home => 'Home';

  @override
  String get focus => 'Focus';

  @override
  String get limits => 'Block';

  @override
  String get progress => 'Activity';

  @override
  String get greeting => 'Welcome back.';

  @override
  String get encourage => 'Ready for a little focus?';

  @override
  String get start => 'Start focus';

  @override
  String get pomodoroTitle => 'Pomodoro';

  @override
  String get pomodoroTimer => 'Single timer';

  @override
  String get pomodoroExplain =>
      'Switch automatically between focus and breaks. The last round ends without an extra break.';

  @override
  String get pomodoroInvalid => 'Enter 1 to 45 minutes per round.';

  @override
  String get pomodoroBreakLength => 'Break length';

  @override
  String get pomodoroRoundCount => 'Focus rounds';

  @override
  String pomodoroMinutes(int count) {
    return '$count min break';
  }

  @override
  String pomodoroRounds(int count) {
    return '$count rounds';
  }

  @override
  String pomodoroRound(int current, int total) {
    return 'Round $current of $total';
  }

  @override
  String get pomodoroWork => 'Focus time';

  @override
  String get pomodoroRest => 'Break time';

  @override
  String get pomodoroRestApps =>
      'Focus blocking takes a break too. Your other rules still apply.';

  @override
  String get mode => 'Timer only. Your saved block rules still apply.';

  @override
  String get appListsTitle => 'Saved app lists';

  @override
  String get appListNew => 'New app list';

  @override
  String get appListEdit => 'Edit app list';

  @override
  String get appListName => 'List name';

  @override
  String get appListNameRequired => 'Enter a name for your list.';

  @override
  String get appListNameUsed =>
      'Use a different name. That one is already taken.';

  @override
  String get appListChooseApps => 'Choose apps for the list';

  @override
  String get appListSave => 'Save app list';

  @override
  String get appListDelete => 'Delete list';

  @override
  String appListDeleteNamed(String name) {
    return 'Delete $name';
  }

  @override
  String appListDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get appListNoChanges =>
      'Editing or deleting a list won’t change rules or sessions already set up.';

  @override
  String get appListEmpty =>
      'No lists yet. Make one to reuse the same apps in Focus or Block.';

  @override
  String appListLimit(int count) {
    return 'You can save up to $count lists.';
  }

  @override
  String appListCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count apps',
      one: '1 app',
    );
    return '$_temp0';
  }

  @override
  String get appListUse => 'Use a saved app list';

  @override
  String appListAvailable(int available, int total) {
    return '$available of $total apps available';
  }

  @override
  String get appListReplacesDraft =>
      'Using a list replaces the apps selected here.';

  @override
  String get appListWriteError =>
      'Couldn’t update your saved app lists. Please try again.';

  @override
  String get focusBlockPick => 'Choose apps to block';

  @override
  String get focusBlockDone => 'Use selected apps';

  @override
  String get focusBlockConsent =>
      'Android Accessibility lets BAK notice when a chosen app opens and return you to Home. BAK does not read screen text or send this information off your device.';

  @override
  String focusBlockSelected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count apps selected for this session.',
      one: '1 app selected for this session.',
    );
    return '$_temp0';
  }

  @override
  String focusBlockOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Focus blocking is on for $count apps.',
      one: 'Focus blocking is on for 1 app.',
    );
    return '$_temp0';
  }

  @override
  String get focusBlockPaused =>
      'Focus blocking is paused. Your other rules still apply.';

  @override
  String get focusBlockPermission =>
      'The timer is running, but app blocking needs Android Accessibility.';

  @override
  String get focusBlockMissing =>
      'One or more selected apps are no longer available. Only available apps can be blocked.';

  @override
  String get focusBlockError =>
      'BAK couldn’t confirm app blocking. Your timer still works.';

  @override
  String get focusBlockChecking => 'Checking focus blocking…';

  @override
  String get focusBlockCleanup =>
      'BAK couldn’t confirm the focus block ended. You can turn off BAK in Android Accessibility if needed.';

  @override
  String get length => 'Duration in minutes';

  @override
  String get invalid => 'Choose 1 to 180 whole minutes.';

  @override
  String get intent => 'Session intention (optional)';

  @override
  String get pause => 'Pause';

  @override
  String get resume => 'Resume';

  @override
  String get end => 'End session';

  @override
  String get confirm => 'End this session early?';

  @override
  String get keep => 'Keep session';

  @override
  String get history => 'Session history';

  @override
  String get empty => 'Your first session will appear here.';

  @override
  String get done => 'Session complete';

  @override
  String get early => 'Ended early';

  @override
  String get another => 'Start another session';

  @override
  String get reflect =>
      'What would you like to take into the rest of your day?';

  @override
  String get error =>
      'BAK couldn’t access your local sessions. Check available storage and try again.';

  @override
  String get retry => 'Try again';

  @override
  String get today => 'Completed focus minutes today';

  @override
  String get nodata => 'No completed sessions today.';

  @override
  String get left => 'Time remaining';

  @override
  String get clear => 'Delete local data';

  @override
  String get clearConfirm => 'Delete your sessions and reset BAK?';

  @override
  String get cancel => 'Cancel';

  @override
  String get settings => 'Settings';

  @override
  String get retention => 'Sessions stay in app storage until you delete them.';

  @override
  String get mins => 'min';

  @override
  String get actual => 'Recorded focus time';

  @override
  String get reader => 'BAK’s brain companion reading in a meadow';

  @override
  String get sessions => 'Completed';

  @override
  String get recorded => 'Logged';

  @override
  String get timerMode => 'Timer';

  @override
  String get ready => 'Ready';

  @override
  String get inUse => 'In use';

  @override
  String get usageTitle => 'Android usage access';

  @override
  String get usageExplain =>
      'To count apps Android recorded entering the foreground in the past hour, BAK reads usage events on this device. App names are neither saved nor sent. You can skip this and still use Focus.';

  @override
  String get usageRequired => 'Usage access is off.';

  @override
  String get usageGranted => 'Usage access is on.';

  @override
  String get usageMissing =>
      'No foreground activity reported for this hour yet.';

  @override
  String get usageCount => 'Distinct apps recorded in the past hour';

  @override
  String get usageSettings => 'Open usage access settings';

  @override
  String get usageUnavailable =>
      'Usage information is temporarily unavailable.';

  @override
  String get usageUnsupported => 'This usage report is available on Android.';

  @override
  String get refresh => 'Refresh';

  @override
  String get manageRules => 'Manage app rules';

  @override
  String get noRule => 'No restriction configured';

  @override
  String get ruleUnsupported =>
      'App restrictions are unavailable on this platform.';

  @override
  String get ruleError => 'Couldn’t check the opening reminder.';

  @override
  String get checking => 'Checking rule…';

  @override
  String get onBreak => 'Break until';

  @override
  String get armed => 'Opening reminder configured until';

  @override
  String get disconnected => 'Service off · rule ends';

  @override
  String get ruleExplain =>
      'With your permission, BAK uses Android Accessibility to notice window changes from your chosen app and return you to the launcher when it opens. BAK does not read screen text or send events off this device. You can end the rule or disable the service at any time. After a break, the reminder applies on the next opening.';

  @override
  String get consentRule => 'I agree · open accessibility settings';

  @override
  String get pickApp => 'Choose an app';

  @override
  String get noApps => 'No eligible launcher apps found.';

  @override
  String get restrictNow => 'Restrict now · 15 minutes';

  @override
  String get breakChoose => 'Take a timed break';

  @override
  String get breakStopTitle => 'Pause before you open';

  @override
  String breakStopTarget(String apps) {
    return 'Your rule still applies to $apps. Do you need a short exception?';
  }

  @override
  String get breakStopGeneric =>
      'Your restriction is still in place. Do you need a short exception?';

  @override
  String get breakContinue => 'Consider a break';

  @override
  String get breakPickTime => 'How much time would help?';

  @override
  String get breakTimeExplain =>
      'Pause this rule for its apps. Other rules still apply.';

  @override
  String get breakStayFocused => 'Keep my rule on';

  @override
  String get breakTimeSingle =>
      'Allow this app only. Other apps stay blocked, and timed rules still end as scheduled.';

  @override
  String get breakGranted =>
      'Temporary access is on. Reopen the app when you’re ready.';

  @override
  String get ruleShowPause => 'Open BAK when a rule kicks in';

  @override
  String get ruleShowPauseExplain =>
      'When Android Accessibility detects a selected app opening, BAK tries to show a pause after returning you home. Off keeps the return-to-home reminder only.';

  @override
  String breakDuration(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String get endRule => 'End restriction';

  @override
  String get lastRedirect => 'Last return to Home requested at';

  @override
  String get brainReader => 'A cartoon brain that rots the more you doomscroll';

  @override
  String get brainSharp => 'Your brain is sharp today';

  @override
  String get brainOkay => 'Holding steady';

  @override
  String get brainFoggy => 'Getting foggy';

  @override
  String get brainRotted => 'Brainrot is winning';

  @override
  String get brainNeedsUsage =>
      'Turn on usage access so BAK can watch your brainrot time.';

  @override
  String brainFedMinutes(int minutes) {
    return 'You fed the brainrot $minutes min today.';
  }

  @override
  String brainHealedMinutes(int minutes) {
    return 'Focus healed it $minutes min today.';
  }

  @override
  String brainBudget(int used, int budget) {
    return '$used / $budget min of brainrot today';
  }

  @override
  String brainStreak(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days-day healthy streak',
      one: '1-day healthy streak',
    );
    return '$_temp0';
  }

  @override
  String get brainTrend => 'Last 7 days';

  @override
  String get budgetTitle => 'Daily brainrot budget';

  @override
  String get budgetExplain => 'Stay under this to keep your streak alive.';

  @override
  String budgetValue(int minutes) {
    return '$minutes min';
  }

  @override
  String get brainAlertTitle => '🧠 Brainrot is setting in';

  @override
  String brainAlertBody(int budget) {
    return 'You\'ve passed your $budget-min brainrot budget today. Give your brain a break.';
  }

  @override
  String get pickApps => 'Apps to limit';

  @override
  String get scheduleOn => 'Block on a daily schedule';

  @override
  String get scheduleExplain =>
      'Return you home whenever a chosen app opens during these hours.';

  @override
  String get fromLabel => 'From';

  @override
  String get toLabel => 'Until';

  @override
  String get dailyLimitTitle => 'Daily time limit';

  @override
  String get dailyLimitExplain =>
      'Block the apps once today\'s time on them passes this.';

  @override
  String get unlockTitle => 'Daily opens';

  @override
  String get unlockExplain =>
      'Allow only this many opens each day before blocking.';

  @override
  String get off => 'Off';

  @override
  String get saveRule => 'Save rule';

  @override
  String get ruleScheduled => 'Scheduled block';

  @override
  String get ruleLimited => 'Daily limit active';

  @override
  String get ruleConfigured => 'Rule active';

  @override
  String limitValue(int minutes) {
    return '$minutes min/day';
  }

  @override
  String opensValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count opens/day',
      one: '1 open/day',
    );
    return '$_temp0';
  }

  @override
  String brainHealth(int percent) {
    return '$percent% healthy';
  }

  @override
  String get minsToday => 'min today';

  @override
  String get rulesSectionTitle => 'App rules';

  @override
  String get ruleNone => 'No app rule set yet. Set one up in Block.';

  @override
  String get ruleImmediate => 'Blocking now · 15-minute timer';

  @override
  String get ruleEveryDay => 'Every day';

  @override
  String ruleScheduleLine(String days, String from, String to) {
    return 'Blocked $days · $from–$to';
  }

  @override
  String get ruleServiceOff =>
      'Accessibility service is off — the rule isn\'t enforcing.';

  @override
  String get blockCurrent => 'Saved rules';

  @override
  String get blockTogether =>
      'Daily Limit and Bedtime can run together, with different apps in each.';

  @override
  String blockCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count saved rules',
      one: '1 saved rule',
    );
    return '$_temp0';
  }

  @override
  String blockEdit(String rule) {
    return 'Edit $rule';
  }

  @override
  String get blockReplaceOnly =>
      'This changes only this rule. Your other rules stay on.';

  @override
  String get blockInstant => 'Block now';

  @override
  String get blockInstantHint =>
      'Take 15 minutes away from the apps you choose.';

  @override
  String get blockDaily => 'Daily Limit';

  @override
  String get blockDailyHint => 'Set a daily time budget for each selected app.';

  @override
  String get blockBedtime => 'Bedtime';

  @override
  String get blockBedtimeHint => 'Keep selected apps out of reach overnight.';

  @override
  String get blockCustom => 'Custom rule';

  @override
  String get blockCustomHint =>
      'Set a schedule, a usage limit or a cap on opens.';

  @override
  String get blockReplace => 'Replace this rule?';

  @override
  String get blockReplaceAction => 'Replace rule';

  @override
  String get blockNeedsUsage => 'Daily time limits need Android usage access.';

  @override
  String get blockDistinctTimes => 'Choose different start and end times.';

  @override
  String get weeklyTitle => 'This week';

  @override
  String get recapGrade => 'Brain grade';

  @override
  String get recapNoData => 'Not enough data yet — check back in a day or two.';

  @override
  String recapFocusTotal(int minutes) {
    return '$minutes focus min';
  }

  @override
  String recapRotTotal(int minutes) {
    return '$minutes brainrot min';
  }

  @override
  String recapUnderBudget(int days, int total) {
    return '$days of $total days under budget';
  }

  @override
  String recapWorst(String day) {
    return 'Toughest day: $day';
  }

  @override
  String get guardAlertTitle => '⚠️ BAK isn\'t enforcing your rules';

  @override
  String get guardAlertBody =>
      'Reopen BAK and re-enable its accessibility service to resume blocking your chosen apps.';

  @override
  String get brainPoke1 => 'Keep going — I believe in you!';

  @override
  String get brainPoke2 => 'Every focused minute heals me.';

  @override
  String get brainPoke3 => 'Put the phone down — let\'s grow 🌱';

  @override
  String get greetingMorning => 'Good morning';

  @override
  String get greetingAfternoon => 'Good afternoon';

  @override
  String get greetingEvening => 'Good evening';

  @override
  String get welcomeBody =>
      'A calmer phone starts with one small choice. Grow your brain back, one focused minute at a time.';

  @override
  String get statsDistracting => 'Distracting time';

  @override
  String get statsFocus => 'Focus time';

  @override
  String get statsNotRecorded => 'Not recorded';

  @override
  String get statsWeek => 'Last 7 days';

  @override
  String statsDuration(int hours, int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: '${hours}h ${minutes}m',
      zero: '${minutes}m',
    );
    return '$_temp0';
  }

  @override
  String statsAverage(String duration, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Average: $duration across $count recorded days',
      one: 'Average: $duration across 1 recorded day',
    );
    return '$_temp0';
  }

  @override
  String get statsCoverage =>
      'Recorded use of distracting apps only. Missing days are not zero.';
}
