import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/app_localizations.dart';
import 'break_intervention.dart';
import 'saved_app_list.dart';
import 'saved_app_list_menu.dart';

/// Lets the user build an opening rule over one or more distracting apps and
/// shows its live state. A rule can block by an immediate 15-minute timer, a
/// daily time-of-day schedule, a per-app daily time limit, and/or a daily cap
/// on opens. Enforcement lives in the Android [OpeningGuard] accessibility
/// service; this widget only configures it over a method channel.
enum RuleSetup { custom, instant, daily, bedtime }

extension RuleSetupSlot on RuleSetup {
  String get slot => switch (this) {
    RuleSetup.daily => 'daily',
    RuleSetup.bedtime => 'bedtime',
    _ => 'general',
  };
}

const visibleRuleSlots = [RuleSetup.custom, RuleSetup.daily, RuleSetup.bedtime];

Map<String, dynamic> ruleAt(Map<String, dynamic>? status, RuleSetup setup) {
  if (setup.slot == 'general') return status ?? const {};
  final entry = (status?['presets'] as Map?)?[setup.slot] as Map?;
  return entry?.cast<String, dynamic>() ?? const {};
}

bool ruleIsSaved(Map<String, dynamic> rule, int now) =>
    (rule['targets'] as List?)?.isNotEmpty == true &&
    ((rule['until'] as int? ?? 0) > now ||
        rule['sched'] == true ||
        (rule['limit'] as int? ?? 0) > 0 ||
        (rule['opens'] as int? ?? 0) > 0);

class OpeningRule extends StatefulWidget {
  const OpeningRule({
    super.key,
    this.edit,
    this.overview = false,
    this.setup = RuleSetup.custom,
    this.closeOnSave = false,
    this.savedLists = const [],
  });
  final bool overview;
  final RuleSetup setup;
  final bool closeOnSave;
  final VoidCallback? edit;
  final List<SavedAppList> savedLists;
  static const channel = MethodChannel('bak/rules');
  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Short labels for schedule weekday chips, Sunday first (bit 0 .. bit 6),
  /// matching the native day mask.
  static const weekdays = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
  @override
  State<OpeningRule> createState() => _OpeningRuleState();
}

