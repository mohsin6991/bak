/// Pure logic behind the decaying-brain deterrent (the Brainrot mechanic).
///
/// Health starts at 100. Time spent on distracting ("brainrot") apps today
/// drains it; completed focus minutes today heal it. Everything here is
/// derived/pure so it stays trivially testable; persistence lives in FocusBook.
class Brain {
  const Brain({required this.brainrotMinutes, required this.focusMinutes});

  /// Foreground minutes on distracting apps so far today.
  final int brainrotMinutes;

  /// Completed focus minutes recorded today.
  final int focusMinutes;

  /// Brainrot minutes that rot a full brain from 100 to 0.
  static const int collapse = 120;

  /// Health restored per completed focus minute.
  static const double healPerFocusMinute = 2.0;

  /// Default daily brainrot budget, in minutes.
  static const int defaultBudget = 45;

  /// 0..100, higher is healthier.
  double get health =>
      (100 - brainrotMinutes * (100 / collapse) + focusMinutes * healPerFocusMinute)
          .clamp(0, 100)
          .toDouble();

  /// 0 (healthy) .. 1 (fully rotted); drives the avatar.
  double get rot => 1 - health / 100;

  BrainTier get tier {
    final value = health;
    if (value >= 75) return BrainTier.sharp;
    if (value >= 50) return BrainTier.okay;
    if (value >= 25) return BrainTier.foggy;
    return BrainTier.rotted;
  }
}

enum BrainTier { sharp, okay, foggy, rotted }

/// Canonical local-day key, e.g. 2026-11-20.
String brainDayKey(DateTime date) =>
    '${date.year.toString().padLeft(4, "0")}-'
    '${date.month.toString().padLeft(2, "0")}-'
    '${date.day.toString().padLeft(2, "0")}';

int _rotFor(Map<String, dynamic> days, String key) {
  final record = days[key];
  return record is Map ? (record['rot'] as int? ?? 0) : 0;
}

int _focusFor(Map<String, dynamic> days, String key) {
  final record = days[key];
  return record is Map ? (record['focus'] as int? ?? 0) : 0;
}

/// Consecutive days, ending today, that stayed within [budget] brainrot
/// minutes. Today always counts while it is still under budget; earlier days
/// count only if BAK actually recorded them (a day with no record breaks the
/// run, since we can't claim a day the user never opened the app).
int healthyStreak(Map<String, dynamic> days, int budget, DateTime today) {
  var streak = 0;
  var cursor = DateTime(today.year, today.month, today.day);
  final todayKey = brainDayKey(cursor);
  while (true) {
    final key = brainDayKey(cursor);
    final isToday = key == todayKey;
    if (!isToday && !days.containsKey(key)) break;
    if (_rotFor(days, key) > budget) break;
    streak++;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return streak;
}

/// Health for each of the last [count] days, oldest first, for the trend chart.
List<BrainDay> recentBrainDays(
  Map<String, dynamic> days,
  DateTime today, {
  int count = 7,
}) {
  final result = <BrainDay>[];
  for (var offset = count - 1; offset >= 0; offset--) {
    final date = DateTime(today.year, today.month, today.day)
        .subtract(Duration(days: offset));
    final key = brainDayKey(date);
    final recorded = days.containsKey(key);
    final brain = Brain(
      brainrotMinutes: _rotFor(days, key),
      focusMinutes: _focusFor(days, key),
    );
    result.add(BrainDay(date: date, health: brain.health, recorded: recorded));
  }
  return result;
}

class BrainDay {
  const BrainDay({
    required this.date,
    required this.health,
    required this.recorded,
  });
  final DateTime date;
  final double health;
  final bool recorded;
}

/// A digest of the last [count] days for the weekly recap: totals, how many
/// recorded days stayed under budget, the best and worst recorded day, and the
/// average health that drives a letter grade. Derived purely from stored days.
class WeeklyRecap {
  const WeeklyRecap({
    required this.rot,
    required this.focus,
    required this.daysUnderBudget,
    required this.recordedDays,
    required this.avgHealth,
    this.bestDay,
    this.worstDay,
  });
  final int rot;
  final int focus;
  final int daysUnderBudget;
  final int recordedDays;
  final double avgHealth;
  final BrainDay? bestDay;
  final BrainDay? worstDay;

  bool get hasData => recordedDays > 0;

  /// A..F from average health; '—' before any day is recorded.
  String get grade {
    if (!hasData) return '—';
    if (avgHealth >= 85) return 'A';
    if (avgHealth >= 70) return 'B';
    if (avgHealth >= 55) return 'C';
    if (avgHealth >= 40) return 'D';
    return 'F';
  }
}

WeeklyRecap weeklyRecap(
  Map<String, dynamic> days,
  int budget,
  DateTime today, {
  int count = 7,
}) {
  var rot = 0, focus = 0, under = 0, recorded = 0;
  var sumHealth = 0.0;
  BrainDay? best, worst;
  for (final day in recentBrainDays(days, today, count: count)) {
    final key = brainDayKey(day.date);
    rot += _rotFor(days, key);
    focus += _focusFor(days, key);
    if (!day.recorded) continue;
    recorded++;
    sumHealth += day.health;
    if (_rotFor(days, key) <= budget) under++;
    if (best == null || day.health > best.health) best = day;
    if (worst == null || day.health < worst.health) worst = day;
  }
  return WeeklyRecap(
    rot: rot,
    focus: focus,
    daysUnderBudget: under,
    recordedDays: recorded,
    avgHealth: recorded == 0 ? 0 : sumHealth / recorded,
    bestDay: best,
    worstDay: worst,
  );
}
