import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';

class AuthStethoscopeIllustration extends StatelessWidget {
  const AuthStethoscopeIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1.45,
      child: CustomPaint(painter: _StethoscopePainter()),
    );
  }
}

class _StethoscopePainter extends CustomPainter {
  static const Color stroke = Color(0xFF0E6B63);

  @override
  void paint(Canvas canvas, Size size) {
    final double width = size.width;
    final double height = size.height;
    final Offset center = Offset(width / 2, height * 0.5);
    final double radius = math.min(width, height) * 0.48;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.aquaLight.withValues(alpha: 0.9),
            AppColors.mintLight.withValues(alpha: 0.14),
            Colors.transparent,
          ],
          stops: const [0, 0.62, 1],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );

    final Path heart = _heartPath(width, height);
    canvas.drawPath(
      heart,
      Paint()
        ..color = AppColors.freshGreenBright.withValues(alpha: 0.2)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );
    canvas.drawPath(
      heart,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.freshGreenBright, AppColors.deepEmerald],
        ).createShader(
          Rect.fromLTWH(
            width * 0.26,
            height * 0.1,
            width * 0.48,
            height * 0.52,
          ),
        ),
    );

    final double heartSize = math.min(width * 0.23, height * 0.34);
    final double centerX = width * 0.5;
    final double centerY = height * 0.46;
    final Path ecg = Path()
      ..moveTo(centerX - heartSize * 0.72, centerY + heartSize * 0.08)
      ..lineTo(centerX - heartSize * 0.42, centerY + heartSize * 0.08)
      ..lineTo(centerX - heartSize * 0.28, centerY - heartSize * 0.2)
      ..lineTo(centerX - heartSize * 0.1, centerY + heartSize * 0.24)
      ..lineTo(centerX + heartSize * 0.04, centerY - heartSize * 0.08)
      ..lineTo(centerX + heartSize * 0.18, centerY + heartSize * 0.08)
      ..lineTo(centerX + heartSize * 0.68, centerY + heartSize * 0.08);

    canvas.save();
    canvas.clipPath(heart);
    canvas.drawPath(
      ecg,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.32)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      ecg,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawOval(
      Rect.fromLTWH(
        centerX - heartSize * 0.34,
        centerY - heartSize * 0.28,
        heartSize * 0.24,
        heartSize * 0.11,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.5),
    );
    canvas.restore();

    final Paint tube = Paint()
      ..color = stroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(3.4, width * 0.028)
      ..strokeCap = StrokeCap.round;

    final Path leftTube = Path()
      ..moveTo(width * 0.31, height * 0.24)
      ..cubicTo(
        width * 0.17,
        height * 0.37,
        width * 0.21,
        height * 0.66,
        width * 0.46,
        height * 0.69,
      );
    final Path rightTube = Path()
      ..moveTo(width * 0.69, height * 0.24)
      ..cubicTo(
        width * 0.83,
        height * 0.37,
        width * 0.79,
        height * 0.66,
        width * 0.54,
        height * 0.69,
      );
    canvas.drawPath(leftTube, tube);
    canvas.drawPath(rightTube, tube);

    final Path stem = Path()
      ..moveTo(width * 0.5, height * 0.69)
      ..cubicTo(
        width * 0.5,
        height * 0.8,
        width * 0.6,
        height * 0.79,
        width * 0.62,
        height * 0.84,
      );
    canvas.drawPath(stem, tube);

    for (final Offset ear in [
      Offset(width * 0.31, height * 0.22),
      Offset(width * 0.69, height * 0.22),
    ]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: ear,
            width: width * 0.055,
            height: height * 0.055,
          ),
          const Radius.circular(6),
        ),
        Paint()..color = stroke,
      );
    }

    final Offset chest = Offset(width * 0.63, height * 0.87);
    final double chestRadius = math.min(width, height) * 0.075;
    canvas.drawCircle(
      chest,
      chestRadius,
      Paint()..color = AppColors.freshGreenBright,
    );
    canvas.drawCircle(
      chest,
      chestRadius * 0.72,
      Paint()..color = AppColors.aquaMist,
    );
    canvas.drawCircle(
      chest,
      chestRadius * 0.42,
      Paint()..color = AppColors.deepEmerald,
    );
  }

  Path _heartPath(double width, double height) {
    final double centerX = width * 0.5;
    final double centerY = height * 0.46;
    final double size = math.min(width * 0.23, height * 0.34);

    return Path()
      ..moveTo(centerX, centerY + size * 0.42)
      ..cubicTo(
        centerX - size * 0.9,
        centerY - size * 0.15,
        centerX - size * 0.55,
        centerY - size * 0.78,
        centerX,
        centerY - size * 0.3,
      )
      ..cubicTo(
        centerX + size * 0.55,
        centerY - size * 0.78,
        centerX + size * 0.9,
        centerY - size * 0.15,
        centerX,
        centerY + size * 0.42,
      )
      ..close();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
