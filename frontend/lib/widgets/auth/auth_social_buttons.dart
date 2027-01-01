import 'package:flutter/material.dart';

class AuthSocialButtons extends StatelessWidget {
  const AuthSocialButtons({
    super.key,
    required this.onGoogle,
    this.onApple,
    this.onFaceId,
    this.isGoogleLoading = false,
    this.enabled = true,
  });

  final VoidCallback onGoogle;
  final VoidCallback? onApple;
  final VoidCallback? onFaceId;
  final bool isGoogleLoading;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _SocialButton(
          key: const Key('google-sign-in-button'),
          tooltip: 'Continue with Google',
          onTap: enabled && !isGoogleLoading ? onGoogle : null,
          child: isGoogleLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFF0C8A6D),
                  ),
                )
              : Image.asset(
                  'assets/images/auth/google_g.png',
                  width: 22,
                  height: 22,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                  excludeFromSemantics: true,
                ),
        ),
        const SizedBox(width: 14),
        _SocialButton(
          tooltip: 'Continue with Apple',
          onTap: enabled && !isGoogleLoading ? (onApple ?? onGoogle) : null,
          child: const Icon(Icons.apple, color: Color(0xFF111827), size: 25),
        ),
        const SizedBox(width: 14),
        _SocialButton(
          tooltip: 'Continue with Face ID',
          onTap: enabled && !isGoogleLoading ? (onFaceId ?? onGoogle) : null,
          child: const SizedBox(
            width: 24,
            height: 24,
            child: CustomPaint(painter: _FaceScanPainter()),
          ),
        ),
      ],
    );
  }
}

class _FaceScanPainter extends CustomPainter {
  const _FaceScanPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final Paint stroke = Paint()
      ..color = const Color(0xFF111827)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final double w = size.width;
    final double h = size.height;
    final double inset = w * 0.08;
    final double corner = w * 0.22;

    // Four scan-frame corners.
    final Path frame = Path()
      ..moveTo(inset, inset + corner)
      ..lineTo(inset, inset)
      ..lineTo(inset + corner, inset)
      ..moveTo(w - inset - corner, inset)
      ..lineTo(w - inset, inset)
      ..lineTo(w - inset, inset + corner)
      ..moveTo(w - inset, h - inset - corner)
      ..lineTo(w - inset, h - inset)
      ..lineTo(w - inset - corner, h - inset)
      ..moveTo(inset + corner, h - inset)
      ..lineTo(inset, h - inset)
      ..lineTo(inset, h - inset - corner);
    canvas.drawPath(frame, stroke);

    // Eyes.
    final Paint dot = Paint()..color = const Color(0xFF111827);
    canvas.drawCircle(Offset(w * 0.38, h * 0.42), 1.15, dot);
    canvas.drawCircle(Offset(w * 0.62, h * 0.42), 1.15, dot);

    // Smile.
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.52),
        width: w * 0.34,
        height: h * 0.26,
      ),
      0.2,
      2.74,
      false,
      stroke,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SocialButton extends StatelessWidget {
  const _SocialButton({
    super.key,
    required this.tooltip,
    required this.onTap,
    required this.child,
  });

  final String tooltip;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFDCE8E4), width: 1.1),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0E6B57).withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}
