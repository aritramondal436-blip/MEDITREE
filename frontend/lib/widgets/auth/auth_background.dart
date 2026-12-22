import 'package:flutter/material.dart';

import '../../core/app_theme.dart';

class AuthBackground extends StatelessWidget {
  const AuthBackground({super.key, this.showWaves = true});

  final bool showWaves;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.background, Colors.white, AppColors.aquaMist],
                stops: [0, 0.58, 1],
              ),
            ),
          ),
        ),
        if (showWaves)
          Positioned.fill(child: CustomPaint(painter: _AuthWavePainter())),
      ],
    );
  }
}

class _AuthWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    _drawWave(
      canvas,
      size,
      size.height * 0.86,
      size.height * 0.07,
      const Color(0x1834D6B5),
    );
    _drawWave(
      canvas,
      size,
      size.height * 0.91,
      size.height * 0.06,
      const Color(0x1F10B981),
    );
    _drawWave(
      canvas,
      size,
      size.height * 0.96,
      size.height * 0.045,
      const Color(0x2AB8F3E5),
    );
  }

  void _drawWave(
    Canvas canvas,
    Size size,
    double base,
    double amplitude,
    Color color,
  ) {
    final double width = size.width;
    final double height = size.height;
    final Path path = Path()
      ..moveTo(0, base + amplitude * 0.4)
      ..cubicTo(
        width * 0.22,
        base - amplitude,
        width * 0.38,
        base + amplitude * 0.7,
        width * 0.56,
        base - amplitude * 0.3,
      )
      ..cubicTo(
        width * 0.76,
        base - amplitude * 1.2,
        width * 0.88,
        base + amplitude * 0.5,
        width,
        base - amplitude * 0.5,
      )
      ..lineTo(width, height)
      ..lineTo(0, height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
