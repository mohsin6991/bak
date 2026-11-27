import 'package:flutter/material.dart';
import '../focus/book.dart';
import '../brain/brain_meter.dart';
import '../rules/opening_rule.dart';
import '../l10n/app_localizations.dart';
import 'meadow.dart';
import 'meadow_navigation.dart';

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
      backgroundColor: Meadow.sky,
      body: SafeArea(
        bottom: false,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Meadow.grass, Color(0xff2e6338)],
            ),
          ),
          child: DefaultTextStyle(
            style: const TextStyle(color: Colors.white, fontSize: 14),
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                ColoredBox(
                  color: Meadow.sky,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Column(
                      children: [
                        Text(
                          words.brand,
                          style: bold.copyWith(
                            fontSize: 32,
                            letterSpacing: -1.6,
                            color: Meadow.ink,
                          ),
                        ),
                        Text(
                          words.tagline,
                          style: bold.copyWith(color: Meadow.ink),
                        ),
                        Semantics(
                          image: true,
                          label: words.reader,
                          child: AnimatedMeadow(
                            size: Size(MediaQuery.sizeOf(context).width, 198),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _greeting(words),
                        style: bold.copyWith(fontSize: 26),
                      ),
                      Text(
                        words.encourage,
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      BrainMeter(book: book),
                      const SizedBox(height: 12),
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
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: MeadowNavigation(selected: 0, navigate: navigate),
    );
  }
}
