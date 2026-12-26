import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_theme.dart';

class HeroBanner extends StatelessWidget {
  const HeroBanner({super.key, required this.onBookNow});

  final VoidCallback onBookNow;

  static const _darkGreen = Color(0xFF087A58);
  static const _softMint = Color(0xFFEAF6F0);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 220),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: const Color(0xFFDCEDEA)),
        boxShadow: [
          BoxShadow(
            color: _darkGreen.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.hardEdge,
          children: [
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Colors.white, Color(0xFFF6FCFA), _softMint],
                  ),
                ),
              ),
            ),
            Positioned(
              top: -42,
              right: -20,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primaryMint.withValues(alpha: 0.20),
                ),
              ),
            ),
            Positioned(
              bottom: -52,
              left: -24,
              child: Container(
                width: 116,
                height: 116,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _softMint.withValues(alpha: 0.90),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 14, 20),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 270;
                  final headingSize = compact ? 22.0 : 23.0;
                  final illustrationWidth = (constraints.maxWidth * 0.44).clamp(
                    108.0,
                    128.0,
                  );
                  final illustrationHeight = illustrationWidth * (224 / 176);
                  final textBlock = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Your Health,\nOur Priority',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: headingSize,
                          height: 1.1,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.7,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Book services, tests and get care easily.',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.mutedNavy,
                          fontSize: 12.5,
                          height: 1.35,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: _BookNowButton(onTap: onBookNow),
                      ),
                    ],
                  );
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(child: textBlock),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: illustrationWidth,
                        height: illustrationHeight,
                        child: const _HeroIllustration(),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookNowButton extends StatelessWidget {
  const _BookNowButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        key: const Key('hero-book-now'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.heroCta,
            borderRadius: BorderRadius.circular(999),
            boxShadow: [
              BoxShadow(
                color: AppColors.heroCta.withValues(alpha: 0.24),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 3,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Book Now',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.1,
                ),
              ),
              SizedBox(width: 6),
              Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 15),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroIllustration extends StatelessWidget {
  const _HeroIllustration();

  // Visible content bounds of the supplied medical illustrations.
  static const _doctorAspect = 1106 / 1422;
  static const _doctorLeftTrim = 0.186;
  static const _doctorRightEdge = 0.791;
  static const _patientAspect = 1639 / 2047;
  static const _patientLeftTrim = 0.172;

  // Reference composition (logical px) used as the contain-fit canvas.
  static const _canvasWidth = 176.0;
  static const _canvasHeight = 224.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final s = math.min(
          constraints.maxWidth / _canvasWidth,
          constraints.maxHeight / _canvasHeight,
        );
        final doctorHeight = _canvasHeight * s;
        final doctorWidth = doctorHeight * _doctorAspect;
        final patientHeight = doctorHeight * (2 / 3);
        final patientWidth = patientHeight * _patientAspect;

        final doctorVisibleRight =
            -_doctorLeftTrim * doctorWidth + _doctorRightEdge * doctorWidth;
        final patientLeft =
            doctorVisibleRight - 8 * s - _patientLeftTrim * patientWidth;

        return Align(
          alignment: Alignment.bottomRight,
          child: SizedBox(
            width: _canvasWidth * s,
            height: _canvasHeight * s,
            child: Stack(
              alignment: Alignment.bottomRight,
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 4 * s,
                  top: 6 * s,
                  child: Container(
                    width: 168 * s,
                    height: 168 * s,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFFD9F1E8).withValues(alpha: 0.55),
                          const Color(0xFFEAF6F0).withValues(alpha: 0.18),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.62, 1.0],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 46 * s,
                  bottom: 0,
                  child: Container(
                    width: 104 * s,
                    height: 16 * s,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.all(
                        Radius.elliptical(104 * s, 16 * s),
                      ),
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFF087A58).withValues(alpha: 0.10),
                          const Color(0xFF087A58).withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: -_doctorLeftTrim * doctorWidth,
                  bottom: 0,
                  child: SizedBox(
                    width: doctorWidth,
                    height: doctorHeight,
                    child: Image.asset(
                      'assets/images/hero/doctor.png',
                      fit: BoxFit.contain,
                      alignment: Alignment.bottomRight,
                      filterQuality: FilterQuality.high,
                      errorBuilder: (context, error, stackTrace) =>
                          const SizedBox.shrink(),
                    ),
                  ),
                ),
                Positioned(
                  left: patientLeft,
                  bottom: 0,
                  child: SizedBox(
                    width: patientWidth,
                    height: patientHeight,
                    child: Image.asset(
                      'assets/images/hero/patient.png',
                      fit: BoxFit.contain,
                      alignment: Alignment.bottomRight,
                      filterQuality: FilterQuality.high,
                      errorBuilder: (context, error, stackTrace) =>
                          const SizedBox.shrink(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
