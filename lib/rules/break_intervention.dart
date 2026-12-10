import 'package:flutter/material.dart';

import '../brain/brain_avatar.dart';
import '../l10n/app_localizations.dart';

/// BAK's in-app pause before temporary access. It does not implement an OS
/// shield. Dismissing either step returns no duration and leaves rules alone.
class BreakIntervention extends StatefulWidget {
  const BreakIntervention({
    super.key,
    this.targetLabel,
    this.singleApp = false,
  });

  final String? targetLabel;
  final bool singleApp;

  @override
  State<BreakIntervention> createState() => _BreakInterventionState();
}

class _BreakInterventionState extends State<BreakIntervention> {
  bool choosing = false;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final target = widget.targetLabel?.trim() ?? '';
    const cream = Color(0xffffedc8);
    return Scaffold(
      backgroundColor: const Color(0xff243b35),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (constraints.maxHeight - 48).clamp(
                  0.0,
                  double.infinity,
                ),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        words.brand,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: cream,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 3,
                        ),
                      ),
                      if (choosing)
                        const ExcludeSemantics(
                          child: Center(
                            child: CustomPaint(
                              size: Size.square(160),
                              painter: BrainAvatar(0.2),
                            ),
                          ),
                        )
                      else
                        const Padding(
                          padding: EdgeInsets.all(24),
                          child: Icon(
                            Icons.lock_clock_outlined,
                            color: cream,
                            size: 56,
                          ),
                        ),
                      Text(
                        choosing ? words.breakPickTime : words.breakStopTitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: cream,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        choosing
                            ? (widget.singleApp
                                  ? words.breakTimeSingle
                                  : words.breakTimeExplain)
                            : target.isEmpty
                            ? words.breakStopGeneric
                            : words.breakStopTarget(target),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xffd5e5d8),
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 24),
                      if (choosing)
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final minutes in [5, 10, 30])
                              FilledButton(
                                onPressed: () =>
                                    Navigator.pop(context, minutes),
                                child: Text(words.breakDuration(minutes)),
                              ),
                          ],
                        )
                      else
                        FilledButton(
                          onPressed: () => setState(() => choosing = true),
                          child: Text(words.breakContinue),
                        ),
                      const SizedBox(height: 8),
                      TextButton(
                        style: TextButton.styleFrom(foregroundColor: cream),
                        onPressed: () => Navigator.pop(context),
                        child: Text(words.breakStayFocused),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
