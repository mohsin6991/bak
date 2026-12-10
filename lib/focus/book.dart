import 'dart:convert';
import '../rules/saved_app_list.dart';
import 'pomodoro.dart';

typedef Entry = Map<String, dynamic>;

class FocusBook {
  FocusBook(this.save, {required this.now, String? stored}) {
    if (stored != null) {
      data = jsonDecode(stored) as Entry;
      if (data['version'] != 1)
        throw const FormatException('Unsupported version');
    }
    reconcile();
  }

  final void Function(String) save;
  final int Function() now;
  Entry data = {'version': 1, 'welcome': false, 'active': null, 'history': []};
  Entry? get active => data['active'] as Entry?;
  List<Entry> get history => (data['history'] as List).cast<Entry>();
  void write(Entry changes) {
    final next = {...data, ...changes};
    save(jsonEncode(next));
    data = next;
  }

  // --- Brainrot deterrent: daily budget and rolling per-day history. ---
  // These keys are optional; absent values fall back to defaults, so old
  // snapshots load unchanged and the stored format stays version 1.

  /// Daily brainrot budget in minutes.
  int get budget => (data['budget'] as int?) ?? 45;
  void setBudget(int minutes) => write({'budget': minutes.clamp(5, 600)});

  /// Highest healthy-streak milestone already celebrated, so each milestone is
  /// celebrated once. Follows the current streak down when it breaks.
  int get streakMark => (data['streakMark'] as int?) ?? 0;
  void markStreak(int tier) => write({'streakMark': tier});

  /// Map of 'YYYY-MM-DD' -> {'rot': int, 'focus': int}.
  Map<String, dynamic> get days =>
      (data['days'] as Map?)?.cast<String, dynamic>() ?? const {};

  /// Record the day's brainrot and focus minutes, keeping the peak seen so far
  /// for that day, and pruning to the most recent 30 days. Returns true when
  /// something changed, so callers can avoid needless writes.
  bool recordDay(String key, {required int rot, required int focus}) {
    final current = days;
    final existing = current[key];
    final priorRot = existing is Map ? (existing['rot'] as int? ?? 0) : 0;
    final priorFocus = existing is Map ? (existing['focus'] as int? ?? 0) : 0;
    final nextRot = rot > priorRot ? rot : priorRot;
    final nextFocus = focus > priorFocus ? focus : priorFocus;
    if (existing is Map && nextRot == priorRot && nextFocus == priorFocus) {
      return false;
    }
    final next = {
      ...current,
      key: {'rot': nextRot, 'focus': nextFocus},
    };
    if (next.length > 30) {
      final keep = next.keys.toList()..sort();
      for (final old in keep.take(next.length - 30)) {
        next.remove(old);
      }
    }
    write({'days': next});
    return true;
  }

  static const savedAppListLimit = 20;

  List<SavedAppList> get savedAppLists {
    final stored = data['savedAppLists'];
    if (stored is! List) return [];
    return [
      for (final item in stored)
        if (item is Map &&
            item['id'] is String &&
            item['name'] is String &&
            item['apps'] is List)
          SavedAppList.fromJson(item),
    ];
  }

  bool canNameAppList(String value, {String? except}) {
    final name = value.trim();
    return name.isNotEmpty &&
        name.length <= 40 &&
        !savedAppLists.any(
          (list) =>
              list.id != except &&
              list.name.toLowerCase() == name.toLowerCase(),
        );
  }

  void saveAppList(String name, Set<String> apps, {String? id}) {
    final lists = savedAppLists;
    final index = lists.indexWhere((list) => list.id == id);
    if (!canNameAppList(name, except: id) ||
        apps.isEmpty ||
        (id != null && index < 0) ||
        (id == null && lists.length >= savedAppListLimit)) {
      throw StateError('Invalid app list');
    }
    var key = id;
    if (key == null) {
      final stamp = now();
      var suffix = 0;
      do {
        key = '$stamp-${suffix++}';
      } while (lists.any((list) => list.id == key));
    }
    final next = SavedAppList(id: key!, name: name.trim(), apps: apps);
    if (index < 0) {
      lists.add(next);
    } else {
      lists[index] = next;
    }
    write({'savedAppLists': lists.map((list) => list.toJson()).toList()});
  }

  void deleteAppList(String id) {
    final remaining = savedAppLists.where((list) => list.id != id);
    write({'savedAppLists': remaining.map((list) => list.toJson()).toList()});
  }

  List<String> get focusApps =>
      (data['focusApps'] as List?)?.whereType<String>().toList() ?? const [];

  List<String> get activeFocusApps =>
      (active?['apps'] as List?)?.whereType<String>().toList() ?? const [];

  PomodoroPlan? get pomodoro {
    final settings = active?['pomodoro'];
    return settings is Map ? PomodoroPlan.fromJson(settings) : null;
  }

  void start(
    int minutes,
    String intention, {
    Iterable<String> apps = const [],
    int? rounds,
    int breakMinutes = 5,
  }) {
    if (minutes < 1 || minutes > 180 || active != null) {
      throw StateError('Invalid start');
    }
    if (rounds != null &&
        (rounds < 2 ||
            rounds > 4 ||
            minutes > 45 ||
            breakMinutes < 1 ||
            breakMinutes > 10)) {
      throw StateError('Invalid Pomodoro plan');
    }
    final workMs = minutes * 60000;
    final plan = rounds == null
        ? null
        : PomodoroPlan(
            workMs: workMs,
            breakMs: breakMinutes * 60000,
            rounds: rounds,
          );
    final stamp = now();
    final targets = apps.toSet().toList();
    write({
      'focusApps': targets,
      'active': {
        'started': stamp,
        'since': stamp,
        'bank': 0,
        'plan': plan?.totalMs ?? workMs,
        if (plan != null) 'pomodoro': plan.toJson(),
        'intention': intention.trim(),
        if (targets.isNotEmpty) 'apps': targets,
      },
    });
  }

  int get elapsed {
    final session = active!;
    final since = session['since'] as int?;
    return ((session['bank'] as int) +
            (since == null
                ? 0
                : (now() - since).clamp(0, session['plan'] as int)))
        .clamp(0, session['plan'] as int);
  }

  bool reconcile() {
    if (active == null || elapsed < active!['plan']) return false;
    finish(true);
    return true;
  }

  void togglePause() {
    if (active == null || reconcile()) return;
    write({
      'active': {
        ...active!,
        'bank': elapsed,
        'since': active!['since'] == null ? now() : null,
      },
    });
  }

  void end() {
    if (active != null && !reconcile()) finish(false);
  }

  void finish(bool complete) {
    final session = active!;
    final end = complete
        ? (session['since'] as int) +
              (session['plan'] as int) -
              (session['bank'] as int)
        : now();
    // Keep package selections out of completed session history.
    final plan = pomodoro;
    final actual = plan?.focusedAt(elapsed) ?? elapsed;
    final entry = {...session}..remove('apps');
    if (plan != null) entry['plan'] = plan.workTotalMs;
    write({
      'active': null,
      'history': [
        ...history,
        {...entry, 'end': end, 'actual': actual, 'complete': complete},
      ],
    });
  }
}
