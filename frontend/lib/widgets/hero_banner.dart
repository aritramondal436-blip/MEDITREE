import 'package:flutter/material.dart';

import '../core/app_theme.dart';

class HeroBanner extends StatelessWidget {
  const HeroBanner({
    super.key,
    required this.onBookNow,
  });

  final VoidCallback onBookNow;

  static const _darkGreen = Color(0xFF087A58);
  static const _softMint = Color(0xFFEAF6F0);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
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
          children: [
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white,
                      Color(0xFFF6FCFA),
                      _softMint,
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              top: -34,
              right: 120,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primaryMint.withValues(alpha: 0.28),
                ),
              ),
            ),
            Positioned(
              bottom: -44,
              left: -24,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _softMint.withValues(alpha: 0.95),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 26, 14, 22),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 360;
                  final textBlock = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Your Health,',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 34,
                          height: 1.08,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.2,
                        ),
                      ),
                      const Text(
                        'Our Priority',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 34,
                          height: 1.08,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.2,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Book services, tests and get\ncare easily.',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.mutedNavy,
                          fontSize: 15,
                          height: 1.45,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 22),
                      _BookNowButton(onTap: onBookNow),
                    ],
                  );
                  if (compact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        textBlock,
                        const SizedBox(height: 8),
                        const Align(
                          alignment: Alignment.centerRight,
                          child: SizedBox(width: 214, height: 194, child: _HeroIllustration()),
                        ),
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(flex: 5, child: textBlock),
                      const SizedBox(width: 4),
                      const Expanded(
                        flex: 6,
                        child: SizedBox(height: 244, child: _HeroIllustration()),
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
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.heroCta,
            borderRadius: BorderRadius.circular(999),
            boxShadow: [
              BoxShadow(
                color: AppColors.heroCta.withValues(alpha: 0.28),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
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
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.1,
                ),
              ),
              SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_rounded,
                color: Colors.white,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroIllustration extends StatelessWidget {
  const _HeroIllustration();

  static const _darkGreen = Color(0xFF087A58);
  static const _softMint = Color(0xFFEAF6F0);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        final s = (w / 320 < h / 255 ? w / 320 : h / 255).clamp(0.52, 1.0);
        final ground = 10.0 * s;
        final doctorH = 224.0 * s;
        final doctorW = doctorH * (700 / 900);
        final patientH = doctorH / 1.5;
        final patientW = patientH * 0.8;
        final halo = 232.0 * s;

        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomRight,
          children: [
            Positioned(
              right: 20 * s,
              bottom: 20 * s,
              child: Container(
                width: halo,
                height: halo,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFFD9F1E8).withValues(alpha: 0.95),
                      _softMint.withValues(alpha: 0.62),
                      _softMint.withValues(alpha: 0.0),
                    ],
                    stops: const [0.0, 0.60, 1.0],
                  ),
                ),
              ),
            ),
            Positioned(
              right: 46 * s,
              bottom: 40 * s,
              child: Container(
                width: 172 * s,
                height: 172 * s,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.28),
                  border: Border.all(color: const Color(0xFFDCEDEA), width: 1),
                ),
              ),
            ),
            Positioned(
              right: 16 * s,
              bottom: ground - 3 * s,
              child: Container(
                width: 258 * s,
                height: 30 * s,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.all(Radius.elliptical(258 * s, 30 * s)),
                  gradient: RadialGradient(
                    colors: [
                      _darkGreen.withValues(alpha: 0.14),
                      _darkGreen.withValues(alpha: 0.05),
                      _darkGreen.withValues(alpha: 0.0),
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),
            Positioned(
              right: 112 * s,
              bottom: ground - 2 * s,
              child: Container(
                width: 92 * s,
                height: 14 * s,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.all(Radius.elliptical(92 * s, 14 * s)),
                  gradient: RadialGradient(
                    colors: [
                      _darkGreen.withValues(alpha: 0.10),
                      _darkGreen.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              right: 10 * s,
              bottom: ground,
              child: SizedBox(
                width: patientW,
                height: patientH,
                child: Image.asset(
                  'assets/images/hero/patient.png',
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (context, error, stackTrace) =>
                      const SizedBox.shrink(),
                ),
              ),
            ),
            Positioned(
              right: 86 * s,
              bottom: ground,
              child: SizedBox(
                width: doctorW,
                height: doctorH,
                child: Image.asset(
                  'assets/images/hero/doctor.png',
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (context, error, stackTrace) =>
                      const SizedBox.shrink(),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
