import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/app_localizations.dart';

/// Lets the user build an opening rule over one or more distracting apps and
/// shows its live state. A rule can block by an immediate 15-minute timer, a
/// daily time-of-day schedule, a per-app daily time limit, and/or a daily cap
/// on opens. Enforcement lives in the Android [OpeningGuard] accessibility
/// service; this widget only configures it over a method channel.
class OpeningRule extends StatefulWidget {
  const OpeningRule({super.key, this.edit});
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
      final options = widget.edit == null
          ? await OpeningRule.channel.invokeMapMethod<String, String>('apps')
          : null;
      final usage = widget.edit == null
          ? await OpeningRule.channel.invokeMapMethod<String, int>('appUsage')
          : null;
      if (!mounted || ticket != revision) return;
      setState(() {
        status = data;
        apps = options ?? {};
        usageByApp = usage ?? {};
        // Seed the draft from the saved rule the first time we learn it, so an
        // existing rule opens ready to edit without clobbering later edits.
        if (!seeded && data != null) {
          seeded = true;
          final saved = (data['targets'] as List?)?.cast<String>() ?? const [];
          selected = saved.toSet();
          scheduleOn = data['sched'] == true;
          daysMask = data['days'] as int? ?? 0;
          fromMin = data['from'] as int? ?? fromMin;
          toMin = data['to'] as int? ?? toMin;
          limit = data['limit'] as int? ?? 0;
          opens = data['opens'] as int? ?? 0;
        }
        selected.removeWhere(
          (key) => apps.isNotEmpty && !apps.containsKey(key),
        );
        problem = false;
      });
      expiry?.cancel();
      final now = DateTime.now().millisecondsSinceEpoch;
      final times = [
        data?['until'],
        data?['allow'],
      ].whereType<int>().where((value) => value > now).toList()..sort();
      if (times.isNotEmpty)
        expiry = Timer(Duration(milliseconds: times.first - now + 1), refresh);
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

  Future<void> chooseBreak(AppLocalizations words) async {
    final duration = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          children: [
            Text(
              words.breakTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(words.breakPrompt),
            const SizedBox(height: 8),
            for (final minutes in [1, 5, 10, 15, 30])
              ListTile(
                title: Text(words.breakDuration(minutes)),
                onTap: () => Navigator.pop(context, minutes),
              ),
          ],
        ),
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
    if (picked != null)
      setState(() {
        final minutes = picked.hour * 60 + picked.minute;
        if (start) {
          fromMin = minutes;
        } else {
          toMin = minutes;
        }
      });
  }

  String minutesLabel(int value) =>
      TimeOfDay(hour: value ~/ 60, minute: value % 60).format(context);

  /// One-tap bedtime rule: block every eligible app, every night, 22:00–07:00.
  Future<void> windDown() async {
    if (apps.isEmpty) return;
    setState(() {
      selected = apps.keys.toSet();
      scheduleOn = true;
      daysMask = 0; // every day
      fromMin = 22 * 60;
      toMin = 7 * 60;
      limit = 0;
      opens = 0;
    });
    await action('schedule', config);
  }

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context)!;
    final now = DateTime.now().millisecondsSinceEpoch;
    final until = status?['until'] as int? ?? 0;
    final allow = status?['allow'] as int? ?? 0;
    final targets = (status?['targets'] as List?) ?? const [];
    final configured = targets.isNotEmpty;
    final live = until > now;
    final onBreakNow = allow > now;
    final connected = status?['connected'] == true;
    final savedSched = status?['sched'] == true;
    final savedLimit = status?['limit'] as int? ?? 0;
    final savedOpens = status?['opens'] as int? ?? 0;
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
        ? '${status?["label"]} · ${words.ruleLimited}'
        : savedOpens > 0
        ? '${status?["label"]} · ${words.ruleConfigured}'
        : '${status?["label"]} · ${words.ruleConfigured}';

    final ready = connected && selected.isNotEmpty && !busy;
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
          if (connected && apps.isNotEmpty && !live) ...[
            const SizedBox(height: 4),
            OutlinedButton.icon(
              onPressed: busy ? null : windDown,
              icon: const Icon(Icons.bedtime_outlined),
              label: Text(words.windDownPreset),
            ),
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
            SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              value: scheduleOn,
              title: Text(words.scheduleOn),
              subtitle: Text(words.scheduleExplain),
              onChanged: (on) => setState(() => scheduleOn = on),
            ),
            if (scheduleOn) ...[
              Wrap(
                spacing: 6,
                children: [
                  for (var day = 0; day < 7; day++)
                    FilterChip(
                      label: Text(OpeningRule.weekdays[day]),
                      selected: daysMask == 0 || (daysMask & (1 << day)) != 0,
                      onSelected: (on) => setState(() {
                        // An empty mask means "every day"; materialise it the
                        // first time the user deselects a day.
                        if (daysMask == 0) daysMask = 0x7f;
                        daysMask = on
                            ? daysMask | (1 << day)
                            : daysMask & ~(1 << day);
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
            ],
            const Divider(),
            Text(
              words.dailyLimitTitle,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            Text(words.dailyLimitExplain),
            Wrap(
              spacing: 8,
              children: [
                for (final value in [0, 15, 30, 60, 120])
                  ChoiceChip(
                    label: Text(
                      value == 0 ? words.off : words.limitValue(value),
                    ),
                    selected: limit == value,
                    onSelected: (_) => setState(() => limit = value),
                  ),
              ],
            ),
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
            const SizedBox(height: 8),
            FilledButton(
              onPressed: ready ? () => action('schedule', config) : null,
              child: Text(words.saveRule),
            ),
            OutlinedButton(
              onPressed: ready
                  ? () => action('start', {'targets': selected.toList()})
                  : null,
              child: Text(words.restrictNow),
            ),
          ],
          if (connected &&
              (live || savedSched || savedLimit > 0 || savedOpens > 0) &&
              !onBreakNow)
            OutlinedButton(
              onPressed: busy ? null : () => chooseBreak(words),
              child: Text(words.breakChoose),
            ),
          if (configured)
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
