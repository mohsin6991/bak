import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../brain/brain.dart';
import '../focus/book.dart';
import '../l10n/app_localizations.dart';

class DayTime {
  const DayTime(this.date, this.focusMinutes, this.distractingMinutes);

  final DateTime date;
  final int focusMinutes;
  final int? distractingMinutes;
}

/// Use local calendar dates, rather than subtracting 24 hours over DST.
List<DayTime> recentTimeStats(FocusBook book, DateTime today) {
  final focusMs = <String, int>{};
  for (final session in book.history) {
    final end = session['end'];
    final actual = session['actual'];
    if (end is! int || actual is! int || actual < 0) continue;
    final key = brainDayKey(DateTime.fromMillisecondsSinceEpoch(end));
    focusMs.update(key, (total) => total + actual, ifAbsent: () => actual);
  }
  final recorded = book.days;
  return List.generate(7, (index) {
    final date = DateTime(today.year, today.month, today.day - 6 + index);
    final key = brainDayKey(date);
    final day = recorded[key];
    final minutes = day is Map ? day['rot'] : null;
    return DayTime(
      date,
      (focusMs[key] ?? 0) ~/ Duration.millisecondsPerMinute,
      minutes is int && minutes >= 0 ? minutes : null,
    );
  });
}

class TimeStats extends StatefulWidget {
  const TimeStats({super.key, required this.book});

  final FocusBook book;

  @override
  State<TimeStats> createState() => _TimeStatsState();
}

class _TimeStatsState extends State<TimeStats> {
  bool showFocus = false;
  int selected = 6;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context)!;
    final calendar = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final days = recentTimeStats(widget.book, DateTime.now());
    final values = [
      for (final day in days)
        showFocus ? day.focusMinutes : day.distractingMinutes,
    ];
    final recorded = values.whereType<int>().toList();
    final top = recorded.fold(1, math.max);
    final average = recorded.isEmpty
        ? null
        : (recorded.fold(0, (sum, value) => sum + value) / recorded.length)
              .round();
    String time(int? minutes) => minutes == null
        ? words.statsNotRecorded
        : words.statsDuration(minutes ~/ 60, minutes % 60);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                ChoiceChip(
                  label: Text(words.statsDistracting),
                  selected: !showFocus,
                  onSelected: (_) => setState(() => showFocus = false),
                ),
                ChoiceChip(
                  label: Text(words.statsFocus),
                  selected: showFocus,
                  onSelected: (_) => setState(() => showFocus = true),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              time(values[selected]),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(calendar.formatFullDate(days[selected].date)),
            const SizedBox(height: 16),
            Text(words.statsWeek, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < days.length; i++)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: selected == i,
                      label:
                          '${calendar.formatFullDate(days[i].date)}, ${time(values[i])}',
                      excludeSemantics: true,
                      child: InkWell(
                        key: ValueKey('stats-day-$i'),
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => setState(() => selected = i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 3,
                            vertical: 8,
                          ),
                          child: Column(
                            children: [
                              SizedBox(
                                height: 60,
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: Container(
                                    height: values[i] == null
                                        ? 4
                                        : math.max(
                                            6.0,
                                            58.0 * values[i]! / top,
                                          ),
                                    decoration: BoxDecoration(
                                      color: values[i] == null
                                          ? colors.outlineVariant
                                          : selected == i
                                          ? colors.primary
                                          : colors.secondaryContainer,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  calendar.narrowWeekdays[days[i].date.weekday %
                                      7],
                                  style: theme.textTheme.labelMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            if (average != null)
              Text(words.statsAverage(time(average), recorded.length)),
            if (!showFocus) Text(words.statsCoverage),
          ],
        ),
      ),
    );
  }
}
