import 'package:flutter/material.dart';

class GradientIcon extends StatelessWidget {
  const GradientIcon({
    super.key,
    required this.icon,
    required this.primary,
    required this.secondary,
    this.size = 52,
    this.iconSize,
    this.radius,
    this.glow = true,
  });

  final IconData icon;
  final Color primary;
  final Color secondary;
  final double size;
  final double? iconSize;
  final double? radius;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [primary, secondary],
        ),
        borderRadius: BorderRadius.circular(radius ?? size * 0.32),
        boxShadow: glow
            ? [
                BoxShadow(
                  color: primary.withValues(alpha: 0.3),
                  blurRadius: 18,
                  offset: const Offset(0, 9),
                ),
              ]
            : null,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: size * 0.09,
            left: size * 0.11,
            child: Container(
              width: size * 0.28,
              height: size * 0.28,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.26),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            bottom: -size * 0.16,
            right: -size * 0.12,
            child: Container(
              width: size * 0.62,
              height: size * 0.62,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Icon(
            icon,
            color: Colors.white,
            size: iconSize ?? size * 0.47,
            shadows: [
              Shadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
