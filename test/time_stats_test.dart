import 'package:bak/brain/brain.dart';
import 'package:bak/focus/book.dart';
import 'package:bak/l10n/app_localizations.dart';
import 'package:bak/stats/time_stats.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('week uses local calendar dates and keeps missing usage separate', () {
    final today = DateTime(2026, 1, 2);
    final yesterday = DateTime(2026, 1, 1);
    final book = FocusBook((_) {}, now: () => today.millisecondsSinceEpoch)
      ..write({
        'history': [
          {'end': yesterday.millisecondsSinceEpoch, 'actual': 660000},
          {'end': yesterday.millisecondsSinceEpoch, 'actual': 240000},
        ],
        'days': {
          brainDayKey(today): {'rot': 0},
          brainDayKey(yesterday): {'rot': 30},
        },
      });
    final week = recentTimeStats(book, today);
    expect(week.first.date, DateTime(2025, 12, 27));
    expect(week.last.distractingMinutes, 0);
    expect(week[5].distractingMinutes, 30);
    expect(week[4].distractingMinutes, isNull);
    expect(week[5].focusMinutes, 15);
  });

  testWidgets('selects a day and switches to focus history', (tester) async {
    final today = DateTime.now();
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final book = FocusBook((_) {}, now: () => today.millisecondsSinceEpoch)
      ..write({
        'history': [
          {'end': yesterday.millisecondsSinceEpoch, 'actual': 720000},
        ],
        'days': {
          brainDayKey(yesterday): {'rot': 40},
        },
      });
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: SingleChildScrollView(child: TimeStats(book: book)),
        ),
      ),
    );
    expect(find.text('Not recorded'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('stats-day-5')));
    await tester.pumpAndSettle();
    expect(find.text('40m'), findsOneWidget);
    expect(find.text('Average: 40m across 1 recorded day'), findsOneWidget);
    await tester.tap(find.text('Focus time'));
    await tester.pumpAndSettle();
    expect(find.text('12m'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
