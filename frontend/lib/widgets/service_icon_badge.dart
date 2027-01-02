import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_models.dart';

/// Color palette shared by the service cards and the All Services sheet.
class ServicePalette {
  const ServicePalette({
    required this.cardFill,
    required this.cardBorder,
    required this.badgeStart,
    required this.badgeEnd,
  });

  final Color cardFill;
  final Color cardBorder;
  final Color badgeStart;
  final Color badgeEnd;
}

ServicePalette servicePaletteFor(ServiceType type) {
  switch (type) {
    case ServiceType.ambulance:
      return const ServicePalette(
        cardFill: Color(0xFFFFF3F3),
        cardBorder: Color(0xFFF5D6D6),
        badgeStart: Color(0xFFFF6B6B),
        badgeEnd: Color(0xFFFF2424),
      );
    case ServiceType.doctors:
      return const ServicePalette(
        cardFill: Color(0xFFF4F0FF),
        cardBorder: Color(0xFFE2D8FA),
        badgeStart: Color(0xFFA78BFA),
        badgeEnd: Color(0xFF7D4DFF),
      );
    case ServiceType.hospitals:
      return const ServicePalette(
        cardFill: Color(0xFFF0F8FF),
        cardBorder: Color(0xFFD6E8FA),
        badgeStart: Color(0xFF58C7FF),
        badgeEnd: Color(0xFF16A3F5),
      );
    case ServiceType.pharmacy:
      return const ServicePalette(
        cardFill: Color(0xFFF0FBF6),
        cardBorder: Color(0xFFD2F0E2),
        badgeStart: Color(0xFF3ED9A6),
        badgeEnd: Color(0xFF10B981),
      );
    case ServiceType.nurses:
      return const ServicePalette(
        cardFill: Color(0xFFF4F1FF),
        cardBorder: Color(0xFFE0D8FF),
        badgeStart: Color(0xFF7C42FF),
        badgeEnd: Color(0xFF7030FC),
      );
    case ServiceType.tests:
      return const ServicePalette(
        cardFill: Color(0xFFFFF7ED),
        cardBorder: Color(0xFFFCE1BE),
        badgeStart: Color(0xFFFBB45C),
        badgeEnd: Color(0xFFF5941F),
      );
  }
}

/// Rounded-square service icon badge with a white, custom-painted glyph.
class ServiceIconBadge extends StatelessWidget {
  const ServiceIconBadge({
    super.key,
    required this.type,
    this.size = 44,
    this.radius = 12,
    this.glow = true,
  });

  final ServiceType type;
  final double size;
  final double radius;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final palette = servicePaletteFor(type);
    final shadow = glow
        ? [
            BoxShadow(
              color: palette.badgeEnd.withValues(alpha: 0.28),
              blurRadius: size * 0.22,
              offset: Offset(0, size * 0.08),
            ),
          ]
        : null;

    if (type == ServiceType.nurses) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: palette.badgeEnd,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: shadow,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: Image.asset(
            'assets/images/services/nurse_logo.png',
            width: size,
            height: size,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
          ),
        ),
      );
    }

    final glyphSize = size * 0.78;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.badgeStart, palette.badgeEnd],
        ),
        borderRadius: BorderRadius.circular(radius),
        boxShadow: shadow,
      ),
      child: Center(
        child: SizedBox(
          width: glyphSize,
          height: glyphSize,
          child: CustomPaint(painter: ServiceIconPainter(type: type)),
        ),
      ),
    );
  }
}

/// Paints the white glyph for each service type on a 24 x 24 grid.
/// Cut-out details are cleared with [BlendMode.clear] so the badge gradient
/// shows through them.
class ServiceIconPainter extends CustomPainter {
  const ServiceIconPainter({
    required this.type,
    this.foreground = Colors.white,
  });

  final ServiceType type;
  final Color foreground;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24.0;
    canvas.save();
    canvas.scale(scale, scale);
    canvas.saveLayer(const Rect.fromLTWH(0, 0, 24, 24), Paint());

