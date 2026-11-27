import 'package:bak/brain/brain.dart';
import 'package:bak/focus/book.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a fresh day with no brainrot is fully healthy', () {
    const brain = Brain(brainrotMinutes: 0, focusMinutes: 0);
    expect(brain.health, 100);
    expect(brain.rot, 0);
    expect(brain.tier, BrainTier.sharp);
  });

  test('brainrot minutes drain health toward collapse', () {
    expect(const Brain(brainrotMinutes: 30, focusMinutes: 0).health, 75);
    expect(const Brain(brainrotMinutes: 60, focusMinutes: 0).tier, BrainTier.okay);
    expect(const Brain(brainrotMinutes: 90, focusMinutes: 0).tier, BrainTier.foggy);
    expect(const Brain(brainrotMinutes: 120, focusMinutes: 0).health, 0);
    expect(const Brain(brainrotMinutes: 200, focusMinutes: 0).tier, BrainTier.rotted);
  });

  test('focus minutes heal, and health never leaves 0..100', () {
    expect(const Brain(brainrotMinutes: 60, focusMinutes: 10).health, 70);
    expect(const Brain(brainrotMinutes: 0, focusMinutes: 50).health, 100);
    expect(const Brain(brainrotMinutes: 240, focusMinutes: 0).rot, 1);
  });

  group('healthy streak', () {
    final today = DateTime(2026, 11, 20);
    String key(int offset) =>
        brainDayKey(today.subtract(Duration(days: offset)));

    test('counts consecutive recorded days under budget, ending today', () {
      final days = {
        key(0): {'rot': 10, 'focus': 0},
        key(1): {'rot': 40, 'focus': 0},
        key(2): {'rot': 5, 'focus': 0},
      };
      expect(healthyStreak(days, 45, today), 3);
    });

    test('a day over budget breaks the streak', () {
      final days = {
        key(0): {'rot': 10, 'focus': 0},
        key(1): {'rot': 90, 'focus': 0}, // blew the budget
        key(2): {'rot': 5, 'focus': 0},
      };
      expect(healthyStreak(days, 45, today), 1);
    });

    test('a missing earlier day stops the run (no record, no credit)', () {
      final days = {
        key(0): {'rot': 10, 'focus': 0},
        // key(1) missing
        key(2): {'rot': 5, 'focus': 0},
      };
      expect(healthyStreak(days, 45, today), 1);
    });

    test('a brand-new user has no streak claim beyond today', () {
      expect(healthyStreak(const {}, 45, today), 1); // today, still clean
    });
  });

  group('recent brain days', () {
    final today = DateTime(2026, 11, 20);
    test('returns seven entries, oldest first, newest last', () {
      final list = recentBrainDays(const {}, today);
      expect(list.length, 7);
      expect(list.first.date, DateTime(2026, 11, 14));
      expect(list.last.date, today);
      expect(list.every((d) => !d.recorded), isTrue);
    });
  });

  test('FocusBook records and prunes per-day history, keeping the peak', () {
    String? stored;
    FocusBook open() => FocusBook(
          (value) => stored = value,
          now: () => 0,
          stored: stored,
        );
    var book = open();
    expect(book.recordDay('2026-11-20', rot: 10, focus: 5), isTrue);
    expect(book.recordDay('2026-11-20', rot: 4, focus: 2), isFalse); // lower
    book = open();
    expect(book.days['2026-11-20'], {'rot': 10, 'focus': 5});

    for (var d = 1; d <= 40; d++) {
      book.recordDay('2026-10-${d.toString().padLeft(2, '0')}', rot: d, focus: 0);
    }
    book = open();
    expect(book.days.length, 30); // pruned to the most recent 30
  });

  group('weekly recap', () {
    final today = DateTime(2026, 11, 20);
    String key(int offset) =>
        brainDayKey(today.subtract(Duration(days: offset)));

    test('aggregates totals, under-budget days and reports data', () {
      final days = {
        key(0): {'rot': 10, 'focus': 20}, // under budget
        key(1): {'rot': 90, 'focus': 0}, // over budget
        key(2): {'rot': 30, 'focus': 0}, // under budget
      };
      final recap = weeklyRecap(days, 45, today);
      expect(recap.rot, 130);
      expect(recap.focus, 20);
      expect(recap.recordedDays, 3);
      expect(recap.daysUnderBudget, 2);
      expect(recap.hasData, isTrue);
    });

    test('no recorded days yields an empty recap with a dash grade', () {
      final recap = weeklyRecap(const {}, 45, today);
      expect(recap.hasData, isFalse);
      expect(recap.recordedDays, 0);
      expect(recap.grade, '—');
    });
  });
}
