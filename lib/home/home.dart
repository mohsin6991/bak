import 'package:flutter/material.dart';
import '../focus/book.dart';
import '../brain/brain_meter.dart';
import '../rules/opening_rule.dart';
import '../l10n/app_localizations.dart';
import 'meadow.dart';
import 'meadow_navigation.dart';

/// Brain-first home: the decaying brain is the hero on a moody backdrop, under
/// a blunt reminder of the core idea — the more you scroll, the more it rots.
class MeadowHome extends StatelessWidget {
  const MeadowHome({super.key, required this.book, required this.navigate});
  final FocusBook book;
  final ValueChanged<int> navigate;
  static const panel = Color(0xff285d39);
  static const bold = TextStyle(fontWeight: FontWeight.w900);

  String _greeting(AppLocalizations words) {
    final hour = DateTime.now().hour;
    if (hour < 12) return words.greetingMorning;
    if (hour < 18) return words.greetingAfternoon;
    return words.greetingEvening;
  }

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: const Color(0xff12241a),
      body: SafeArea(
        bottom: false,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xff12241a), Color(0xff224030)],
            ),
          ),
          child: DefaultTextStyle(
            style: const TextStyle(color: Colors.white, fontSize: 14),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              children: [
                Row(
                  children: [
                    Text(
                      words.brand,
                      style: bold.copyWith(fontSize: 24, letterSpacing: -1.2),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _greeting(words),
                        textAlign: TextAlign.end,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white60),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  words.rotTagline,
                  style: bold.copyWith(fontSize: 20, height: 1.15),
                ),
                const SizedBox(height: 16),
                // The hero: the living, decaying brain.
                BrainMeter(book: book),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: panel,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: OpeningRule(edit: () => navigate(2)),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xffffe7ac),
                    foregroundColor: Meadow.ink,
                    minimumSize: const Size.fromHeight(58),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  onPressed: () => navigate(1),
                  icon: const Icon(Icons.play_arrow_rounded, size: 26),
                  label: Text(
                    book.active == null ? words.start : words.focus,
                    style: bold.copyWith(fontSize: 16),
                  ),
                ),
                if ((book.active?['intention'] ?? '') != '')
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      book.active!['intention'],
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: MeadowNavigation(selected: 0, navigate: navigate),
    );
  }
}
