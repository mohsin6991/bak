/// An automatic work/rest timeline, with no trailing break after the last round.
class PomodoroPlan {
  const PomodoroPlan({
    required this.workMs,
    required this.breakMs,
    required this.rounds,
  });

  final int workMs;
  final int breakMs;
  final int rounds;

  int get cycleMs => workMs + breakMs;
  int get workTotalMs => workMs * rounds;
  int get totalMs => workTotalMs + breakMs * (rounds - 1);

  Map<String, int> toJson() => {
    'work': workMs,
    'rest': breakMs,
    'rounds': rounds,
  };

  factory PomodoroPlan.fromJson(Map<Object?, Object?> json) => PomodoroPlan(
    workMs: json['work'] as int,
    breakMs: json['rest'] as int,
    rounds: json['rounds'] as int,
  );

  ({int round, bool resting, int elapsed, int duration}) phaseAt(int elapsed) {
    final time = elapsed.clamp(0, totalMs);
    final round = time ~/ cycleMs;
    final inCycle = time - round * cycleMs;
    final resting = round < rounds - 1 && inCycle >= workMs;
    return (
      round: round + 1,
      resting: resting,
      elapsed: resting ? inCycle - workMs : inCycle,
      duration: resting ? breakMs : workMs,
    );
  }

  int focusedAt(int elapsed) {
    final time = elapsed.clamp(0, totalMs);
    return (time ~/ cycleMs) * workMs + (time % cycleMs).clamp(0, workMs);
  }

  /// Every work window still ahead, relative to the current elapsed time.
  /// Android can enforce these windows without a live Dart timer.
  List<List<int>> remainingWorkWindows(int elapsed) => [
    for (var round = 0; round < rounds; round++)
      if (round * cycleMs + workMs > elapsed)
        [
          (round * cycleMs - elapsed).clamp(0, totalMs),
          round * cycleMs + workMs - elapsed,
        ],
  ];
}
