import 'package:flutter/material.dart';

import '../core/app_theme.dart';

class FeaturedServiceCards extends StatelessWidget {
  const FeaturedServiceCards({
    super.key,
    required this.onNurse,
    required this.onBookTest,
  });

  final VoidCallback onNurse;
  final VoidCallback onBookTest;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 430;
        final gap = compact ? 10.0 : 16.0;
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _NurseFeatureCard(onTap: onNurse, compact: compact),
              ),
              SizedBox(width: gap),
              Expanded(
                child: _BloodTestFeatureCard(
                  onBook: onBookTest,
                  compact: compact,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NurseFeatureCard extends StatelessWidget {
  const _NurseFeatureCard({required this.onTap, required this.compact});

  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final pad = compact ? 14.0 : 20.0;
    final iconW = compact ? 48.0 : 54.0;
    final iconH = compact ? 54.0 : 62.0;
    final titleSize = compact ? 17.0 : 22.0;
    final bodySize = compact ? 11.5 : 14.0;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: EdgeInsets.all(pad),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFEDF2F1)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: iconW,
                height: iconH,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFB9A7F6), Color(0xFF7C6BE6)],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF8B7AE8).withValues(alpha: 0.38),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                    BoxShadow(
                      color: const Color(0xFFB9A7F6).withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Center(
                  child: SizedBox(
                    width: iconW * 0.62,
                    height: iconH * 0.62,
                    child: CustomPaint(painter: _NurseCarePainter()),
                  ),
                ),
              ),
              SizedBox(height: compact ? 14 : 18),
              Text(
                'Nurses (Aya)',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: titleSize,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Trusted home care & assistance.',
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.mutedNavy,
                  fontSize: bodySize,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

class _BloodTestFeatureCard extends StatelessWidget {
  const _BloodTestFeatureCard({required this.onBook, required this.compact});

  final VoidCallback onBook;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final pad = compact ? 14.0 : 20.0;
    final iconBox = compact ? 48.0 : 54.0;
    final titleSize = compact ? 17.0 : 22.0;
    final bodySize = compact ? 11.5 : 14.0;
    return Container(
      padding: EdgeInsets.all(pad),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEAFBF5), Color(0xFFF4FFFA)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFD8EFE6)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1A6B57).withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    ' ',
                    style: TextStyle(fontSize: compact ? 1 : 1),
                  ),
                ),
              ),
              Container(
                width: iconBox,
                height: iconBox,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFFF7B7B), Color(0xFFF05A6A)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFF06A7A).withValues(alpha: 0.34),
                      blurRadius: 16,
                      offset: const Offset(0, 7),
                    ),
                  ],
                ),
                child: Center(
                  child: SizedBox(
                    width: iconBox * 0.48,
                    height: iconBox * 0.62,
                    child: CustomPaint(painter: _BloodDropIconPainter()),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 10 : 12),
          Text(
            'Blood Tests',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.ink,
              fontSize: titleSize,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Full body, thyroid and other lab tests with home collection.',
            maxLines: compact ? 4 : 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.mutedNavy,
              fontSize: bodySize,
              height: 1.45,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: compact ? 12 : 16),
          Material(
            color: Colors.transparent,
            child: InkWell(
              key: const Key('book-test-cta'),
              onTap: onBook,
              borderRadius: BorderRadius.circular(28),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 12 : 18,
                  vertical: compact ? 10 : 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: const Color(0xFFF28A2E),
                    width: 1.8,
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Book Test',
                        style: TextStyle(
                          color: const Color(0xFFF28A2E),
                          fontSize: compact ? 13 : 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.arrow_forward_rounded,
                        color: const Color(0xFFF28A2E),
                        size: compact ? 18 : 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NurseCarePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    // Torso / folded arm support block (lower-left)
    final torso = Path()
      ..moveTo(size.width * 0.24, size.height * 0.96)
      ..lineTo(size.width * 0.24, size.height * 0.52)
      ..quadraticBezierTo(
        size.width * 0.26,
        size.height * 0.42,
        size.width * 0.40,
        size.height * 0.40,
      )
      ..lineTo(size.width * 0.74, size.height * 0.48)
      ..quadraticBezierTo(
        size.width * 0.84,
        size.height * 0.52,
        size.width * 0.82,
        size.height * 0.62,
      )
      ..lineTo(size.width * 0.76, size.height * 0.78)
      ..quadraticBezierTo(
        size.width * 0.72,
        size.height * 0.86,
        size.width * 0.60,
        size.height * 0.86,
      )
      ..lineTo(size.width * 0.46, size.height * 0.84)
      ..lineTo(size.width * 0.46, size.height * 0.96)
      ..close();
    canvas.drawPath(torso, paint);

    // Small vertical/angled tab on far left (nurse cuff/cap edge hint)
    final tab = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.10,
        size.height * 0.40,
        size.width * 0.12,
        size.height * 0.30,
      ),
      Radius.circular(size.width * 0.05),
    );
    canvas.save();
    canvas.translate(size.width * 0.16, size.height * 0.55);
    canvas.rotate(-0.18);
    canvas.translate(-size.width * 0.16, -size.height * 0.55);
    canvas.drawRRect(tab, paint);
    canvas.restore();

    // Upper support curve / shoulder
    final shoulder = Path()
      ..moveTo(size.width * 0.34, size.height * 0.44)
      ..quadraticBezierTo(
        size.width * 0.38,
        size.height * 0.28,
        size.width * 0.54,
        size.height * 0.28,
      )
      ..quadraticBezierTo(
        size.width * 0.62,
        size.height * 0.30,
        size.width * 0.64,
        size.height * 0.42,
      )
      ..quadraticBezierTo(
        size.width * 0.52,
        size.height * 0.38,
        size.width * 0.40,
        size.height * 0.44,
      )
      ..close();
    canvas.drawPath(shoulder, paint);

    // Small white heart near shoulder/chest area (upper-right)
    final heartCenter = Offset(size.width * 0.72, size.height * 0.34);
    final hs = size.width * 0.13;
    final heart = Path()
      ..moveTo(heartCenter.dx, heartCenter.dy + hs * 0.75)
      ..cubicTo(
        heartCenter.dx - hs * 1.1,
        heartCenter.dy + hs * 0.15,
        heartCenter.dx - hs * 0.95,
        heartCenter.dy - hs * 0.75,
        heartCenter.dx,
        heartCenter.dy - hs * 0.2,
      )
      ..cubicTo(
        heartCenter.dx + hs * 0.95,
        heartCenter.dy - hs * 0.75,
        heartCenter.dx + hs * 1.1,
        heartCenter.dy + hs * 0.15,
        heartCenter.dx,
        heartCenter.dy + hs * 0.75,
      )
      ..close();
    canvas.drawPath(heart, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BloodDropIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final dropPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(size.width * 0.5, 0)
      ..cubicTo(
        size.width * 0.88,
        size.height * 0.28,
        size.width,
        size.height * 0.54,
        size.width * 0.82,
        size.height * 0.78,
      )
      ..arcToPoint(
        Offset(size.width * 0.18, size.height * 0.78),
        radius: Radius.circular(size.width * 0.45),
        clockwise: true,
      )
      ..cubicTo(
        0,
        size.height * 0.54,
        size.width * 0.12,
        size.height * 0.28,
        size.width * 0.5,
        0,
      )
      ..close();

    canvas.saveLayer(Offset.zero & size, Paint());
    canvas.drawPath(path, dropPaint);

    // Medical cross cutout centered in lower half
    final cutout = Paint()..blendMode = BlendMode.clear;
    final cx = size.width * 0.5;
    final cy = size.height * 0.66;
    final arm = size.width * 0.12;
    final len = size.width * 0.22;
    final cross = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy), width: arm, height: len * 2),
          Radius.circular(arm * 0.25),
        ),
      )
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy), width: len * 2, height: arm),
          Radius.circular(arm * 0.25),
        ),
      );
    canvas.drawPath(cross, cutout);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
