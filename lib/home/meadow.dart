import 'package:flutter/material.dart';

class Meadow extends CustomPainter {
  const Meadow({this.drift = 0});

  /// 0..1 horizontal cloud drift; one full cycle wraps the clouds across.
  final double drift;
  static const sky = Color(0xffafe4fb);
  static const grass = Color(0xff387845);
  static const ink = Color(0xff29263c);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 400, size.height / 222);
    final brush = Paint()..isAntiAlias = true;
    void fill(Path path, Color color) => canvas.drawPath(
      path,
      brush
        ..color = color
        ..style = PaintingStyle.fill,
    );
    void stroke(Path path, Color color, double width) => canvas.drawPath(
      path,
      brush
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    void oval(double x, double y, double w, double h, Color color) =>
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x, y), width: w, height: h),
          brush
            ..style = PaintingStyle.fill
            ..color = color,
        );
    for (final cloud in [const Offset(48, 40), const Offset(330, 23)]) {
      final x = ((cloud.dx + drift * 460) % 460) - 30;
      oval(x, cloud.dy, 56, 19, Colors.white);
      oval(x - 5, cloud.dy - 6, 27, 24, Colors.white);
    }
    fill(
      Path()
        ..moveTo(0, 123)
        ..quadraticBezierTo(65, 72, 138, 118)
        ..quadraticBezierTo(279, 65, 400, 110)
        ..lineTo(400, 222)
        ..lineTo(0, 222)
        ..close(),
      const Color(0xff8dc89e),
    );
    fill(
      Path()
        ..moveTo(0, 139)
        ..quadraticBezierTo(120, 103, 239, 128)
        ..quadraticBezierTo(331, 142, 400, 116)
        ..lineTo(400, 222)
        ..lineTo(0, 222)
        ..close(),
      grass,
    );
    for (final flower in [
      const Offset(48, 162),
      const Offset(342, 141),
      const Offset(309, 190),
    ]) {
      final x = flower.dx, y = flower.dy;
      stroke(
        Path()
          ..moveTo(x, y)
          ..relativeLineTo(-2, 12),
        const Color(0xff9dc875),
        2,
      );
      for (final offset in [
        const Offset(-4, 0),
        const Offset(4, 0),
        const Offset(0, -4),
        const Offset(0, 4),
      ]) {
        oval(x + offset.dx, y + offset.dy, 7, 7, const Color(0xffffedb1));
      }
      oval(x, y, 5, 5, const Color(0xffdc924e));
    }
    oval(200, 177, 128, 14, const Color(0xff29673c));
    oval(177, 171, 32, 14, ink);
    oval(223, 171, 32, 14, ink);
    final body = Path()
      ..moveTo(147, 108)
      ..cubicTo(128, 92, 135, 66, 151, 61)
      ..cubicTo(148, 43, 169, 33, 183, 39)
      ..cubicTo(195, 18, 216, 23, 227, 35)
      ..cubicTo(246, 29, 260, 48, 256, 63)
      ..cubicTo(278, 74, 272, 97, 261, 105)
      ..cubicTo(273, 132, 246, 157, 221, 156)
      ..cubicTo(197, 166, 176, 160, 162, 151)
      ..cubicTo(139, 151, 128, 126, 147, 108)
      ..close();
    fill(body, const Color(0xffffac9d));
    stroke(body, ink, 3.5);
    for (final crease in [
      Path()
        ..moveTo(153, 61)
        ..quadraticBezierTo(171, 55, 174, 69),
      Path()
        ..moveTo(184, 39)
        ..quadraticBezierTo(201, 40, 194, 58),
      Path()
        ..moveTo(226, 37)
        ..quadraticBezierTo(212, 47, 221, 59),
      Path()
        ..moveTo(254, 64)
        ..quadraticBezierTo(239, 59, 236, 75),
    ]) {
      stroke(crease, const Color(0xffcb746e), 4);
    }
    for (final x in [173.0, 224.0]) {
      oval(x, 93, 34, 27, const Color(0xffffdeb5));
      stroke(
        Path()..addOval(
          Rect.fromCenter(center: Offset(x, 93), width: 34, height: 27),
        ),
        ink,
        3,
      );
      oval(x + 2, 95, 7, 10, ink);
    }
    stroke(
      Path()
        ..moveTo(191, 91)
        ..quadraticBezierTo(199, 86, 206, 91),
      ink,
      3,
    );
    stroke(
      Path()
        ..moveTo(193, 109)
        ..quadraticBezierTo(200, 117, 206, 107),
      ink,
      3,
    );
    final book = Path()
      ..moveTo(159, 115)
      ..quadraticBezierTo(181, 115, 200, 127)
      ..quadraticBezierTo(222, 111, 242, 113)
      ..lineTo(240, 146)
      ..quadraticBezierTo(220, 147, 200, 158)
      ..quadraticBezierTo(180, 148, 159, 147)
      ..close();
    fill(book, const Color(0xffa8d9d2));
    stroke(book, ink, 3);
    stroke(
      Path()
        ..moveTo(200, 128)
        ..lineTo(200, 155),
      ink,
      2,
    );
    oval(159, 134, 15, 12, const Color(0xfff58c83));
    oval(241, 132, 15, 12, const Color(0xfff58c83));
  }

  @override
  bool shouldRepaint(Meadow oldDelegate) => oldDelegate.drift != drift;
}

/// The meadow with its clouds slowly drifting. Falls still when the platform
/// "reduce motion" setting is on. Draw it where [Meadow] was used directly.
class AnimatedMeadow extends StatefulWidget {
  const AnimatedMeadow({super.key, required this.size});
  final Size size;
  @override
  State<AnimatedMeadow> createState() => _AnimatedMeadowState();
}

class _AnimatedMeadowState extends State<AnimatedMeadow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 60),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce) {
      _c.stop();
      _c.value = 0;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, _) =>
        CustomPaint(size: widget.size, painter: Meadow(drift: _c.value)),
  );
}
