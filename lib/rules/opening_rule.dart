import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/app_localizations.dart';
import 'break_intervention.dart';

/// Lets the user build an opening rule over one or more distracting apps and
/// shows its live state. A rule can block by an immediate 15-minute timer, a
/// daily time-of-day schedule, a per-app daily time limit, and/or a daily cap
/// on opens. Enforcement lives in the Android [OpeningGuard] accessibility
/// service; this widget only configures it over a method channel.
enum RuleSetup { custom, instant, daily, bedtime }

class OpeningRule extends StatefulWidget {
  const OpeningRule({
    super.key,
    this.edit,
    this.overview = false,
    this.setup = RuleSetup.custom,
    this.closeOnSave = false,
  });
  final bool overview;
  final RuleSetup setup;
  final bool closeOnSave;
  final VoidCallback? edit;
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
      if (data == null) throw StateError('Missing Android rule status');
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
          final saved = (data['targets'] as List?)?.cast<String>() ?? const [];
          selected = saved.toSet();
          scheduleOn = data['sched'] == true;
          daysMask = data['days'] as int? ?? 0;
          fromMin = data['from'] as int? ?? fromMin;
          toMin = data['to'] as int? ?? toMin;
          limit = data['limit'] as int? ?? 0;
          opens = data['opens'] as int? ?? 0;
          switch (widget.setup) {
            case RuleSetup.custom:
            case RuleSetup.instant:
              break;
            case RuleSetup.daily:
              scheduleOn = false;
              limit = [15, 30, 60, 120].contains(limit) ? limit : 30;
              opens = 0;
            case RuleSetup.bedtime:
              daysMask = 0;
              fromMin = 22 * 60;
              toMin = 7 * 60;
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
        data['until'],
        data['allow'],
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

  Future<void> chooseBreak() async {
    final duration = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) =>
            BreakIntervention(targetLabel: status?['label'] as String?),
      ),
    );
    if (duration != null && mounted) {
      await action('break', {'minutes': duration});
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
              children: [OpeningRule(setup: setup, closeOnSave: true)],
            ),
          ),
        ),
      ),
    );
    if (mounted) refresh();
  }

  Future<void> saveSetup(bool instant) async {
    final configured = (status?['targets'] as List?)?.isNotEmpty == true;
    if (widget.closeOnSave && configured) {
      final words = AppLocalizations.of(context)!;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(words.blockReplace),
          content: Text(words.blockSingle),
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
        ? action('start', {'targets': selected.toList()})
        : action('schedule', config));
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
    return Card(
      margin: const EdgeInsets.only(top: 8),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: Icon(icon),
        title: Text(setupTitle(words, setup)),
        subtitle: Text(description),
        trailing: const Icon(Icons.chevron_right),
        onTap: status == null || busy ? null : () => openEditor(setup),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context)!;
    final now = DateTime.now().millisecondsSinceEpoch;
    final until = status?['until'] as int? ?? 0;
    final allow = status?['allow'] as int? ?? 0;
    final targets = (status?['targets'] as List?) ?? const [];
    final live = until > now;
    final onBreakNow = allow > now;
    final connected = status?['connected'] == true;
    final savedSched = status?['sched'] == true;
    final savedLimit = status?['limit'] as int? ?? 0;
    final savedOpens = status?['opens'] as int? ?? 0;
    final usageOff = status?['hasUsageAccess'] == false;
    final configured =
        targets.isNotEmpty &&
        (live || savedSched || savedLimit > 0 || savedOpens > 0);
    String time(int value) => TimeOfDay.fromDateTime(
      DateTime.fromMillisecondsSinceEpoch(value),
    ).format(context);
    final label = !OpeningRule.supported
        ? words.ruleUnsupported
        : problem
        ? words.ruleError
        : status == null
        ? words.checking
        : !configured
        ? words.noRule
        : !connected
        ? '${status?["label"]} · ${words.disconnected}'
        : onBreakNow
        ? '${status?["label"]} · ${words.onBreak} · ${time(allow)}'
        : live
        ? '${status?["label"]} · ${words.armed} · ${time(until)}'
        : savedSched
        ? '${status?["label"]} · ${words.ruleScheduled}'
        : savedLimit > 0
        ? '${status?["label"]} · ${usageOff ? words.usageRequired : words.ruleLimited}'
        : '${status?["label"]} · ${words.ruleConfigured}';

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
      final scheme = Theme.of(context).colorScheme;
      final qualifier = <String>[
        if (live && connected && !onBreakNow) words.ruleImmediate,
        if (savedSched)
          words.ruleScheduleLine(
            scheduleDays(status?['days'] as int? ?? 0, words),
            minutesLabel(status?['from'] as int? ?? 0),
            minutesLabel(status?['to'] as int? ?? 0),
          ),
        if (savedLimit > 0) words.limitValue(savedLimit),
        if (savedOpens > 0) words.opensValue(savedOpens),
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.secondaryContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    words.blockCurrent,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(label),
                  if (configured && qualifier.isNotEmpty)
                    Text(qualifier.join(' · ')),
                  if (configured && !connected) Text(words.ruleServiceOff),
                  if (savedLimit > 0 && usageOff) ...[
                    Text(words.blockNeedsUsage),
                    TextButton(
                      onPressed: busy ? null : () => action('usageSettings'),
                      child: Text(words.usageSettings),
                    ),
                  ],
                  if (connected &&
                      (live ||
                          savedSched ||
                          (savedLimit > 0 && !usageOff) ||
                          savedOpens > 0) &&
                      !onBreakNow)
                    TextButton(
                      onPressed: busy ? null : chooseBreak,
                      child: Text(words.breakChoose),
                    ),
                  if (configured)
                    TextButton(
                      onPressed: busy ? null : () => action('end'),
                      child: Text(words.endRule),
                    ),
                ],
              ),
            ),
          ),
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
          Text(words.blockSingle),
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
          if (configured && !connected)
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
          if ((status?['last'] ?? 0) > 0)
            Text('${words.lastRedirect} ${time(status!["last"])}'),
        ],
      ],
    );
  }
}
