import 'package:flutter/material.dart';
import 'dart:math' as math;

//const neonA = Color(0xFF9CFF6A);
//const neonB = Color(0xFF5BE4FF);

const neonA = Colors.yellowAccent;
const neonB = Colors.orangeAccent;
const neonC = Colors.deepOrangeAccent;

class NeonRing extends StatelessWidget {
  final double progress; // 0..1
  final double size;
  final double stroke;
  final Widget center;
  const NeonRing({super.key, required this.progress, required this.center, this.size = 220, this.stroke = 18});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size, height: size,
      child: CustomPaint(
        painter: _RingPainter(progress, stroke),
        child: Center(child: center),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double v; final double stroke;
  _RingPainter(this.v, this.stroke);
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = size.width/2 - stroke;
    final base = Paint()
      ..color = Colors.white.withOpacity(0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, r, base);

    final sweep = Paint()
      ..shader = SweepGradient(
        colors: const [neonA, neonB, neonA],
        stops: const [0.0, 0.5, 1.0],
        startAngle: -math.pi/2, endAngle: -math.pi/2 + math.pi*2,
      ).createShader(Rect.fromCircle(center: center, radius: r))
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
    canvas.drawArc(Rect.fromCircle(center: center, radius: r), -math.pi/2, math.pi*2*math.min(1.0, math.max(0.0, v)), false, sweep);
  }
  @override bool shouldRepaint(covariant _RingPainter old) => old.v != v;
}
