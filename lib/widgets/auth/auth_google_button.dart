import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';

class AuthGoogleButton extends StatelessWidget {
  const AuthGoogleButton({
    super.key,
    required this.onTap,
    this.label = 'Continue with Google',
  });

  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 54,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border, width: 1.2),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 23,
                height: 23,
                child: CustomPaint(painter: GoogleLogoPainter()),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.darkNavy,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = size.width * 0.4;
    final Rect rect = Rect.fromCircle(center: center, radius: radius);
    final double stroke = size.width * 0.14;

    Paint segment(Color color) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt
      ..color = color;

    canvas.drawArc(
      rect,
      math.pi * 0.15,
      math.pi * 1.35,
      false,
      segment(const Color(0xFF4285F4)),
    );
    canvas.drawArc(
      rect,
      math.pi * 1.5,
      math.pi * 0.22,
      false,
      segment(const Color(0xFF34A853)),
    );
    canvas.drawArc(
      rect,
      math.pi * 1.72,
      math.pi * 0.28,
      false,
      segment(const Color(0xFFFBBC05)),
    );
    canvas.drawArc(
      rect,
      -math.pi * 0.22,
      math.pi * 0.37,
      false,
      segment(const Color(0xFFEA4335)),
    );
    canvas.drawLine(
      center,
      Offset(center.dx + radius + stroke * 0.35, center.dy),
      segment(const Color(0xFF4285F4)),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
