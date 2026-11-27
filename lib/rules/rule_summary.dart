import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/app_localizations.dart';
import 'opening_rule.dart';

/// Read-only snapshot of the current opening rule for the Activity tab: which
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
      final times = [data?['until'], data?['allow']]
          .whereType<int>()
          .where((value) => value > now)
          .toList()
        ..sort();
      if (times.isNotEmpty)
        expiry = Timer(Duration(milliseconds: times.first - now + 1), refresh);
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
    final targets = (status?['targets'] as List?) ?? const [];
    if (targets.isEmpty) return Text(words.ruleNone);
    final until = status?['until'] as int? ?? 0;
    final sched = status?['sched'] == true;
    final limit = status?['limit'] as int? ?? 0;
    final opens = status?['opens'] as int? ?? 0;
    final connected = status?['connected'] == true;
    String minutes(int value) =>
        TimeOfDay(hour: value ~/ 60, minute: value % 60).format(context);
    final muted = TextStyle(color: Theme.of(context).hintColor);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${status?["label"]}',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        if (until > now) Text('· ${words.ruleImmediate}', style: muted),
        if (sched)
          Text(
            '· ${words.ruleScheduleLine(_daysLabel(status?["days"] as int? ?? 0, words), minutes(status?["from"] as int? ?? 0), minutes(status?["to"] as int? ?? 0))}',
            style: muted,
          ),
        if (limit > 0) Text('· ${words.limitValue(limit)}', style: muted),
        if (opens > 0) Text('· ${words.opensValue(opens)}', style: muted),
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
