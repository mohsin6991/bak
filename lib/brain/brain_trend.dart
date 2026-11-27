import 'package:flutter/material.dart';
import 'brain.dart';

/// A compact 7-day bar chart of brain health, newest on the right. Bars are
/// coloured from amber (rotted) to green (sharp); days BAK never recorded show
/// as a faint baseline so gaps read as "unknown", not "zero".
class BrainTrend extends StatelessWidget {
  const BrainTrend({super.key, required this.days});
  final List<BrainDay> days;

  static const _low = Color(0xffd98b5a);
  static const _high = Color(0xff4f8f5f);
  static const _initials = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 96,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final day in days)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final fraction = (day.health / 100).clamp(0.05, 1.0);
                          final target = constraints.maxHeight *
                              (day.recorded ? fraction : 0.05);
                          return Align(
                            alignment: Alignment.bottomCenter,
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: 1),
                              duration: const Duration(milliseconds: 500),
                              curve: Curves.easeOut,
                              builder: (context, t, _) => Container(
                                height: target * t,
                                decoration: BoxDecoration(
                                  color: day.recorded
                                      ? Color.lerp(_low, _high, day.health / 100)
                                      : Colors.black12,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(5),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _initials[day.date.weekday % 7],
                      style: const TextStyle(fontSize: 11, color: Colors.black54),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
