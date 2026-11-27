import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Draws a living brain that rots as [rot] rises from 0 (healthy) to 1 (fully
/// rotted): colour sickens, blotches spread, the smile turns to a frown, eyes
/// go dead, and a drip forms. [phase] (0..1, looped by the host) animates it —
/// a healthy brain breathes and blinks; a rotting one breathes shallowly,
/// trembles, and its drip wobbles. Mirrors Brainrot's signature character in
/// BAK's hand-drawn style.
class BrainAvatar extends CustomPainter {
  const BrainAvatar(this.rot, {this.phase = 0});
  final double rot;
  final double phase;

  static const ink = Color(0xff29263c);
  static const _healthy = Color(0xffffac9d);
  static const _sick = Color(0xff93a173);

  @override
  void paint(Canvas canvas, Size size) {
    final r = rot.clamp(0.0, 1.0);
    final wave = math.sin(phase * 2 * math.pi);
    canvas.scale(size.width / 220, size.height / 220);

    // Idle life: breathe (shallower when rotted), bob, and tremble when far
    // gone. Applied around the brain's centre.
    const cx = 110.0, cy = 104.0;
    final breathe = 1 + wave * 0.035 * (1 - r * 0.6);
    final bob = wave * 2.0;
    final tremble = r > 0.5 ? math.sin(phase * 2 * math.pi * 9) * (r - 0.5) * 6 : 0.0;
    canvas.save();
    canvas.translate(tremble, bob);
    canvas.translate(cx, cy);
    canvas.scale(breathe);
    canvas.translate(-cx, -cy);

    final brush = Paint()..isAntiAlias = true;
    void fill(Path path, Color color) => canvas.drawPath(
      path,
      brush
        ..style = PaintingStyle.fill
        ..color = color,
    );
    void stroke(Path path, Color color, double width) => canvas.drawPath(
      path,
      brush
        ..style = PaintingStyle.stroke
        ..color = color
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final skin = Color.lerp(_healthy, _sick, r)!;
    final body = Path()
      ..moveTo(60, 150)
      ..cubicTo(28, 150, 24, 110, 44, 96)
      ..cubicTo(32, 74, 54, 52, 78, 60)
      ..cubicTo(84, 36, 128, 32, 138, 56)
      ..cubicTo(170, 44, 196, 74, 180, 100)
      ..cubicTo(200, 116, 190, 152, 160, 150)
      ..cubicTo(150, 168, 72, 170, 60, 150)
      ..close();
    fill(body, skin);
    stroke(body, ink, 5);

    final crease = Color.lerp(const Color(0xffcb746e), const Color(0xff5f6b45), r)!;
    stroke(Path()..moveTo(110, 58)..lineTo(110, 150), crease, 4);
    for (final y in [78.0, 104.0, 130.0]) {
      stroke(Path()..moveTo(74, y)..quadraticBezierTo(92, y - 10, 104, y), crease, 3.5);
      stroke(Path()..moveTo(116, y)..quadraticBezierTo(128, y + 10, 148, y), crease, 3.5);
    }

    // Rot blotches spread with decay.
    const spots = [
      Offset(70, 92),
      Offset(150, 86),
      Offset(96, 134),
      Offset(142, 128),
      Offset(60, 120),
    ];
    final blot = Paint()
      ..isAntiAlias = true
      ..color = const Color(0xff46502f).withValues(alpha: (0.25 + r * 0.55).clamp(0.0, 1.0));
    for (var i = 0; i < (r * 5).floor() && i < spots.length; i++) {
      canvas.drawCircle(spots[i], 10 + r * 6, blot);
    }

    // Eyes: bright and blinking when healthy, dead crosses once badly rotted.
    final triangle = (phase - 0.5).abs();
    final blink = triangle < 0.03 ? 1 - triangle / 0.03 : 0.0;
    for (final x in [88.0, 132.0]) {
      if (r >= 0.66) {
        stroke(Path()..moveTo(x - 7, 97)..lineTo(x + 7, 111), ink, 4);
        stroke(Path()..moveTo(x + 7, 97)..lineTo(x - 7, 111), ink, 4);
      } else if (blink > 0.6) {
        stroke(Path()..moveTo(x - 9, 104)..lineTo(x + 9, 104), ink, 4);
      } else {
        canvas.drawCircle(Offset(x, 104), 11, brush
          ..style = PaintingStyle.fill
          ..color = Colors.white);
        canvas.drawCircle(Offset(x, 104 + r * 5), 5, brush..color = ink);
      }
    }

    // Mouth: smile at full health, frown when rotted.
    stroke(
      Path()..moveTo(96, 128)..quadraticBezierTo(110, 128 + (14 - r * 28), 124, 128),
      ink,
      4,
    );

    // A drip of rot at the base once decay is advanced; it wobbles as it falls.
    if (r > 0.6) {
      final d = (r - 0.6) * 95 * (1 + wave * 0.12);
      fill(
        Path()
          ..moveTo(148, 150)
          ..quadraticBezierTo(144, 150 + d * 0.85, 152, 150 + d)
          ..quadraticBezierTo(160, 150 + d * 0.85, 156, 150)
          ..close(),
        skin,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(BrainAvatar oldDelegate) =>
      oldDelegate.rot != rot || oldDelegate.phase != phase;
}
