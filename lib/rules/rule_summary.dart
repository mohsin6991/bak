import 'dart:async';
import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import 'opening_rule.dart';

/// Read-only snapshot of the saved opening rules for the Activity tab: which
/// apps are covered and by what (immediate timer, schedule, daily time limit,
/// open cap), plus a warning when the accessibility service is off. Reads the
/// same native status the editor writes; it never changes the rule.
class RuleSummary extends StatefulWidget {
  const RuleSummary({super.key});
  @override
  State<RuleSummary> createState() => _RuleSummaryState();
}

class _RuleSummaryState extends State<RuleSummary> with WidgetsBindingObserver {
  Map<String, dynamic>? status;
  Timer? expiry;
  int revision = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (OpeningRule.supported) refresh();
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
      if (!mounted || ticket != revision) return;
      setState(() => status = data);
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
      // Leave the last known summary in place on a transient failure.
    }
  }

  String _daysLabel(int mask, AppLocalizations words) {
    if (mask == 0 || mask == 0x7f) return words.ruleEveryDay;
    return [
      for (var day = 0; day < 7; day++)
        if ((mask & (1 << day)) != 0) OpeningRule.weekdays[day],
    ].join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context)!;
    if (!OpeningRule.supported) return Text(words.ruleUnsupported);
    if (status == null) return Text(words.checking);
    final now = DateTime.now().millisecondsSinceEpoch;
    final rules = visibleRuleSlots
        .map((setup) => ruleAt(status, setup))
        .where((rule) => ruleIsSaved(rule, now))
        .toList();
    if (rules.isEmpty) return Text(words.ruleNone);
    final connected = status?['connected'] == true;
    String minutes(int value) =>
        TimeOfDay(hour: value ~/ 60, minute: value % 60).format(context);
    final muted = TextStyle(color: Theme.of(context).hintColor);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final rule in rules) ...[
          Text(
            rule['label'] as String? ?? '',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          if ((rule['until'] as int? ?? 0) > now)
            Text('· ${words.ruleImmediate}', style: muted),
          if (rule['sched'] == true)
            Text(
              '· ${words.ruleScheduleLine(_daysLabel(rule["days"] as int? ?? 0, words), minutes(rule["from"] as int? ?? 0), minutes(rule["to"] as int? ?? 0))}',
              style: muted,
            ),
          if ((rule['limit'] as int? ?? 0) > 0)
            Text('· ${words.limitValue(rule["limit"] as int)}', style: muted),
          if ((rule['opens'] as int? ?? 0) > 0)
            Text('· ${words.opensValue(rule["opens"] as int)}', style: muted),
        ],
        if (status?['hasUsageAccess'] == false &&
            rules.any((rule) => (rule['limit'] as int? ?? 0) > 0))
          Text(words.blockNeedsUsage),
        if (!connected)
          Text(
            words.ruleServiceOff,
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontWeight: FontWeight.w700,
            ),
          ),
      ],
    );
  }
}
