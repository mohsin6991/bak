import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import 'brain.dart';

/// Compact weekly digest for the Activity tab: a letter grade for the brain's
/// average health, the week's focus and brainrot totals, and how many recorded
/// days stayed under budget. Reads only the aggregate in [recap]; no I/O.
class WeeklyRecapCard extends StatelessWidget {
  const WeeklyRecapCard({super.key, required this.recap, required this.budget});
  final WeeklyRecap recap;
  final int budget;

  static const _weekday = ['', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    if (!recap.hasData) {
      return Text(words.recapNoData, style: TextStyle(color: theme.hintColor));
    }
    final gradeColor = Color.lerp(
      const Color(0xffd98b5a),
      const Color(0xff2f8f54),
      (recap.avgHealth / 100).clamp(0, 1),
    )!;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                recap.grade,
                style: theme.textTheme.displaySmall?.copyWith(
                  color: gradeColor,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(words.recapGrade, style: TextStyle(color: theme.hintColor)),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(words.recapFocusTotal(recap.focus)),
                Text(words.recapRotTotal(recap.rot)),
                Text(
                  words.recapUnderBudget(recap.daysUnderBudget, recap.recordedDays),
                ),
                if (recap.worstDay != null && recap.recordedDays > 1)
                  Text(
                    words.recapWorst(_weekday[recap.worstDay!.date.weekday]),
                    style: TextStyle(color: theme.hintColor),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
