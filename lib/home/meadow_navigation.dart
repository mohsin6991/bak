import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/app_localizations.dart';

class MeadowNavigation extends StatelessWidget {
  const MeadowNavigation({
    super.key,
    required this.selected,
    required this.navigate,
  });
  final int selected;
  final ValueChanged<int> navigate;

  static const _accent = Color(0xffffda84);
  static const _bar = Color(0xff285d39);

  void _go(int index) {
    HapticFeedback.selectionClick();
    navigate(index);
  }

  // A standard destination: an icon that pops into an amber pill when selected.
  Widget _item(String label, IconData icon, int index) {
    final isSel = index == selected;
    return Expanded(
      child: Semantics(
        button: true,
        selected: isSel,
        child: InkWell(
          onTap: () => _go(index),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOut,
                  width: 46,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isSel ? _accent.withValues(alpha: 0.22) : Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: AnimatedScale(
                    scale: isSel ? 1.18 : 1.0,
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutBack,
                    child: Icon(
                      icon,
                      color: isSel ? _accent : Colors.white,
                      size: 23,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 240),
                  style: TextStyle(
                    color: isSel ? _accent : Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                  child: Text(label, textAlign: TextAlign.center),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // The raised centre action that jumps straight to Focus (tab 1).
  Widget _focus(String label) {
    final isSel = selected == 1;
    return Expanded(
      child: Semantics(
        button: true,
        selected: isSel,
        child: InkWell(
          onTap: () => _go(1),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.translate(
                  offset: const Offset(0, -6),
                  child: Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _accent,
                      border: Border.all(color: _bar, width: 3),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x55000000),
                          blurRadius: 8,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: _bar,
                      size: 30,
                    ),
                  ),
                ),
                Transform.translate(
                  offset: const Offset(0, -4),
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isSel ? _accent : Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context)!;
    return ColoredBox(
      color: _bar,
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _item(words.home, Icons.cottage_rounded, 0),
            _item(words.limits, Icons.lock_clock_rounded, 2),
            _focus(words.focus),
            _item(words.progress, Icons.bar_chart_rounded, 3),
            _item(words.settings, Icons.settings_rounded, 4),
          ],
        ),
      ),
    );
  }
}
