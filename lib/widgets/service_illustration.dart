import 'package:flutter/material.dart';

import 'gradient_icon.dart';

/// Loads an illustration from `assets/images/services/<name>.png`.
///
/// When the asset is missing (or fails to decode) the caller-provided
/// [fallback] is shown, or a [GradientIcon] when no fallback is supplied.
class ServiceIllustration extends StatelessWidget {
  const ServiceIllustration({
    super.key,
    required this.assetName,
    required this.fallbackIcon,
    required this.primary,
    required this.secondary,
    this.size = 52,
    this.radius,
    this.fit = BoxFit.contain,
    this.fallback,
  });

  final String assetName;
  final IconData fallbackIcon;
  final Color primary;
  final Color secondary;
  final double size;
  final double? radius;
  final BoxFit fit;
  final Widget? fallback;

  String get _assetPath => 'assets/images/services/$assetName.png';

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        _assetPath,
        fit: fit,
        errorBuilder: (context, error, stackTrace) =>
            fallback ??
            GradientIcon(
              icon: fallbackIcon,
              primary: primary,
              secondary: secondary,
              size: size,
              radius: radius,
            ),
      ),
    );
  }
}
