import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_theme.dart';
import '../utils/maps_launcher.dart';

class _PartnerHospital {
  const _PartnerHospital({
    required this.name,
    required this.address,
    required this.phone,
  });

  final String name;
  final String address;
  final String phone;

  String get mapsQuery => '$name, $address';
  String get telUri => 'tel:${phone.replaceAll(' ', '')}';
}

const List<_PartnerHospital> _partnerHospitals = [
  _PartnerHospital(
    name: 'Tata Medical Center',
    address:
        '14, MAR(E-W), DH Block (Newtown), Action Area I, New Town, Kolkata 700160',
    phone: '033 6605 7000',
  ),
  _PartnerHospital(
    name: 'Ohio Hospital & Medical Centre',
    address:
        'Service Road, Plot No. DG-6, Street Number 358, New Town, Kolkata 700156',
    phone: '033 6602 6602',
  ),
  _PartnerHospital(
    name: 'Sankara Nethralaya Newtown',
    address:
        'Premises No: 25-3333, Plot No. DJ16, DJ Block (Newtown), Action Area 1D, New Town, Kolkata 700107',
    phone: '033 6657 6000',
  ),
];

class NearbyCareMapSection extends StatelessWidget {
  const NearbyCareMapSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SectionHeader(
                icon: Icons.near_me_rounded,
                iconColor: AppColors.royal,
                iconBg: AppColors.softBlue,
                title: 'Find Nearby Care',
                subtitle: 'Open trusted care around you in Google Maps',
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 420;
                  final aspectRatio = wide ? 2.8 : 2.35;
                  return GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: aspectRatio,
                    children: [
                      _CareTypeCard(
                        key: const Key('nearby-care-hospitals'),
                        icon: Icons.local_hospital_rounded,
                        label: 'Nearby Hospitals',
                        color: const Color(0xFF2563EB),
                        onTap: () => openGoogleMaps('hospitals near me', context: context),
                      ),
                      _CareTypeCard(
                        key: const Key('nearby-care-clinics'),
                        icon: Icons.medical_services_rounded,
                        label: 'Nearby Clinics',
                        color: AppColors.doctorPurple,
                        onTap: () => openGoogleMaps('clinics near me', context: context),
                      ),
                      _CareTypeCard(
                        key: const Key('nearby-care-pharmacies'),
                        icon: Icons.local_pharmacy_rounded,
                        label: 'Nearby Pharmacies',
                        color: AppColors.pharmacyGreen,
                        onTap: () => openGoogleMaps('pharmacies near me', context: context),
                      ),
                      _CareTypeCard(
                        key: const Key('nearby-care-diagnostics'),
                        icon: Icons.biotech_rounded,
                        label: 'Nearby Diagnostics',
                        color: const Color(0xFFF43F5E),
                        onTap: () => openGoogleMaps('diagnostic centers near me', context: context),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SectionHeader(
                icon: Icons.apartment_rounded,
                iconColor: AppColors.deepTeal,
                iconBg: Color(0xFFEAFBF5),
                title: 'Partner Hospitals',
                subtitle: 'Trusted care partners near you',
              ),
              const SizedBox(height: 14),
              for (var i = 0; i < _partnerHospitals.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                _PartnerHospitalCard(hospital: _partnerHospitals[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _PartnerHospitalCard extends StatelessWidget {
  const _PartnerHospitalCard({required this.hospital});

  final _PartnerHospital hospital;

  Future<void> _call(BuildContext context) async {
    final uri = Uri.parse(hospital.telUri);
    try {
      final launched = await launchUrl(uri);
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not start phone call.')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not start phone call.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      key: Key('partner-hospital-${hospital.name}'),
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.royal.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.local_hospital_rounded,
                  color: AppColors.royal,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hospital.name,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      hospital.address,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          InkWell(
            key: Key('partner-phone-${hospital.name}'),
            onTap: () => _call(context),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.call_rounded, size: 15, color: AppColors.royal),
                  const SizedBox(width: 6),
                  Text(
                    hospital.phone,
                    style: const TextStyle(
                      color: AppColors.royal,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: Key('open-maps-${hospital.name}'),
              onPressed: () => openGoogleMaps(hospital.mapsQuery, context: context),
              icon: const Icon(Icons.directions_rounded, size: 18),
              label: const Text(
                'Open in Google Maps',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: child,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: iconBg,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: iconColor, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CareTypeCard extends StatelessWidget {
  const _CareTypeCard({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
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
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: color, size: 19),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
              ),
              const Icon(Icons.arrow_outward_rounded, size: 15, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}
