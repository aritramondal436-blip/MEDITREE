import 'package:flutter/material.dart';

import '../core/app_theme.dart';

class HeroMedicalIllustration extends StatelessWidget {
  const HeroMedicalIllustration({super.key, required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 132,
      height: 140,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 118,
            height: 118,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.aquaLight.withValues(alpha: 0.6),
                  AppColors.mintLight.withValues(alpha: 0.12),
                ],
              ),
            ),
          ),
          Transform.rotate(
            angle: -0.08,
            child: Container(
              width: 86,
              height: 96,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.deepTeal.withValues(alpha: 0.16),
                    blurRadius: 18,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppColors.turquoise, AppColors.deepTeal],
                      ),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(icon, color: Colors.white, size: 30),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: 52,
                    height: 14,
                    child: CustomPaint(painter: _PulsePainter()),
                  ),
                ],
              ),
            ),
          ),
          const Positioned(
            top: 8,
            right: 6,
            child: _FloatingIcon(
              icon: Icons.favorite_rounded,
              color: AppColors.danger,
            ),
          ),
          const Positioned(
            bottom: 12,
            left: 4,
            child: _FloatingIcon(
              icon: Icons.medical_services_rounded,
              color: AppColors.deepTeal,
              size: 30,
            ),
          ),
        ],
      ),
    );
  }
}

class BotanicalIllustration extends StatelessWidget {
  const BotanicalIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 58,
      height: 76,
      child: CustomPaint(painter: _BotanicalPainter()),
    );
  }
}

class BloodDropIllustration extends StatelessWidget {
  const BloodDropIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 54,
      height: 62,
      child: CustomPaint(painter: _BloodDropPainter()),
    );
  }
}

class _FloatingIcon extends StatelessWidget {
  const _FloatingIcon({
    required this.icon,
    required this.color,
    this.size = 32,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.deepTeal.withValues(alpha: 0.16),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(icon, color: color, size: size * 0.5),
    );
  }
}

class _PulsePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.deepTeal
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..moveTo(0, size.height / 2)
      ..lineTo(size.width * 0.25, size.height / 2)
      ..lineTo(size.width * 0.38, size.height * 0.15)
      ..lineTo(size.width * 0.55, size.height * 0.85)
      ..lineTo(size.width * 0.7, size.height / 2)
      ..lineTo(size.width, size.height / 2);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BotanicalPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stem = Paint()
      ..color = AppColors.freshGreen
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(size.width * 0.5, size.height),
      Offset(size.width * 0.46, size.height * 0.2),
      stem,
    );
    canvas.drawLine(
      Offset(size.width * 0.5, size.height * 0.88),
      Offset(size.width * 0.78, size.height * 0.44),
      stem,
    );
    _drawLeaf(
      canvas,
      Offset(size.width * 0.32, size.height * 0.66),
      16,
      -0.6,
      AppColors.mintLight,
    );
    _drawLeaf(
      canvas,
      Offset(size.width * 0.7, size.height * 0.44),
      14,
      0.5,
      AppColors.turquoise,
    );
    _drawLeaf(
      canvas,
      Offset(size.width * 0.46, size.height * 0.24),
      13,
      -0.2,
      AppColors.freshGreen,
    );
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.96),
      4,
      Paint()..color = AppColors.aquaLight,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

void _drawLeaf(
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

class _BloodDropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;
    final paint = Paint()..color = AppColors.danger;
    canvas.drawCircle(Offset(width / 2, height * 0.62), width * 0.34, paint);
    final tip = Path()
      ..moveTo(width / 2, 2)
      ..lineTo(width * 0.84, height * 0.64)
      ..lineTo(width * 0.16, height * 0.64)
      ..close();
    canvas.drawPath(tip, paint);
    canvas.drawOval(
      Rect.fromLTWH(width * 0.34, height * 0.56, width * 0.15, height * 0.11),
      Paint()..color = Colors.white.withValues(alpha: 0.5),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
