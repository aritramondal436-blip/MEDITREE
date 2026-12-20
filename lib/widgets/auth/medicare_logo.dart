import 'package:flutter/material.dart';

import '../../core/app_theme.dart';

class MedicareLogo extends StatelessWidget {
  const MedicareLogo({
    super.key,
    this.showText = true,
    this.iconSize = 46,
    this.titleSize = 26,
    this.showTagline = true,
  });

  final bool showText;
  final double iconSize;
  final double titleSize;
  final bool showTagline;

  @override
  Widget build(BuildContext context) {
    final Widget mark = Container(
      width: iconSize,
      height: iconSize,
      decoration: BoxDecoration(
        color: AppColors.aquaMist,
        borderRadius: BorderRadius.circular(iconSize * 0.32),
        boxShadow: [
          BoxShadow(
            color: AppColors.deepTeal.withValues(alpha: 0.1),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Center(
        child: SizedBox(
          width: iconSize * 0.65,
          height: iconSize * 0.65,
          child: CustomPaint(painter: _LogoPainter()),
        ),
      ),
    );

    if (!showText) return mark;

    return Column(
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            mark,
            SizedBox(width: iconSize * 0.24),
            Text(
              'MediCare',
              style: TextStyle(
                color: AppColors.darkNavy,
                fontSize: titleSize,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.9,
              ),
            ),
          ],
        ),
        if (showTagline)
          const SizedBox(height: 7),
        if (showTagline)
          const Text(
            'Your Health, Our Priority',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.25,
            ),
          ),
      ],
    );
  }
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double width = size.width;
    final double height = size.height;
    final Paint cross = Paint()..color = const Color(0xFF0E6B63);
    final Radius radius = Radius.circular(width * 0.14);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(width * 0.41, height * 0.12, width * 0.18, height * 0.76),
        radius,
      ),
      cross,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(width * 0.12, height * 0.41, width * 0.76, height * 0.18),
        radius,
      ),
      cross,
    );

    canvas.save();
    canvas.translate(width * 0.79, height * 0.24);
    canvas.rotate(-0.65);
    canvas.drawOval(
      Rect.fromLTWH(-width * 0.17, -height * 0.07, width * 0.34, height * 0.14),
      Paint()..color = AppColors.freshGreenBright,
    );
    canvas.restore();

    canvas.drawLine(
      Offset(width * 0.67, height * 0.32),
      Offset(width * 0.88, height * 0.16),
      Paint()
        ..color = AppColors.deepEmerald
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
