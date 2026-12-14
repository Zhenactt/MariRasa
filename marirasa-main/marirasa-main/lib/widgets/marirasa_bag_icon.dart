import 'package:flutter/material.dart';
import 'package:ui_marirasa/theme/app_theme.dart';

class MariRasaBagIcon extends StatelessWidget {
  final double size;
  final Color color;
  final Color backgroundColor;
  final bool isCheckmark;

  const MariRasaBagIcon({
    super.key,
    this.size = 28,
    this.color = Colors.white,
    this.backgroundColor = AppColors.primary,
    this.isCheckmark = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size + 16,
      height: size + 16,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
        boxShadow: backgroundColor == Colors.transparent
            ? null
            : [
                BoxShadow(
                  color: backgroundColor.withValues(alpha: 0.35),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Center(
        child: isCheckmark
            ? Icon(Icons.check, color: color, size: size * 0.9)
            : CustomPaint(
                size: Size(size, size),
                painter: _BagSmilePainter(color: color),
              ),
      ),
    );
  }
}

class _BagSmilePainter extends CustomPainter {
  final Color color;
  _BagSmilePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // Handle (arch above bag)
    final handleRect = Rect.fromCenter(
      center: Offset(size.width * 0.5, size.height * 0.28),
      width: size.width * 0.38,
      height: size.height * 0.32,
    );
    canvas.drawArc(handleRect, 3.14, 3.14, false, strokePaint);

    // Trapezoid shopping bag body
    final bagPath = Path();
    bagPath.moveTo(size.width * 0.16, size.height * 0.38);
    bagPath.lineTo(size.width * 0.84, size.height * 0.38);
    bagPath.lineTo(size.width * 0.74, size.height * 0.92);
    bagPath.quadraticBezierTo(
      size.width * 0.5,
      size.height * 0.86,
      size.width * 0.26,
      size.height * 0.92,
    );
    bagPath.close();
    canvas.drawPath(bagPath, strokePaint);

    // Eyes
    canvas.drawCircle(Offset(size.width * 0.40, size.height * 0.54), 1.8, fillPaint);
    canvas.drawCircle(Offset(size.width * 0.60, size.height * 0.54), 1.8, fillPaint);

    // Smile
    final smilePath = Path();
    smilePath.moveTo(size.width * 0.41, size.height * 0.66);
    smilePath.quadraticBezierTo(
      size.width * 0.50,
      size.height * 0.76,
      size.width * 0.59,
      size.height * 0.66,
    );
    canvas.drawPath(smilePath, strokePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

