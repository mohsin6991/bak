import 'dart:math' as math;
import 'package:flutter/material.dart';

/// A one-shot confetti burst for celebratory moments (a completed focus
/// session). Plays once when first shown and then rests; honours the platform
/// "reduce motion" setting by staying still. Purely decorative.
class Celebration extends StatefulWidget {
  const Celebration({super.key, this.height = 132});
  final double height;
  @override
  State<Celebration> createState() => _CelebrationState();
}

class _CelebrationState extends State<Celebration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  static const _colors = [
    Color(0xff7bd389),
    Color(0xffffda84),
    Color(0xffffac9d),
    Color(0xffa8d9d2),
    Color(0xfff58c83),
  ];

  late final List<_Particle> _particles = () {
    final rng = math.Random(7);
    return List.generate(30, (i) {
      return _Particle(
        angle: -math.pi / 2 + (rng.nextDouble() - 0.5) * math.pi * 1.1,
        speed: 70 + rng.nextDouble() * 120,
        color: _colors[i % _colors.length],
        size: 5 + rng.nextDouble() * 6,
        spin: rng.nextDouble() * 6 - 3,
      );
    });
  }();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (!reduce && _c.status == AnimationStatus.dismissed) _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(
          size: Size.infinite,
          painter: _ConfettiPainter(_particles, _c.value),
        ),
      ),
    );
  }
}

class _Particle {
  const _Particle({
    required this.angle,
    required this.speed,
    required this.color,
    required this.size,
    required this.spin,
  });
  final double angle, speed, size, spin;
  final Color color;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.particles, this.t);
  final List<_Particle> particles;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t == 0) return;
    final origin = Offset(size.width / 2, size.height * 0.62);
    final paint = Paint();
    for (final p in particles) {
      final dx = math.cos(p.angle) * p.speed * t;
      final dy = math.sin(p.angle) * p.speed * t + 150 * t * t; // gravity
      final opacity = (1 - t * t).clamp(0.0, 1.0);
      paint.color = p.color.withValues(alpha: opacity);
      canvas.save();
      canvas.translate(origin.dx + dx, origin.dy + dy);
      canvas.rotate(p.spin * t * 6);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.6),
          const Radius.circular(1.5),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}
