import 'package:flutter/material.dart';

import '../../core/app_theme.dart';

class AuthDecorations extends StatelessWidget {
  const AuthDecorations({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _CrossPainter())),
          Positioned(
            left: -18,
            bottom: 0,
            child: SizedBox(
              width: 130,
              height: 150,
              child: CustomPaint(painter: _LeafClusterPainter()),
            ),
          ),
          Positioned(
            right: -10,
            bottom: 8,
            child: SizedBox(
              width: 140,
              height: 100,
              child: CustomPaint(painter: _HeartEcgPainter()),
            ),
          ),
        ],
      ),
    );
  }
}

class _CrossPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = AppColors.deepTeal.withValues(alpha: 0.055)
      ..style = PaintingStyle.fill;

    _drawCross(canvas, paint, size.width * 0.12, size.height * 0.16, 22);
    _drawCross(canvas, paint, size.width * 0.86, size.height * 0.11, 16);
    _drawCross(canvas, paint, size.width * 0.7, size.height * 0.72, 12);
  }

  void _drawCross(Canvas canvas, Paint paint, double x, double y, double size) {
    final Radius radius = Radius.circular(size * 0.18);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x - size * 0.13, y - size * 0.5, size * 0.26, size),
        radius,
      ),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x - size * 0.5, y - size * 0.13, size, size * 0.26),
        radius,
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LeafClusterPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint stem = Paint()
      ..color = AppColors.deepEmerald.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(size.width * 0.42, size.height),
      Offset(size.width * 0.62, size.height * 0.22),
      stem,
    );
    canvas.drawLine(
      Offset(size.width * 0.48, size.height * 0.82),
      Offset(size.width * 0.12, size.height * 0.46),
      stem,
    );
    canvas.drawLine(
      Offset(size.width * 0.54, size.height * 0.6),
      Offset(size.width * 0.94, size.height * 0.38),
      stem,
    );

    _leaf(
      canvas,
      Offset(size.width * 0.3, size.height * 0.52),
      27,
      -0.5,
      const Color(0x3A20B98C),
    );
    _leaf(
      canvas,
      Offset(size.width * 0.72, size.height * 0.42),
      25,
      0.55,
      const Color(0x3310B981),
    );
    _leaf(
      canvas,
      Offset(size.width * 0.6, size.height * 0.2),
      22,
      -0.2,
      const Color(0x2E078C68),
    );
    _leaf(
      canvas,
      Offset(size.width * 0.5, size.height * 0.86),
      24,
      0.25,
      const Color(0x2AB8F3E5),
    );
  }

  void _leaf(
    Canvas canvas,
    Offset center,
    double radius,
    double angle,
    Color color,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    canvas.drawOval(
      Rect.fromLTWH(-radius, -radius * 0.45, radius * 2, radius * 0.9),
      Paint()..color = color,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HeartEcgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint outline = Paint()
      ..color = AppColors.deepEmerald.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final double centerX = size.width * 0.5;
    final double centerY = size.height * 0.42;
    final double heartSize = size.height * 0.27;
    final Path heart = Path()
      ..moveTo(centerX, centerY + heartSize * 0.42)
      ..cubicTo(
        centerX - heartSize * 0.9,
        centerY - heartSize * 0.15,
        centerX - heartSize * 0.55,
        centerY - heartSize * 0.78,
        centerX,
        centerY - heartSize * 0.3,
      )
      ..cubicTo(
        centerX + heartSize * 0.55,
        centerY - heartSize * 0.78,
        centerX + heartSize * 0.9,
        centerY - heartSize * 0.15,
        centerX,
        centerY + heartSize * 0.42,
      )
      ..close();
    canvas.drawPath(heart, outline);

    final Paint ecg = Paint()
      ..color = AppColors.deepTeal.withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final Path line = Path()
      ..moveTo(0, size.height * 0.86)
      ..lineTo(size.width * 0.2, size.height * 0.86)
      ..lineTo(size.width * 0.3, size.height * 0.72)
      ..lineTo(size.width * 0.4, size.height * 0.96)
      ..lineTo(size.width * 0.52, size.height * 0.86)
      ..lineTo(size.width, size.height * 0.86);
    canvas.drawPath(line, ecg);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