class _OpeningRuleState extends State<OpeningRule> with WidgetsBindingObserver {
  Map<String, dynamic>? status;
  Map<String, String> apps = {};
  // Today's foreground minutes per eligible app (empty when usage access off).
  Map<String, int> usageByApp = {};
  // Draft the user is editing; seeded once from the saved rule.
  Set<String> selected = {};
  bool scheduleOn = false;
  int daysMask = 0; // bit 0 = Sunday .. bit 6 = Saturday; 0 means every day.
  int fromMin = 22 * 60, toMin = 7 * 60;
  int limit = 0, opens = 0;
  bool seeded = false;
  bool problem = false, busy = false;
  Timer? expiry;
  int revision = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    refresh();
  }

  @override
  void dispose() {
    expiry?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  Future<void> refresh() async {
    if (!OpeningRule.supported) return;
    final ticket = ++revision;
    try {
      final data = await OpeningRule.channel.invokeMapMethod<String, dynamic>(
        'status',
      );
      if (data == null) throw PlatformException(code: 'missingRuleStatus');
      final options = widget.edit == null && !widget.overview
          ? await OpeningRule.channel.invokeMapMethod<String, String>('apps')
          : null;
      final usage = widget.edit == null && !widget.overview
          ? await OpeningRule.channel.invokeMapMethod<String, int>('appUsage')
          : null;
      if (!mounted || ticket != revision) return;
      setState(() {
        status = data;
        apps = options ?? {};
        usageByApp = usage ?? {};
        // Seed the draft from the saved rule the first time we learn it, so an
        // existing rule opens ready to edit without clobbering later edits.
        if (!seeded) {
          seeded = true;
          final rule = ruleAt(data, widget.setup);
          final saved = (rule['targets'] as List?)?.cast<String>() ?? const [];
          selected = saved.toSet();
          scheduleOn = rule['sched'] == true;
          daysMask = rule['days'] as int? ?? 0;
          final savedWindow = scheduleOn && rule['from'] != rule['to'];
          if (savedWindow) {
            fromMin = rule['from'] as int? ?? fromMin;
            toMin = rule['to'] as int? ?? toMin;
          }
          limit = rule['limit'] as int? ?? 0;
          opens = rule['opens'] as int? ?? 0;
          switch (widget.setup) {
            case RuleSetup.custom:
            case RuleSetup.instant:
              break;
            case RuleSetup.daily:
              scheduleOn = false;
              limit = [15, 30, 60, 120].contains(limit) ? limit : 30;
              opens = 0;
            case RuleSetup.bedtime:
              scheduleOn = true;
              limit = 0;
              opens = 0;
          }
        }
        selected.removeWhere(
          (key) => apps.isNotEmpty && !apps.containsKey(key),
        );
        problem = false;
      });
      expiry?.cancel();
      final now = DateTime.now().millisecondsSinceEpoch;
      final times = [
        for (final setup in visibleRuleSlots) ...[
          ruleAt(data, setup)['until'],
          ruleAt(data, setup)['allow'],
        ],
      ].whereType<int>().where((value) => value > now).toList()..sort();
      if (times.isNotEmpty) {
        expiry = Timer(Duration(milliseconds: times.first - now + 1), refresh);
      }
    } on Exception {
      if (mounted && ticket == revision) setState(() => problem = true);
    }
  }

  Future<void> action(String method, [Map<String, dynamic>? args]) async {
    if (busy) return;
    HapticFeedback.selectionClick();
    setState(() => busy = true);
    try {
      await OpeningRule.channel.invokeMethod<void>(method, args);
      if (widget.closeOnSave && (method == 'schedule' || method == 'start')) {
        if (mounted) Navigator.of(context).pop();
        return;
      }
      await refresh();
    } on Exception {
      if (mounted) setState(() => problem = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Map<String, dynamic> get config => {
    'targets': selected.toList(),
    'sched': scheduleOn,
    'days': daysMask,
    'from': fromMin,
    'to': toMin,
    'limit': limit,
    'opens': opens,
  };

  Future<void> chooseBreak([RuleSetup? setup]) async {
    final selectedSetup = setup ?? widget.setup;
    final duration = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => BreakIntervention(
          targetLabel: ruleAt(status, selectedSetup)['label'] as String?,
        ),
      ),
    );
    if (duration != null && mounted) {
      await action('break', {'minutes': duration, 'slot': selectedSetup.slot});
    }
  }

  Future<void> pickTime(bool start) async {
    final value = start ? fromMin : toMin;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: value ~/ 60, minute: value % 60),
    );
    if (picked != null && mounted) {
      setState(() {
        final minutes = picked.hour * 60 + picked.minute;
        if (start) {
          fromMin = minutes;
        } else {
          toMin = minutes;
        }
      });
    }
  }

  String minutesLabel(int value) =>
      TimeOfDay(hour: value ~/ 60, minute: value % 60).format(context);

  String setupTitle(AppLocalizations words, RuleSetup setup) => switch (setup) {
    RuleSetup.custom => words.blockCustom,
    RuleSetup.instant => words.blockInstant,
    RuleSetup.daily => words.blockDaily,
    RuleSetup.bedtime => words.blockBedtime,
  };

  Future<void> openEditor(RuleSetup setup) async {
    final words = AppLocalizations.of(context)!;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(title: Text(setupTitle(words, setup))),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                OpeningRule(
                  setup: setup,
                  closeOnSave: true,
                  savedLists: widget.savedLists,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (mounted) refresh();
  }

  Future<void> saveSetup(bool instant) async {
    final configured = ruleIsSaved(
      ruleAt(status, widget.setup),
      DateTime.now().millisecondsSinceEpoch,
    );
    if (widget.closeOnSave && configured) {
      final words = AppLocalizations.of(context)!;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(words.blockReplace),
          content: Text(words.blockReplaceOnly),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(words.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(words.blockReplaceAction),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    await (instant
        ? action('start', {
            'targets': selected.toList(),
            'slot': widget.setup.slot,
          })
        : action('schedule', {...config, 'slot': widget.setup.slot}));
  }

  String scheduleDays(int mask, AppLocalizations words) {
    if (mask == 0 || mask == 0x7f) return words.ruleEveryDay;
    final days = MaterialLocalizations.of(context).narrowWeekdays;
    return [
      for (var i = 0; i < 7; i++)
        if ((mask & (1 << i)) != 0) days[i],
    ].join(' ');
  }

  Widget setupCard(RuleSetup setup, IconData icon, String description) {
    final words = AppLocalizations.of(context)!;
    final title = setupTitle(words, setup);
    final isSaved =
        setup != RuleSetup.instant &&
        ruleIsSaved(
          ruleAt(status, setup),
          DateTime.now().millisecondsSinceEpoch,
        ) &&
        (ruleAt(status, setup)['until'] as int? ?? 0) == 0;
    return Card(
      margin: const EdgeInsets.only(top: 8),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: Icon(icon),
        title: Text(isSaved ? words.blockEdit(title) : title),
        subtitle: Text(description),
        trailing: const Icon(Icons.chevron_right),
        onTap: status == null || busy ? null : () => openEditor(setup),
      ),
    );
  }

  Widget savedCard(RuleSetup setup, Map<String, dynamic> rule, int now) {
    final words = AppLocalizations.of(context)!;
    final connected = status?['connected'] == true;
    final usageOff = status?['hasUsageAccess'] == false;
    final timerEnd = rule['until'] as int? ?? 0;
    final breakEnd = rule['allow'] as int? ?? 0;
    final scheduled = rule['sched'] == true;
    final limit = rule['limit'] as int? ?? 0;
    final cap = rule['opens'] as int? ?? 0;
    final title = setupTitle(words, timerEnd > now ? RuleSetup.instant : setup);
    String wallClock(int value) => TimeOfDay.fromDateTime(
      DateTime.fromMillisecondsSinceEpoch(value),
    ).format(context);
    return Card(
      key: ValueKey('rule-${setup.slot}'),
      margin: const EdgeInsets.only(top: 8),
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            Text(rule['label'] as String? ?? ''),
            if (timerEnd > now) Text('${words.armed} · ${wallClock(timerEnd)}'),
            if (scheduled)
              Text(
                words.ruleScheduleLine(
                  scheduleDays(rule['days'] as int? ?? 0, words),
                  minutesLabel(rule['from'] as int? ?? 0),
                  minutesLabel(rule['to'] as int? ?? 0),
                ),
              ),
            if (limit > 0) Text(words.limitValue(limit)),
            if (cap > 0) Text(words.opensValue(cap)),
            if (breakEnd > now) Text('${words.onBreak} ${wallClock(breakEnd)}'),
            if (limit > 0 && usageOff) ...[
              Text(words.blockNeedsUsage),
              TextButton(
                onPressed: busy ? null : () => action('usageSettings'),
                child: Text(words.usageSettings),
              ),
            ],
            Wrap(
              spacing: 8,
              children: [
                if (connected &&
                    !problem &&
                    breakEnd <= now &&
                    (timerEnd > now ||
                        scheduled ||
                        (limit > 0 && !usageOff) ||
                        cap > 0))
                  TextButton(
                    onPressed: busy ? null : () => chooseBreak(setup),
                    child: Text(words.breakChoose),
                  ),
                TextButton(
                  onPressed: busy || problem
                      ? null
                      : () => action('end', {'slot': setup.slot}),
                  child: Text(words.endRule),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context)!;
    final now = DateTime.now().millisecondsSinceEpoch;
    final rule = ruleAt(status, widget.setup);
    final savedSlots = visibleRuleSlots
        .where((setup) => ruleIsSaved(ruleAt(status, setup), now))
        .toList();
    final until = rule['until'] as int? ?? 0;
    final allow = rule['allow'] as int? ?? 0;
    final live = until > now;
    final onBreakNow = allow > now;
    final connected = status?['connected'] == true;
    final savedSched = rule['sched'] == true;
    final savedLimit = rule['limit'] as int? ?? 0;
    final savedOpens = rule['opens'] as int? ?? 0;
    final usageOff = status?['hasUsageAccess'] == false;
    final configured = ruleIsSaved(rule, now);
    String time(int value) => TimeOfDay.fromDateTime(
      DateTime.fromMillisecondsSinceEpoch(value),
    ).format(context);
    final label = !OpeningRule.supported
        ? words.ruleUnsupported
        : problem
        ? words.ruleError
        : status == null
        ? words.checking
        : widget.edit != null && savedSlots.isNotEmpty
        ? words.blockCount(savedSlots.length)
        : !configured
        ? words.noRule
        : !connected
        ? '${rule["label"]} · ${words.disconnected}'
        : onBreakNow
        ? '${rule["label"]} · ${words.onBreak} · ${time(allow)}'
        : live
        ? '${rule["label"]} · ${words.armed} · ${time(until)}'
        : savedSched
        ? '${rule["label"]} · ${words.ruleScheduled}'
        : savedLimit > 0
        ? '${rule["label"]} · ${usageOff ? words.usageRequired : words.ruleLimited}'
        : '${rule["label"]} · ${words.ruleConfigured}';

    final validSchedule = !scheduleOn || fromMin != toMin;
    final ready = connected && selected.isNotEmpty && !busy && !problem;
    final custom = widget.setup == RuleSetup.custom;
    final instant = widget.setup == RuleSetup.instant;
    final bedtime = widget.setup == RuleSetup.bedtime;
    final daily = widget.setup == RuleSetup.daily;
    final canSave =
        ready &&
        validSchedule &&
        (limit == 0 || !usageOff) &&
        (scheduleOn || limit > 0 || opens > 0);
    final canEdit =
        connected && apps.isNotEmpty && (widget.closeOnSave || !live);
    if (widget.overview) {
      if (!OpeningRule.supported) return Text(words.ruleUnsupported);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            words.blockCurrent,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (status == null && !problem) Text(words.checking),
          if (status != null && savedSlots.isEmpty && !problem)
            Text(words.noRule),
          for (final setup in savedSlots)
            savedCard(setup, ruleAt(status, setup), now),
          if (savedSlots.isNotEmpty && !connected) Text(words.ruleServiceOff),
          if (problem) TextButton(onPressed: refresh, child: Text(words.retry)),
          if (!connected && status != null) ...[
            const SizedBox(height: 8),
            Text(words.ruleExplain),
            OutlinedButton(
              onPressed: busy ? null : () => action('settings'),
              child: Text(words.consentRule),
            ),
          ],
          const SizedBox(height: 12),
          Text(words.blockTogether),
          setupCard(
            RuleSetup.instant,
            Icons.bolt_rounded,
            words.blockInstantHint,
          ),
          setupCard(
            RuleSetup.daily,
            Icons.hourglass_bottom_rounded,
            words.blockDailyHint,
          ),
          setupCard(
            RuleSetup.bedtime,
            Icons.bedtime_outlined,
            words.blockBedtimeHint,
          ),
          setupCard(
            RuleSetup.custom,
            Icons.tune_rounded,
            words.blockCustomHint,
          ),
          if (connected)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(words.ruleShowPause),
              subtitle: Text(words.ruleShowPauseExplain),
              value: status?['autoPrompt'] == true,
              onChanged: busy
                  ? null
                  : (enabled) => action('autoPrompt', {'enabled': enabled}),
            ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        if (widget.edit != null) ...[
          FilledButton(onPressed: widget.edit, child: Text(words.manageRules)),
          if (savedSlots.isNotEmpty && !connected)
            Text(
              words.ruleServiceOff,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontWeight: FontWeight.w700,
              ),
            ),
        ] else if (OpeningRule.supported) ...[
          Text(words.ruleExplain),
          if (problem) TextButton(onPressed: refresh, child: Text(words.retry)),
          if (!connected)
            OutlinedButton(
              onPressed: busy ? null : () => action('settings'),
              child: Text(words.consentRule),
            ),
          if (connected && apps.isEmpty && status != null) Text(words.noApps),
          if (canEdit) ...[
            const SizedBox(height: 4),
            Text(
              words.pickApps,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            if (widget.savedLists.isNotEmpty)
              SavedAppListMenu(
                lists: widget.savedLists,
                available: apps.keys.toSet(),
                onApply: (targets) => setState(() => selected = targets),
              ),
            for (final entry in apps.entries)
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: selected.contains(entry.key),
                title: Text(entry.value, overflow: TextOverflow.ellipsis),
                subtitle: usageByApp[entry.key] != null
                    ? Text('${usageByApp[entry.key]} ${words.minsToday}')
                    : null,
                onChanged: (on) => setState(() {
                  if (on == true) {
                    selected.add(entry.key);
                  } else {
                    selected.remove(entry.key);
                  }
                }),
              ),
            const Divider(),
            if (custom)
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                value: scheduleOn,
                title: Text(words.scheduleOn),
                subtitle: Text(words.scheduleExplain),
                onChanged: (on) => setState(() => scheduleOn = on),
              ),
            if ((custom && scheduleOn) || bedtime) ...[
              Wrap(
                spacing: 6,
                children: [
                  for (var day = 0; day < 7; day++)
                    FilterChip(
                      label: Text(
                        MaterialLocalizations.of(context).narrowWeekdays[day],
                      ),
                      selected: daysMask == 0 || (daysMask & (1 << day)) != 0,
                      onSelected: (on) => setState(() {
                        // An empty mask means "every day"; materialise it the
                        // first time the user deselects a day.
                        if (daysMask == 0) daysMask = 0x7f;
                        final updated = on
                            ? daysMask | (1 << day)
                            : daysMask & ~(1 << day);
                        if (updated != 0) daysMask = updated;
                      }),
                    ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => pickTime(true),
                      child: Text(
                        '${words.fromLabel} ${minutesLabel(fromMin)}',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => pickTime(false),
                      child: Text('${words.toLabel} ${minutesLabel(toMin)}'),
                    ),
                  ),
                ],
              ),
              if (!validSchedule) Text(words.blockDistinctTimes),
            ],
            if (custom || daily) ...[
              const Divider(),
              Text(
                words.dailyLimitTitle,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(words.dailyLimitExplain),
              Wrap(
                spacing: 8,
                children: [
                  for (final value in [if (custom) 0, 15, 30, 60, 120])
                    ChoiceChip(
                      label: Text(
                        value == 0 ? words.off : words.limitValue(value),
                      ),
                      selected: limit == value,
                      onSelected: (_) => setState(() => limit = value),
                    ),
                ],
              ),
              if (limit > 0 && usageOff) ...[
                Text(words.blockNeedsUsage),
                OutlinedButton(
                  onPressed: busy ? null : () => action('usageSettings'),
                  child: Text(words.usageSettings),
                ),
              ],
            ],
            if (custom) ...[
              const SizedBox(height: 8),
              Text(
                words.unlockTitle,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(words.unlockExplain),
              Wrap(
                spacing: 8,
                children: [
                  for (final value in [0, 1, 3, 5])
                    ChoiceChip(
                      label: Text(
                        value == 0 ? words.off : words.opensValue(value),
                      ),
                      selected: opens == value,
                      onSelected: (_) => setState(() => opens = value),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            if (!instant)
              FilledButton(
                onPressed: canSave ? () => saveSetup(false) : null,
                child: Text(words.saveRule),
              ),
            if (instant || (custom && !widget.closeOnSave))
              OutlinedButton(
                onPressed: ready ? () => saveSetup(true) : null,
                child: Text(words.restrictNow),
              ),
          ],
          if (connected && !widget.closeOnSave)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(words.ruleShowPause),
              subtitle: Text(words.ruleShowPauseExplain),
              value: status?['autoPrompt'] == true,
              onChanged: busy
                  ? null
                  : (enabled) => action('autoPrompt', {'enabled': enabled}),
            ),
          if (!widget.closeOnSave &&
              connected &&
              (live || savedSched || savedLimit > 0 || savedOpens > 0) &&
              !onBreakNow)
            OutlinedButton(
              onPressed: busy ? null : chooseBreak,
              child: Text(words.breakChoose),
            ),
          if (configured && !widget.closeOnSave)
            TextButton(
              onPressed: busy ? null : () => action('end'),
              child: Text(words.endRule),
            ),
          if ((rule['last'] as int? ?? 0) > 0)
            Text('${words.lastRedirect} ${time(rule["last"] as int)}'),
        ],
      ],
    );
  }
}
