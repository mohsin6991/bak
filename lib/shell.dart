import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'usage/report.dart';
import 'stats/time_stats.dart';
import 'brain/brain.dart';
import 'brain/brain_meter.dart';
import 'brain/brain_trend.dart';
import 'brain/weekly_recap_card.dart';
import 'rules/break_intervention.dart';
import 'rules/opening_rule.dart';
import 'rules/rule_summary.dart';
import 'rules/saved_app_lists_page.dart';
import 'focus/app_picker.dart';
import 'focus/book.dart';
import 'focus/celebration.dart';
import 'focus/timer_ring.dart';
import 'home/home.dart';
import 'home/meadow.dart';
import 'home/meadow_navigation.dart';
import 'l10n/app_localizations.dart';

class BakShell extends StatefulWidget {
  const BakShell({super.key, required this.book});
  final FocusBook book;
  @override
  State<BakShell> createState() => _BakShellState();
}

class _BakShellState extends State<BakShell> with WidgetsBindingObserver {
  FocusBook get book => widget.book;
  AppLocalizations get labels => AppLocalizations.of(context)!;
  int tab = 0;
  final minutes = TextEditingController(text: '25');
  final intention = TextEditingController();
  Timer? ticker;
  bool invalid = false, failed = false, finished = false;
  bool showingRulePrompt = false;
  late Set<String> focusDraft = book.focusApps.toSet();
  String? focusProtection;
  int focusRevision = 0;
  bool pomodoroMode = false;
  int pomodoroRounds = 4;
  int pomodoroBreak = 5;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ticker = Timer.periodic(const Duration(seconds: 1), (_) => tick());
    if (OpeningRule.supported) {
      OpeningRule.channel.setMethodCallHandler((call) async {
        if (call.method == 'promptAvailable') await showRulePrompt();
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (book.focusApps.isNotEmpty) syncFocus();
        showRulePrompt();
      });
    }
  }

  void tick() {
    if (book.active == null || failed) return;
    final hadApps = book.activeFocusApps.isNotEmpty;
    var completed = false;
    change(() {
      if (book.reconcile()) {
        completed = true;
        finished = true;
        tab = 1;
        HapticFeedback.mediumImpact();
      }
    });
    if (completed && hadApps) syncFocus();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      tick();
      if (book.activeFocusApps.isNotEmpty) syncFocus();
      showRulePrompt();
    }
  }

  Future<void> editFocusApps() async {
    final apps = await showDialog<Set<String>>(
      context: context,
      builder: (_) =>
          FocusAppPicker(initial: focusDraft, savedLists: book.savedAppLists),
    );
    if (mounted && apps != null) setState(() => focusDraft = apps);
  }

  Future<void> openFocusSettings() async {
    try {
      await OpeningRule.channel.invokeMethod<void>('settings');
    } on Exception {
      if (mounted) setState(() => focusProtection = 'error');
    }
  }

  Future<void> syncFocus() async {
    if (!mounted || !OpeningRule.supported) return;
    final active = book.active;
    final apps = book.activeFocusApps;
    final elapsed = active == null ? 0 : book.elapsed;
    final remaining = active?['since'] != null
        ? (active!['plan'] as int) - elapsed
        : 0;
    final plan = book.pomodoro;
    final revision = ++focusRevision;
    final shouldBlock = remaining > 0 && apps.isNotEmpty;
    if (shouldBlock) setState(() => focusProtection = 'pending');
    String? response;
    try {
      response = await OpeningRule.channel.invokeMethod<String>('syncFocus', {
        if (shouldBlock) 'session': active!['started'],
        'targets': shouldBlock ? apps : const <String>[],
        'remainingMs': shouldBlock ? remaining : 0,
        if (shouldBlock && plan != null)
          'workWindows': plan.remainingWorkWindows(elapsed),
      });
    } on Exception {
      response = 'error';
    }
    if (!mounted || revision != focusRevision) return;
    setState(() => focusProtection = response ?? 'error');
    if (!shouldBlock && response != 'off') {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(labels.focusBlockCleanup)));
    }
  }

  Future<void> showRulePrompt() async {
    if (!mounted ||
        !OpeningRule.supported ||
        showingRulePrompt ||
        book.data['welcome'] != true) {
      return;
    }
    showingRulePrompt = true;
    String? ticket;
    try {
      final prompt = await OpeningRule.channel.invokeMapMethod<String, String>(
        'takePrompt',
      );
      if (!mounted || prompt == null || prompt['ticket'] == null) return;
      ticket = prompt['ticket'];
      final minutes = await Navigator.of(context).push<int>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) =>
              BreakIntervention(targetLabel: prompt['label'], singleApp: true),
        ),
      );
      if (!mounted) return;
      if (minutes != null) {
        await OpeningRule.channel.invokeMethod<void>('break', {
          'ticket': ticket,
          'minutes': minutes,
        });
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(labels.breakGranted)));
        }
      }
    } on PlatformException {
      if (mounted && ticket != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(labels.ruleError)));
      }
    } on MissingPluginException {
      // This is not a device with the Android intervention bridge.
    } finally {
      if (ticket != null) {
        try {
          await OpeningRule.channel.invokeMethod<void>('dismissPrompt', {
            'ticket': ticket,
          });
        } on PlatformException {
          // Native state expires on its own.
        } on MissingPluginException {
          // The native bridge is not available.
        }
      }
      showingRulePrompt = false;
    }
  }

  @override
  void dispose() {
    if (OpeningRule.supported) OpeningRule.channel.setMethodCallHandler(null);
    ticker?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    minutes.dispose();
    intention.dispose();
    super.dispose();
  }

  void change(VoidCallback action) {
    setState(() {
      try {
        action();
        failed = false;
      } catch (_) {
        failed = true;
      }
    });
  }

  String duration(int ms) {
    final seconds = (ms / 1000).ceil();
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, "0")}';
  }

  Future<bool> confirm(String title, String yes, String no) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(no),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(yes),
            ),
          ],
        ),
      ) ??
      false;
  Widget button(String title, VoidCallback action) => FilledButton(
    style: FilledButton.styleFrom(
      backgroundColor: const Color(0xffffe7ac),
      foregroundColor: Meadow.ink,
      minimumSize: const Size(0, 52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    onPressed: action,
    child: Text(title, style: MeadowHome.bold),
  );
  // Section header with a small accent bar, so every tab reads as designed.
  Widget heading(String title) => Padding(
    padding: const EdgeInsets.only(top: 4, bottom: 2),
    child: Row(
      children: [
        Container(
          width: 5,
          height: 22,
          margin: const EdgeInsets.only(right: 10),
          decoration: BoxDecoration(
            color: const Color(0xff7bc47f),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        Expanded(
          child: Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
          ),
        ),
      ],
    ),
  );
  List<Widget> focus() {
    final active = book.active;
    if (active != null) {
      final elapsed = book.elapsed;
      final plan = book.pomodoro;
      final phase = plan?.phaseAt(elapsed);
      final phaseElapsed = phase?.elapsed ?? elapsed;
      final phaseDuration = phase?.duration ?? active['plan'] as int;
      final resting = phase?.resting == true;
      return [
        heading(
          phase == null
              ? labels.left
              : resting
              ? labels.pomodoroRest
              : labels.pomodoroWork,
        ),
        if (phase != null)
          Text(labels.pomodoroRound(phase.round, plan!.rounds)),
        TimerRing(
          progress: phaseElapsed / phaseDuration,
          label: duration(phaseDuration - phaseElapsed),
          paused: active['since'] == null,
        ),
        if (active['intention'] != '')
          Text(active['intention'], textAlign: TextAlign.center),
        if (!OpeningRule.supported || book.activeFocusApps.isEmpty)
          Text(labels.mode, textAlign: TextAlign.center)
        else ...[
          Text(
            active['since'] == null
                ? labels.focusBlockPaused
                : resting
                ? labels.pomodoroRestApps
                : switch (focusProtection) {
                    'on' => labels.focusBlockOn(book.activeFocusApps.length),
                    'permission' => labels.focusBlockPermission,
                    'missing' || 'partial' => labels.focusBlockMissing,
                    'error' || 'off' => labels.focusBlockError,
                    _ => labels.focusBlockChecking,
                  },
            textAlign: TextAlign.center,
          ),
          if (active['since'] != null && focusProtection == 'permission')
            TextButton(
              onPressed: openFocusSettings,
              child: Text(labels.consentRule),
            ),
          if (active['since'] != null &&
              (focusProtection == 'error' || focusProtection == 'off'))
            TextButton(onPressed: syncFocus, child: Text(labels.retry)),
        ],
        button(active['since'] == null ? labels.resume : labels.pause, () {
          final hadApps = book.activeFocusApps.isNotEmpty;
          change(() {
            HapticFeedback.selectionClick();
            book.togglePause();
          });
          if (!failed && hadApps) syncFocus();
        }),
        OutlinedButton(
          onPressed: () async {
            if (await confirm(labels.confirm, labels.end, labels.keep) &&
                mounted) {
              final hadApps = book.activeFocusApps.isNotEmpty;
              change(() {
                HapticFeedback.mediumImpact();
                book.end();
                tab = 3;
              });
              if (!failed && hadApps) syncFocus();
            }
          },
          child: Text(labels.end),
        ),
      ];
    }
    if (finished && book.history.isNotEmpty)
      return [
        SizedBox(
          height: 132,
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Positioned.fill(child: Celebration()),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.6, end: 1),
                duration: const Duration(milliseconds: 700),
                curve: Curves.elasticOut,
                builder: (context, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: heading(labels.done),
              ),
            ],
          ),
        ),
        Text('${labels.actual}: ${duration(book.history.last["actual"])}'),
        Text(labels.reflect),
        button(
          labels.home,
          () => change(() {
            tab = 0;
            finished = false;
          }),
        ),
        TextButton(
          onPressed: () => change(() => finished = false),
          child: Text(labels.another),
        ),
      ];
    return [
      heading(labels.focus),
      SegmentedButton<bool>(
        segments: [
          ButtonSegment(value: false, label: Text(labels.pomodoroTimer)),
          ButtonSegment(value: true, label: Text(labels.pomodoroTitle)),
        ],
        selected: {pomodoroMode},
        onSelectionChanged: (value) => change(() {
          pomodoroMode = value.single;
          invalid = false;
        }),
      ),
      if (pomodoroMode) Text(labels.pomodoroExplain),
      Text(
        focusDraft.isEmpty || !OpeningRule.supported
            ? labels.mode
            : labels.focusBlockSelected(focusDraft.length),
      ),
      Wrap(
        spacing: 8,
        children: [
          for (final value in [15, 25, 45, if (!pomodoroMode) 60])
            ChoiceChip(
              label: Text('$value ${labels.mins}'),
              selected: minutes.text == '$value',
              selectedColor: const Color(0xffbfe6c3),
              onSelected: (_) => change(() {
                minutes.text = '$value';
                invalid = false;
              }),
            ),
        ],
      ),
      TextField(
        controller: minutes,
        keyboardType: TextInputType.number,
        onChanged: (_) => setState(() => invalid = false),
        decoration: InputDecoration(
          labelText: labels.length,
          errorText: invalid
              ? (pomodoroMode ? labels.pomodoroInvalid : labels.invalid)
              : null,
        ),
      ),
      if (pomodoroMode) ...[
        Text(labels.pomodoroBreakLength),
        Wrap(
          spacing: 8,
          children: [
            for (final value in [3, 5, 10])
              ChoiceChip(
                label: Text(labels.pomodoroMinutes(value)),
                selected: pomodoroBreak == value,
                onSelected: (_) => change(() => pomodoroBreak = value),
              ),
          ],
        ),
        Text(labels.pomodoroRoundCount),
        Wrap(
          spacing: 8,
          children: [
            for (final value in [2, 3, 4])
              ChoiceChip(
                label: Text(labels.pomodoroRounds(value)),
                selected: pomodoroRounds == value,
                onSelected: (_) => change(() => pomodoroRounds = value),
              ),
          ],
        ),
      ],
      TextField(
        controller: intention,
        maxLength: 120,
        decoration: InputDecoration(labelText: labels.intent),
      ),
      if (OpeningRule.supported)
        OutlinedButton.icon(
          onPressed: editFocusApps,
          icon: const Icon(Icons.app_blocking_outlined),
          label: Text(labels.focusBlockPick),
        ),
      button(labels.start, () {
        change(() {
          final value = int.tryParse(minutes.text);
          invalid =
              value == null || value < 1 || value > (pomodoroMode ? 45 : 180);
          if (!invalid) {
            HapticFeedback.lightImpact();
            book.start(
              value!,
              intention.text,
              apps: OpeningRule.supported ? focusDraft : const [],
              rounds: pomodoroMode ? pomodoroRounds : null,
              breakMinutes: pomodoroBreak,
            );
          }
        });
        if (!failed && !invalid && book.activeFocusApps.isNotEmpty) syncFocus();
      }),
    ];
  }

  List<Widget> content() {
    if (failed)
      return [
        Text(labels.error),
        button(labels.retry, () => change(() => book.reconcile())),
      ];
    if (book.data['welcome'] != true)
      return [
        Text(
          labels.brand,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.displayMedium?.copyWith(
            fontWeight: FontWeight.w900,
            letterSpacing: -2,
            color: const Color(0xff2f8f54),
          ),
        ),
        Text(
          labels.tagline,
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(labels.welcomeBody, textAlign: TextAlign.center),
        Text(labels.intro, textAlign: TextAlign.center),
        const SizedBox(height: 4),
        button(labels.begin, () => change(() => book.write({'welcome': true}))),
      ];
    if (tab == 1) return focus();
    if (tab == 2) {
      return [
        heading(labels.limits),
        OpeningRule(overview: true, savedLists: book.savedAppLists),
        if (OpeningRule.supported)
          OutlinedButton.icon(
            onPressed: () async {
              await Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => SavedAppListsPage(book: book),
                ),
              );
              if (mounted) setState(() {});
            },
            icon: const Icon(Icons.playlist_add),
            label: Text(labels.appListsTitle),
          ),
      ];
    }
    if (tab == 4)
      return [
        heading(labels.settings),
        Text(labels.budgetTitle, style: Theme.of(context).textTheme.titleLarge),
        Text(labels.budgetExplain),
        Wrap(
          spacing: 8,
          children: [
            for (final value in [15, 30, 45, 60, 90])
              ChoiceChip(
                label: Text(labels.budgetValue(value)),
                selected: book.budget == value,
                selectedColor: const Color(0xffbfe6c3),
                onSelected: (_) => change(() => book.setBudget(value)),
              ),
          ],
        ),
        Text(labels.retention),
        OutlinedButton(
          onPressed: () async {
            if (await confirm(
                  labels.clearConfirm,
                  labels.clear,
                  labels.cancel,
                ) &&
                mounted) {
              if (OpeningRule.supported) {
                try {
                  await OpeningRule.channel.invokeMethod<void>('resetRules');
                } on Exception {
                  if (mounted) change(() => throw StateError('cleanup'));
                  return;
                }
              }
              if (!mounted) return;
              change(() {
                book.write({
                  'welcome': false,
                  'active': null,
                  'history': [],
                  'focusApps': [],
                  'savedAppLists': [],
                  'days': {},
                });
                tab = 0;
                finished = false;
                intention.clear();
                minutes.text = '25';
                focusDraft = {};
                focusProtection = null;
                focusRevision++;
                pomodoroMode = false;
                pomodoroRounds = 4;
                pomodoroBreak = 5;
                invalid = false;
              });
            }
          },
          child: Text(labels.clear),
        ),
      ];
    if (tab == 3)
      return [
        heading(labels.progress),
        TimeStats(book: book),
        BrainMeter(book: book),
        heading(labels.weeklyTitle),
        WeeklyRecapCard(
          recap: weeklyRecap(book.days, book.budget, DateTime.now()),
          budget: book.budget,
        ),
        heading(labels.brainTrend),
        BrainTrend(days: recentBrainDays(book.days, DateTime.now())),
        const UsageReport(),
        heading(labels.rulesSectionTitle),
        const RuleSummary(),
        heading(labels.history),
        if (book.history.isEmpty) Text(labels.empty),
        for (final item in book.history.reversed)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(14),
            ),
            child: ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              leading: CircleAvatar(
                backgroundColor: item['complete']
                    ? const Color(0xff7bd389)
                    : const Color(0xffe0b15a),
                foregroundColor: Meadow.ink,
                child: Icon(
                  item['complete']
                      ? Icons.check_rounded
                      : Icons.timelapse_rounded,
                ),
              ),
              title: Text(item['complete'] ? labels.done : labels.early),
              subtitle: Text(
                '${DateTime.fromMillisecondsSinceEpoch(item["end"]).toLocal().toString().split(".").first} · ${duration(item["actual"])}',
              ),
            ),
          ),
      ];
    return const [];
  }

  @override
  Widget build(BuildContext context) {
    final ready = book.data['welcome'] == true;
    if (ready && tab == 0 && !failed)
      return MeadowHome(
        book: book,
        navigate: (value) => change(() {
          tab = value;
          finished = false;
        }),
      );
    final twilight = Theme.of(context).brightness == Brightness.dark;
    final surface = twilight
        ? const Color(0xff263b32)
        : const Color(0xfff6f8ef);
    return Scaffold(
      backgroundColor: Meadow.sky,
      body: SafeArea(
        bottom: false,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Meadow.grass, Color(0xff2e6338)],
            ),
          ),
          child: ListView(
            key: PageStorageKey(tab),
            children: [
              ColoredBox(
                color: Meadow.sky,
                child: Column(
                  children: [
                    if (ready)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          labels.brand,
                          style: const TextStyle(
                            color: Meadow.ink,
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ExcludeSemantics(
                      child: AnimatedMeadow(
                        size: Size(
                          MediaQuery.sizeOf(context).width,
                          ready ? 104 : 176,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.fromLTRB(14, 0, 14, 24),
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 6),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 18,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  switchInCurve: Curves.easeOut,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween(
                        begin: const Offset(0, 0.03),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  child: Column(
                    key: ValueKey(tab),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final child in content())
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: child,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: ready
          ? MeadowNavigation(
              selected: tab,
              navigate: (value) => change(() => tab = value),
            )
          : null,
    );
  }
}
