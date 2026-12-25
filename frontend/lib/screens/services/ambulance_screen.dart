import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_data.dart';
import '../../core/app_models.dart';
import '../../core/app_state.dart';
import '../../core/app_theme.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/gradient_button.dart';
import 'ambulance_request_screen.dart';
import 'ambulance_requests_screen.dart';

class AmbulanceScreen extends StatefulWidget {
  const AmbulanceScreen({super.key});

  @override
  State<AmbulanceScreen> createState() => _AmbulanceScreenState();
}

class _AmbulanceScreenState extends State<AmbulanceScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      await AppScope.of(context).loadAmbulanceRequests();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not refresh ambulance requests.')),
      );
    }
  }

  void _requestAmbulance() {
    Navigator.of(context).push(premiumRoute(const AmbulanceRequestScreen()));
  }

  void _openRequestStatus() {
    Navigator.of(context).push(premiumRoute(const AmbulanceRequestsScreen()));
  }

  Future<void> _callNumber(String number) async {
    final uri = Uri(scheme: 'tel', path: number.replaceAll(' ', ''));
    await launchUrl(uri);
  }

  void _showEmergencyNumbers() {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Emergency contacts',
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Direct lines for urgent medical help.',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 16),
              _ContactRow(
                label: 'National ambulance',
                number: '108',
                color: AppColors.danger,
                onTap: () => _callNumber('108'),
              ),
              const SizedBox(height: 10),
              _ContactRow(
                label: 'MediCare emergency desk',
                number: '1800 200 911',
                color: AppColors.royal,
                onTap: () => _callNumber('1800 200 911'),
              ),
              const SizedBox(height: 10),
              _ContactRow(
                label: 'Police',
                number: '100',
                color: AppColors.purple,
                onTap: () => _callNumber('100'),
              ),
              const SizedBox(height: 16),
              GradientButton(
                label: 'Close',
                height: 48,
                onPressed: () => Navigator.of(sheetContext).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final requests = AppScope.of(context).ambulanceRequests;
    final latestRequest = requests.isEmpty ? null : requests.first;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 34),
          children: [
            _AmbulanceHeader(onBack: () => Navigator.of(context).pop()),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _LiveMapCard(
                    pulse: _pulseController,
                    latestRequest: latestRequest,
                  ),
                  const SizedBox(height: 16),
                  GradientButton(
                    label: 'Request ambulance now',
                    icon: Icons.emergency_rounded,
                    colors: const [Color(0xFFDC2626), Color(0xFFEF4444)],
                    onPressed: _requestAmbulance,
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: latestRequest == null
                          ? null
                          : _openRequestStatus,
                      icon: const Icon(Icons.local_shipping_outlined, size: 18),
                      label: Text(
                        latestRequest == null
                            ? 'No active ambulance request'
                            : 'Track request • ${latestRequest.status.label}',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.royal,
                        side: const BorderSide(color: AppColors.royal),
                        backgroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: _showEmergencyNumbers,
                      icon: const Icon(Icons.call_rounded, size: 18),
                      label: const Text('Call emergency contact'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.ink,
                        side: const BorderSide(color: AppColors.border),
                        backgroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Emergency knowledge',
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.35,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Simple steps that can save a life before help arrives.',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...emergencyTips.entries.map(
                    (tip) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _TipCard(title: tip.key, description: tip.value),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AmbulanceHeader extends StatelessWidget {
  const _AmbulanceHeader({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0B2A6B), Color(0xFF1D4ED8), Color(0xFFEF4444)],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.royal.withValues(alpha: 0.3),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            top: -40,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Material(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      onTap: onBack,
                      borderRadius: BorderRadius.circular(12),
                      child: const SizedBox(
                        width: 38,
                        height: 38,
                        child: Icon(
                          Icons.arrow_back_rounded,
                          color: Colors.white,
                          size: 19,
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      children: [
                        _LiveDot(),
                        SizedBox(width: 5),
                        Text(
                          'LIVE 24x7',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Text(
                'Emergency\nambulance',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  height: 1.08,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.9,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Advanced life-support ambulances, dispatched in minutes.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _HeaderStat(icon: Icons.timer_rounded, label: 'Avg. 8 min'),
                  _HeaderStat(
                    icon: Icons.airport_shuttle_rounded,
                    label: '3 nearby',
                  ),
                  _HeaderStat(
                    icon: Icons.medical_services_rounded,
                    label: 'ALS equipped',
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  const _HeaderStat({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 12),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 8.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveDot extends StatelessWidget {
  const _LiveDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 6,
      height: 6,
      decoration: const BoxDecoration(
        color: Color(0xFF4ADE80),
        shape: BoxShape.circle,
      ),
    );
  }
}

class _LiveMapCard extends StatelessWidget {
  const _LiveMapCard({
    required this.pulse,
    required this.latestRequest,
  });

  final AnimationController pulse;
  final AmbulanceRequest? latestRequest;

  @override
  Widget build(BuildContext context) {
    final request = latestRequest;
    return Container(
      height: 196,
      decoration: BoxDecoration(
        color: const Color(0xFFEAF2FB),
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppShadows.card,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            const Positioned.fill(child: CustomPaint(painter: _MapPainter())),
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Row(
                  children: [
                    _LiveDot(),
                    SizedBox(width: 5),
                    Text(
                      'REQUEST STATUS',
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 7.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 12,
              right: 12,
              child: AppChip(
                label: '24x7 dispatch',
                color: AppColors.royal,
                icon: Icons.airport_shuttle_rounded,
                dense: true,
              ),
            ),
            Align(
              alignment: const Alignment(0.18, -0.12),
              child: AnimatedBuilder(
                animation: pulse,
                builder: (context, child) {
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 42 + (pulse.value * 46),
                        height: 42 + (pulse.value * 46),
                        decoration: BoxDecoration(
                          color: AppColors.royal.withValues(
                            alpha: 0.18 * (1 - pulse.value),
                          ),
                          shape: BoxShape.circle,
                        ),
                      ),
                      child!,
                    ],
                  );
                },
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.royal, Color(0xFF2563EB)],
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.royal.withValues(alpha: 0.35),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.airport_shuttle_rounded,
                    color: Colors.white,
                    size: 19,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.local_hospital_rounded,
                      color: AppColors.royal,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            request == null
                                ? 'No active ambulance request'
                                : request.destinationAddress,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            request == null
                                ? 'Request an ambulance to see live status here.'
                                : '${request.status.label} • ${request.pickupAddress}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 8.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (request != null)
                      AppChip(
                        label: request.status.label,
                        color: request.status ==
                                AmbulanceRequestStatus.cancelled
                            ? AppColors.muted
                            : AppColors.danger,
                        dense: true,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.label,
    required this.number,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String number;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.call_rounded, color: color, size: 18),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                number,
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard({required this.title, required this.description});

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppShadows.card,
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          iconColor: AppColors.royal,
          collapsedIconColor: AppColors.subtle,
          leading: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.softBlue,
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.health_and_safety_rounded,
              color: AppColors.royal,
              size: 17,
            ),
          ),
          title: Text(
            title,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                description,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 10.5,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  const _MapPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final background = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFEAF4FF), Color(0xFFF4F9FF)],
      ).createShader(rect);
    canvas.drawRect(rect, background);

    final blockPaint = Paint()..color = const Color(0xFFDCE9F8);
    final parkPaint = Paint()..color = const Color(0xFFD7F0E2);
    final roadPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round;
    final roadEdge = Paint()
      ..color = const Color(0xFFD8E5F4)
      ..strokeWidth = 20
      ..strokeCap = StrokeCap.round;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.06,
          size.height * 0.1,
          size.width * 0.24,
          size.height * 0.2,
        ),
        const Radius.circular(10),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.68,
          size.height * 0.56,
          size.width * 0.26,
          size.height * 0.24,
        ),
        const Radius.circular(10),
      ),
      parkPaint,
    );

    final blocks = [
      Rect.fromLTWH(
        size.width * 0.37,
        size.height * 0.08,
        size.width * 0.22,
        size.height * 0.18,
      ),
      Rect.fromLTWH(
        size.width * 0.65,
        size.height * 0.1,
        size.width * 0.28,
        size.height * 0.2,
      ),
      Rect.fromLTWH(
        size.width * 0.07,
        size.height * 0.38,
        size.width * 0.25,
        size.height * 0.24,
      ),
      Rect.fromLTWH(
        size.width * 0.4,
        size.height * 0.37,
        size.width * 0.21,
        size.height * 0.19,
      ),
      Rect.fromLTWH(
        size.width * 0.67,
        size.height * 0.36,
        size.width * 0.24,
        size.height * 0.13,
      ),
      Rect.fromLTWH(
        size.width * 0.38,
        size.height * 0.66,
        size.width * 0.22,
        size.height * 0.16,
      ),
      Rect.fromLTWH(
        size.width * 0.08,
        size.height * 0.72,
        size.width * 0.24,
        size.height * 0.15,
      ),
    ];
    for (final block in blocks) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(block, const Radius.circular(8)),
        blockPaint,
      );
    }

    final horizontalRoad = Path()
      ..moveTo(0, size.height * 0.31)
      ..lineTo(size.width, size.height * 0.31);
    final verticalRoad = Path()
      ..moveTo(size.width * 0.32, 0)
      ..lineTo(size.width * 0.32, size.height);
    final diagonalRoad = Path()
      ..moveTo(0, size.height * 0.62)
      ..quadraticBezierTo(
        size.width * 0.38,
        size.height * 0.52,
        size.width,
        size.height * 0.3,
      );

    for (final path in [horizontalRoad, verticalRoad, diagonalRoad]) {
      canvas.drawPath(path, roadEdge);
      canvas.drawPath(path, roadPaint);
    }

    final routePaint = Paint()
      ..color = AppColors.royal.withValues(alpha: 0.26)
      ..strokeWidth = 11
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final route = Path()
      ..moveTo(size.width * 0.08, size.height * 0.9)
      ..cubicTo(
        size.width * 0.2,
        size.height * 0.68,
        size.width * 0.35,
        size.height * 0.55,
        size.width * 0.57,
        size.height * 0.44,
      );
    canvas.drawPath(route, routePaint);

    final routeCore = Paint()
      ..color = AppColors.royal
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(route, routeCore);

    final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.7);
    for (var i = 0; i < 14; i++) {
      canvas.drawCircle(
        Offset(
          size.width * (0.05 + (i * 0.07)),
          size.height * (0.05 + ((i % 3) * 0.82)),
        ),
        1.2,
        dotPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
