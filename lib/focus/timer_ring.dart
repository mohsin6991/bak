import 'dart:math' as math;
import 'package:flutter/material.dart';

/// A large circular countdown for the active focus session: a soft track with
/// a sweeping progress arc that fills as time elapses, the remaining time in
/// the centre, and a calmer amber tint while paused. The arc animates smoothly
/// between ticks so the second-by-second updates read as one continuous sweep.
class TimerRing extends StatelessWidget {
  const TimerRing({
    super.key,
    required this.progress,
    required this.label,
    this.paused = false,
  });

  /// Fraction of the planned time already elapsed, 0..1.
  final double progress;

  /// Remaining time, pre-formatted (e.g. "12:30").
  final String label;
  final bool paused;

  @override
  Widget build(BuildContext context) {
    final color = paused ? const Color(0xffd9a85a) : const Color(0xff2f8f54);
    return Center(
      child: SizedBox(
        width: 224,
        height: 224,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: progress.clamp(0.0, 1.0)),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOut,
          builder: (context, value, _) => CustomPaint(
            painter: _RingPainter(value, color),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: color,
                    ),
                  ),
                  Icon(
                    paused ? Icons.pause_rounded : Icons.spa_rounded,
                    color: color.withValues(alpha: 0.7),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.progress, this.color);
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 16.0;
    final rect = Offset(stroke / 2, stroke / 2) &
        Size(size.width - stroke, size.height - stroke);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = const Color(0x1f000000);
    canvas.drawArc(rect, 0, 2 * math.pi, false, track);
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * progress.clamp(0.0, 1.0), false, arc);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color;
}
