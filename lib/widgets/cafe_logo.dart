import 'package:flutter/material.dart';

import 'package:my_first_app/theme/cafe_colors.dart';

class CafeLogo extends StatelessWidget {
  final double size;

  const CafeLogo({super.key, this.size = 72});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: CafeColors.logoBg,
        shape: BoxShape.circle,
        border: Border.all(color: CafeColors.logoRing, width: 2.5),
      ),
      child: Center(
        child: CustomPaint(
          size: Size(size * 0.35, size * 0.4),
          painter: _WavePainter(),
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final p = Paint()
      ..color = CafeColors.cream
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(w * 0.04, h * 0.62)
      ..cubicTo(w * 0.10, h * 0.02, w * 0.26, h * 0.02, w * 0.33, h * 0.50)
      ..cubicTo(w * 0.40, h * 0.98, w * 0.52, h * 0.98, w * 0.58, h * 0.46)
      ..cubicTo(w * 0.64, h * 0.02, w * 0.80, h * 0.02, w * 0.86, h * 0.40)
      ..cubicTo(w * 0.90, h * 0.62, w * 0.94, h * 0.66, w * 0.98, h * 0.55);
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
