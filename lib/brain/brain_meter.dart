import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../focus/book.dart';
import '../focus/celebration.dart';
import '../l10n/app_localizations.dart';
import 'brain.dart';
import 'brain_avatar.dart';

/// Hero card: a living, decaying brain whose health reflects today's brainrot
/// time (read from Android usage events) offset by today's completed focus
/// minutes, plus the daily budget and the current healthy streak.
class BrainMeter extends StatefulWidget {
  const BrainMeter({super.key, required this.book});

  final FocusBook book;
  static const channel = MethodChannel('bak/usage');

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  State<BrainMeter> createState() => _BrainMeterState();
}

class _BrainMeterState extends State<BrainMeter>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  // loading | required | granted | unavailable
  String status = 'loading';
  int brainrotMinutes = 0;
  List<Map<String, dynamic>> apps = const [];
  int request = 0;
  AppLocalizations? _words;

  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );

  // One-shot bounce + encouraging line when the user taps the brain.
  late final AnimationController _poke = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  int _msg = 0;

  // Healthy-streak milestones worth a one-time confetti moment.
  static const _milestones = [3, 7, 14, 30, 60, 100];
  int? _celebrateTier;
  Timer? _party;

  int _milestoneTier(int streak) {
    var tier = 0;
    for (final m in _milestones) {
      if (streak >= m) tier = m;
    }
    return tier;
  }

  void _celebrate(int tier) {
    HapticFeedback.mediumImpact();
    _party?.cancel();
    setState(() => _celebrateTier = tier);
    _party = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _celebrateTier = null);
    });
  }

  void _poked() {
    HapticFeedback.lightImpact();
    setState(() => _msg++);
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (!reduce) _poke.forward(from: 0);
  }

  int get focusMinutesToday {
    final now = DateTime.now();
    var total = 0;
    for (final item in widget.book.history) {
      if (item['complete'] != true) continue;
      final end = DateTime.fromMillisecondsSinceEpoch(item['end'] as int);
      if (end.year == now.year &&
          end.month == now.month &&
          end.day == now.day) {
        total += ((item['actual'] as int) / 60000).round();
      }
    }
    return total;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (BrainMeter.supported) refresh();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _words = AppLocalizations.of(context);
    // Honour the platform "reduce motion" setting (and keep widget tests that
    // pumpAndSettle from hanging on a perpetual animation).
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion) {
      _loop.stop();
      _loop.value = 0;
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    _poke.dispose();
    _party?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (BrainMeter.supported && state == AppLifecycleState.resumed) refresh();
  }

  Future<void> refresh() async {
    final id = ++request;
    String next = 'unavailable';
    int minutes = 0;
    List<Map<String, dynamic>> top = const [];
    try {
      final data = await BrainMeter.channel.invokeMapMethod<String, dynamic>(
        'brainrot',
      );
      next = data?['status'] as String? ?? 'unavailable';
      minutes = (data?['minutes'] as int?) ?? 0;
      top = ((data?['apps'] as List?) ?? const [])
          .map((e) => (e as Map).cast<String, dynamic>())
          .toList();
    } on PlatformException {
      next = 'unavailable';
    } on MissingPluginException {
      next = 'unavailable';
    }
    if (next == 'granted') {
      widget.book.recordDay(
        brainDayKey(DateTime.now()),
        rot: minutes,
        focus: focusMinutesToday,
      );
      final tier = _milestoneTier(
        healthyStreak(widget.book.days, widget.book.budget, DateTime.now()),
      );
      if (tier != widget.book.streakMark) {
        final rose = tier > widget.book.streakMark;
        widget.book.markStreak(tier);
        if (rose) _celebrate(tier);
      }
      _syncWatch();
    }
    if (mounted && id == request) {
      setState(() {
        status = next;
        brainrotMinutes = minutes;
        apps = top;
      });
    }
  }

  /// Push the current budget and localized copy to Android and schedule the
  /// daily background check that nudges once a day when the brain starts
  /// rotting (today's brainrot time crosses the budget). Also prompts for
  /// notification permission on Android 13+. Safe to call repeatedly.
  Future<void> _syncWatch() async {
    final words = _words;
    if (words == null) return;
    try {
      await BrainMeter.channel.invokeMethod<void>('watch', {
        'budget': widget.book.budget,
        'title': words.brainAlertTitle,
        'body': words.brainAlertBody(widget.book.budget),
        'guardTitle': words.guardAlertTitle,
        'guardBody': words.guardAlertBody,
      });
    } on PlatformException {
      // ignored: scheduling is best-effort
    } on MissingPluginException {
      // ignored: not on a supported platform
    }
  }

  Future<void> grant() async {
    try {
      await BrainMeter.channel.invokeMethod<void>('settings');
    } on PlatformException {
      // ignored: the user can retry from settings
    } on MissingPluginException {
      // ignored: not on a supported platform
    }
  }

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context)!;
    final pokes = [words.brainPoke1, words.brainPoke2, words.brainPoke3];
    final known = status == 'granted';
    final brain = Brain(
      brainrotMinutes: known ? brainrotMinutes : 0,
      focusMinutes: focusMinutesToday,
    );
    final budget = widget.book.budget;
    final streak = known
        ? healthyStreak(widget.book.days, budget, DateTime.now())
        : 0;
    final label = switch (brain.tier) {
      BrainTier.sharp => words.brainSharp,
      BrainTier.okay => words.brainOkay,
      BrainTier.foggy => words.brainFoggy,
      BrainTier.rotted => words.brainRotted,
    };
    final fraction = brain.health / 100;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xff285d39),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GestureDetector(
                onTap: _poked,
                behavior: HitTestBehavior.opaque,
                child: SizedBox(
                  height: 132,
                  child: Semantics(
                    image: true,
                    label: words.brainReader,
                    child: AnimatedBuilder(
                      animation: Listenable.merge([_loop, _poke]),
                      builder: (context, _) => Transform.scale(
                        scale: 1 + math.sin(_poke.value * math.pi) * 0.14,
                        child: CustomPaint(
                          size: Size.infinite,
                          painter: BrainAvatar(brain.rot, phase: _loop.value),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 18,
                child: AnimatedBuilder(
                  animation: _poke,
                  builder: (context, _) => Opacity(
                    opacity: math.sin(_poke.value * math.pi).clamp(0.0, 1.0),
                    child: Text(
                      pokes[_msg % pokes.length],
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xffffe7ac),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 2),
              TweenAnimationBuilder<double>(
                tween: Tween(end: brain.health),
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeOut,
                builder: (context, value, _) => Text(
                  words.brainHealth(value.round()),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (streak > 0) ...[
                const SizedBox(height: 4),
                Text(
                  '🔥 ${words.brainStreak(streak)}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xffffe7ac),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: fraction),
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeOut,
                  builder: (context, value, _) => LinearProgressIndicator(
                    value: value,
                    minHeight: 10,
                    backgroundColor: Colors.white24,
                    color: Color.lerp(
                      const Color(0xffd98b5a),
                      const Color(0xff7bd389),
                      value,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              if (status == 'loading')
                Text(
                  words.checking,
                  style: const TextStyle(color: Colors.white70),
                )
              else if (!BrainMeter.supported)
                Text(
                  words.usageUnsupported,
                  style: const TextStyle(color: Colors.white70),
                )
              else if (status == 'required')
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      words.brainNeedsUsage,
                      style: const TextStyle(color: Colors.white70),
                    ),
                    TextButton(
                      onPressed: grant,
                      child: Text(words.usageSettings),
                    ),
                  ],
                )
              else if (status == 'unavailable')
                Text(
                  words.usageUnavailable,
                  style: const TextStyle(color: Colors.white70),
                )
              else ...[
                Text(
                  words.brainBudget(brainrotMinutes, budget),
                  style: const TextStyle(color: Colors.white),
                ),
                if (focusMinutesToday > 0)
                  Text(
                    words.brainHealedMinutes(focusMinutesToday),
                    style: const TextStyle(color: Colors.white70),
                  ),
                for (final app in apps)
                  Text(
                    '· ${app['name']} — ${app['minutes']} ${words.mins}',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
              ],
            ],
          ),
          if (_celebrateTier != null)
            const Positioned.fill(child: IgnorePointer(child: Celebration())),
        ],
      ),
    );
  }
}