    final fill = Paint()
      ..color = foreground
      ..style = PaintingStyle.fill;
    final cut = Paint()
      ..blendMode = BlendMode.clear
      ..style = PaintingStyle.fill;
    final cutStroke = Paint()
      ..blendMode = BlendMode.clear
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.35
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (type) {
      case ServiceType.ambulance:
        _paintAmbulance(canvas, fill, cut);
      case ServiceType.doctors:
        _paintDoctor(canvas, fill);
      case ServiceType.hospitals:
        _paintHospital(canvas, fill, cut);
      case ServiceType.pharmacy:
        _paintPharmacy(canvas, fill, cut);
      case ServiceType.nurses:
        _paintNurse(canvas, fill, cut);
      case ServiceType.tests:
        _paintTests(canvas, fill, cut, cutStroke);
    }

    canvas.restore();
    canvas.restore();
  }

  void _paintCross(
    Canvas canvas,
    Paint paint,
    Offset center,
    double length,
    double thickness, {
    double radius = 0.4,
  }) {
    final halfLength = length / 2;
    final halfThickness = thickness / 2;
    canvas.drawRRect(
      RRect.fromLTRBR(
        center.dx - halfThickness,
        center.dy - halfLength,
        center.dx + halfThickness,
        center.dy + halfLength,
        Radius.circular(radius),
      ),
      paint,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(
        center.dx - halfLength,
        center.dy - halfThickness,
        center.dx + halfLength,
        center.dy + halfThickness,
        Radius.circular(radius),
      ),
      paint,
    );
  }

  void _paintAmbulance(Canvas canvas, Paint fill, Paint cut) {
    // Siren rays.
    final rayPaint = Paint()
      ..color = foreground
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.95
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(12.4, 4.3), const Offset(12.4, 3.0), rayPaint);
    canvas.drawLine(const Offset(11.0, 4.5), const Offset(10.2, 3.5), rayPaint);
    canvas.drawLine(const Offset(13.8, 4.5), const Offset(14.6, 3.5), rayPaint);

    // Siren lamp.
    canvas.drawRRect(
      RRect.fromLTRBR(11.2, 5.0, 13.6, 7.5, const Radius.circular(1.2)),
      fill,
    );

    // Ambulance body.
    canvas.drawRRect(
      RRect.fromLTRBR(2.4, 7.0, 14.6, 17.0, const Radius.circular(1.6)),
      fill,
    );

    // Cab.
    final cab = Path()
      ..moveTo(14.0, 9.4)
      ..lineTo(17.2, 9.4)
      ..quadraticBezierTo(18.2, 9.4, 18.9, 10.1)
      ..lineTo(21.6, 13.2)
      ..quadraticBezierTo(22.1, 13.8, 22.1, 14.6)
      ..lineTo(22.1, 17.0)
      ..lineTo(14.0, 17.0)
      ..close();
    canvas.drawPath(cab, fill);

    // Wheels.
    canvas.drawCircle(const Offset(6.9, 17.2), 2.35, fill);
    canvas.drawCircle(const Offset(18.1, 17.2), 2.35, fill);

    // Cut-outs: cross on body, cab window, wheel hubs.
    _paintCross(canvas, cut, const Offset(8.4, 11.9), 4.2, 1.7);
    final window = Path()
      ..moveTo(15.4, 10.9)
      ..lineTo(17.0, 10.9)
      ..lineTo(19.3, 13.6)
      ..lineTo(15.4, 13.6)
      ..close();
    canvas.drawPath(window, cut);
    canvas.drawCircle(const Offset(6.9, 17.2), 0.95, cut);
    canvas.drawCircle(const Offset(18.1, 17.2), 0.95, cut);
  }

  void _paintDoctor(Canvas canvas, Paint fill) {
    // Medical plus.
    _paintCross(canvas, fill, const Offset(16.9, 6.8), 5.2, 2.2, radius: 0.55);

    // Stethoscope binaural U-tube.
    final tube = Path()
      ..moveTo(4.6, 5.0)
      ..cubicTo(3.4, 5.8, 3.2, 7.4, 3.4, 9.0)
      ..cubicTo(3.7, 11.9, 5.9, 13.8, 8.2, 13.8)
      ..cubicTo(10.5, 13.8, 12.6, 11.9, 12.9, 9.0)
      ..cubicTo(13.1, 7.4, 12.8, 5.7, 11.5, 5.0);
    final tubePaint = Paint()
      ..color = foreground
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(tube, tubePaint);
    canvas.drawCircle(const Offset(4.6, 4.9), 0.95, fill);
    canvas.drawCircle(const Offset(11.5, 4.9), 0.95, fill);

    // Lower tube to the chest piece.
    final lowerTube = Path()
      ..moveTo(8.2, 13.8)
      ..lineTo(8.2, 15.0)
      ..cubicTo(8.2, 16.9, 9.5, 18.1, 11.1, 18.1)
      ..cubicTo(13.0, 18.1, 14.4, 16.8, 14.4, 14.9)
      ..lineTo(14.4, 14.0);
    canvas.drawPath(lowerTube, tubePaint);

    // Chest piece.
    canvas.drawCircle(const Offset(14.4, 12.2), 1.7, fill);
  }

  void _paintHospital(Canvas canvas, Paint fill, Paint cut) {
    // Side wings.
    canvas.drawRRect(
      RRect.fromLTRBR(3.6, 8.6, 8.0, 19.2, const Radius.circular(1.1)),
      fill,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(16.0, 8.6, 20.4, 19.2, const Radius.circular(1.1)),
      fill,
    );

    // Central tower with stepped top.
    canvas.drawRRect(
      RRect.fromLTRBR(9.2, 3.2, 14.8, 6.6, const Radius.circular(1.0)),
      fill,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(8.0, 5.6, 16.0, 19.2, const Radius.circular(1.3)),
      fill,
    );

    // Cross.
    _paintCross(canvas, cut, const Offset(12.0, 6.6), 3.3, 1.25);

    // Central windows and doors.
    canvas.drawRRect(
      RRect.fromLTRBR(9.9, 10.6, 11.5, 12.3, const Radius.circular(0.35)),
      cut,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(12.5, 10.6, 14.1, 12.3, const Radius.circular(0.35)),
      cut,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(9.9, 13.7, 11.5, 18.1, const Radius.circular(0.55)),
      cut,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(12.5, 13.7, 14.1, 18.1, const Radius.circular(0.55)),
      cut,
    );

    // Side windows.
    for (final y in [10.6, 13.6]) {
      canvas.drawRRect(
        RRect.fromLTRBR(5.25, y, 6.35, y + 1.2, const Radius.circular(0.25)),
        cut,
      );
      canvas.drawRRect(
        RRect.fromLTRBR(17.65, y, 18.75, y + 1.2, const Radius.circular(0.25)),
        cut,
      );
    }
  }

  void _paintPharmacy(Canvas canvas, Paint fill, Paint cut) {
    // Bottle cap, neck and body.
    canvas.drawRRect(
      RRect.fromLTRBR(7.2, 2.8, 13.2, 5.2, const Radius.circular(0.8)),
      fill,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(7.8, 5.0, 12.6, 8.2, const Radius.circular(0.8)),
      fill,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(5.2, 7.4, 14.2, 19.4, const Radius.circular(2.4)),
      fill,
    );

    // Label window with white cross.
    canvas.drawRRect(
      RRect.fromLTRBR(6.8, 10.0, 12.6, 15.8, const Radius.circular(0.6)),
      cut,
    );
    _paintCross(canvas, fill, const Offset(9.7, 12.9), 3.4, 1.3, radius: 0.35);

    // Tilted capsule pill: solid upper-right half, outlined lower-left half.
    canvas.save();
    canvas.translate(17.1, 15.4);
    canvas.rotate(-math.pi / 4);
    const capsuleRect = Rect.fromLTRB(-4.0, -1.8, 4.0, 1.8);
    final capsuleRrect = RRect.fromRectAndRadius(
      capsuleRect,
      const Radius.circular(1.8),
    );
    final outline = Paint()
      ..color = foreground
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.35;
    canvas.drawRRect(capsuleRrect, outline);
    canvas.save();
    canvas.clipRRect(capsuleRrect);
    canvas.drawRect(const Rect.fromLTRB(0, -1.8, 4.0, 1.8), fill);
    canvas.restore();
    canvas.restore();
  }

  void _paintHeart(
    Canvas canvas,
    Paint paint,
    Offset center,
    double width,
    double height,
  ) {
    final cx = center.dx;
    final cy = center.dy;
    final w = width;
    final h = height;
    final path = Path()
      ..moveTo(cx, cy + h * 0.50)
      ..cubicTo(
        cx - w * 0.66,
        cy + h * 0.06,
        cx - w * 0.56,
        cy - h * 0.46,
        cx - w * 0.25,
        cy - h * 0.46,
      )
      ..cubicTo(
        cx - w * 0.08,
        cy - h * 0.46,
        cx,
        cy - h * 0.32,
        cx,
        cy - h * 0.22,
      )
      ..cubicTo(
        cx,
        cy - h * 0.32,
        cx + w * 0.08,
        cy - h * 0.46,
        cx + w * 0.25,
        cy - h * 0.46,
      )
      ..cubicTo(
        cx + w * 0.56,
        cy - h * 0.46,
        cx + w * 0.66,
        cy + h * 0.06,
        cx,
        cy + h * 0.50,
      )
      ..close();
    canvas.drawPath(path, paint);
  }

  void _paintNurse(Canvas canvas, Paint fill, Paint cut) {
    // Nurse cap.
    final cap = Path()
      ..moveTo(7.2, 2.2)
      ..quadraticBezierTo(7.2, 1.4, 8.0, 1.4)
      ..lineTo(16.0, 1.4)
      ..quadraticBezierTo(16.8, 1.4, 16.8, 2.2)
      ..lineTo(16.2, 4.9)
      ..quadraticBezierTo(16.1, 5.4, 15.6, 5.4)
      ..lineTo(8.4, 5.4)
      ..quadraticBezierTo(7.9, 5.4, 7.8, 4.9)
      ..close();
    canvas.drawPath(cap, fill);
    _paintCross(canvas, cut, const Offset(12.0, 3.3), 1.9, 0.8, radius: 0.2);

    // Face with heart cut-out.
    canvas.drawRRect(
      RRect.fromLTRBR(7.4, 5.9, 16.6, 13.2, const Radius.circular(2.4)),
      fill,
    );
    _paintHeart(canvas, cut, const Offset(12.0, 9.6), 5.0, 4.6);

    // Shoulders.
    final shoulders = Path()
      ..moveTo(4.4, 20.6)
      ..lineTo(4.4, 18.8)
      ..cubicTo(4.4, 15.8, 6.2, 14.4, 8.9, 14.4)
      ..cubicTo(11.2, 14.4, 12.8, 15.6, 13.4, 17.8)
      ..lineTo(13.4, 20.6)
      ..close();
    canvas.drawPath(shoulders, fill);

    // Heart accent.
    _paintHeart(canvas, fill, const Offset(17.4, 17.4), 5.6, 5.2);
  }

  void _paintTests(Canvas canvas, Paint fill, Paint cut, Paint cutStroke) {
    // Test tube.
    canvas.drawRRect(
      RRect.fromLTRBR(4.0, 2.0, 9.4, 3.9, const Radius.circular(0.7)),
      fill,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(4.7, 3.6, 8.7, 19.6, const Radius.circular(2.0)),
      fill,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(5.8, 5.9, 7.6, 10.0, const Radius.circular(0.5)),
      cut,
    );
    for (final y in [11.6, 13.4, 15.2]) {
      canvas.drawRRect(
        RRect.fromLTRBR(5.8, y, 7.0, y + 0.6, const Radius.circular(0.2)),
        cut,
      );
    }

    // Flask.
    canvas.drawRRect(
      RRect.fromLTRBR(12.8, 2.0, 18.0, 3.9, const Radius.circular(0.7)),
      fill,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(13.4, 3.6, 17.2, 9.4, const Radius.circular(0.6)),
      fill,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(14.5, 4.6, 16.1, 9.2, const Radius.circular(0.4)),
      cut,
    );
    final flask = Path()
      ..moveTo(13.2, 8.2)
      ..lineTo(10.7, 15.3)
      ..quadraticBezierTo(10.2, 16.8, 11.2, 18.2)
      ..quadraticBezierTo(11.8, 19.3, 13.2, 19.3)
      ..lineTo(17.4, 19.3)
      ..quadraticBezierTo(18.8, 19.3, 19.4, 18.2)
      ..quadraticBezierTo(20.4, 16.8, 19.9, 15.3)
      ..lineTo(17.4, 8.2)
      ..close();
    canvas.drawPath(flask, fill);

    // Check mark on the flask.
    final check = Path()
      ..moveTo(14.2, 14.8)
      ..lineTo(15.4, 16.1)
      ..lineTo(17.4, 13.7);
    canvas.drawPath(check, cutStroke);
  }

  @override
  bool shouldRepaint(covariant ServiceIconPainter oldDelegate) {
    return oldDelegate.type != type || oldDelegate.foreground != foreground;
  }
}
