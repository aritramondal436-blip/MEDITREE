import 'package:flutter/material.dart';

import '../core/app_data.dart';
import '../core/app_models.dart';
import '../core/app_state.dart';
import '../core/app_theme.dart';
import '../widgets/benefits_strip.dart';
import '../widgets/featured_service_banner.dart';
import '../widgets/hero_banner.dart';
import '../widgets/home_header.dart';
import '../widgets/home_service_tile.dart';
import '../widgets/nearby_care_map.dart';
import '../widgets/section_header.dart';
import '../widgets/service_illustration.dart';
import 'notifications_screen.dart';
import 'services/ambulance_screen.dart';
import 'services/service_catalog_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onOpenDrawer,
    required this.onBookNow,
  });

  final VoidCallback onOpenDrawer;
  final VoidCallback onBookNow;

  static const _gridServices = [
    ServiceType.ambulance,
    ServiceType.doctors,
    ServiceType.hospitals,
    ServiceType.pharmacy,
  ];

  void _openService(BuildContext context, ServiceType type) {
    if (type == ServiceType.ambulance) {
      Navigator.of(context).push(premiumRoute(const AmbulanceScreen()));
      return;
    }
    final config = catalogFor(type);
    if (config == null) return;
    Navigator.of(context)
        .push(premiumRoute(ServiceCatalogScreen(config: config)));
  }

  ServiceItem _itemFor(ServiceType type) =>
      serviceItems.firstWhere((item) => item.type == type);

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);

    return DecoratedBox(
      decoration: const BoxDecoration(gradient: homeBackgroundGradient),
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 118),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  HomeHeader(
                    name: state.user.firstName,
                    unreadCount: state.unreadNotificationCount,
                    onMenu: onOpenDrawer,
                    onNotifications: () {
                      Navigator.of(context)
                          .push(premiumRoute(const NotificationsScreen()));
                    },
                  ),
                  const SizedBox(height: 22),
                  HeroBanner(onBookNow: onBookNow),
                  const SizedBox(height: 28),
                  SectionHeader(
                    title: 'Our Services',
                    actionLabel: 'View All',
                    onAction: () => _showAllServices(context),
                  ),
                  const SizedBox(height: 14),
                  _ServicesRow(
                    services: [
                      for (final type in _gridServices) _itemFor(type),
                    ],
                    onTap: (type) => _openService(context, type),
                  ),
                  const SizedBox(height: 24),
                  FeaturedServiceCards(
                    onNurse: () => _openService(context, ServiceType.nurses),
                    onBookTest: () => _openService(context, ServiceType.tests),
                  ),
                  const SizedBox(height: 24),
                  NearbyCareMapSection(
                    onViewAll: () =>
                        _openService(context, ServiceType.hospitals),
                  ),
                  const SizedBox(height: 24),
                  const BenefitsStrip(
                    benefits: benefits,
                    backgroundColor: Colors.white,
                    borderColor: Color(0xFFE6EFEC),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showAllServices(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'All services',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Everything MediCare can help you with.',
                  style: TextStyle(
                    color: AppColors.mutedNavy,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 16),
                for (final service in serviceItems)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ServiceSheetTile(
                      service: service,
                      onTap: () {
                        Navigator.pop(sheetContext);
                        _openService(context, service.type);
                      },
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

class _ServicesRow extends StatelessWidget {
  const _ServicesRow({required this.services, required this.onTap});

  final List<ServiceItem> services;
  final ValueChanged<ServiceType> onTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 12.0;
        const minTileWidth = 88.0;
        final scale = MediaQuery.textScalerOf(context).scale(1.0);
        final tileHeight = (168.0 + (scale - 1) * 52.0).clamp(168.0, 280.0);
        final fitted =
            (constraints.maxWidth - gap * (services.length - 1)) /
            services.length;
        final tileWidth = fitted < minTileWidth ? minTileWidth : fitted;

        final row = Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < services.length; i++) ...[
              if (i != 0) const SizedBox(width: gap),
              SizedBox(
                width: tileWidth,
                height: tileHeight,
                child: HomeServiceTile(
                  title: services[i].title,
                  description: services[i].description,
                  assetName: _assetNameFor(services[i].type),
                  icon: services[i].icon,
                  primary: services[i].primary,
                  secondary: services[i].secondary,
                  badge: services[i].type == ServiceType.pharmacy
                      ? 'New'
                      : null,
                  onTap: () => onTap(services[i].type),
                ),
              ),
            ],
          ],
        );

        if (tileWidth <= fitted + 0.5) {
          return row;
        }
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          clipBehavior: Clip.none,
          child: row,
        );
      },
    );
  }
}

class _ServiceSheetTile extends StatelessWidget {
  const _ServiceSheetTile({required this.service, required this.onTap});

  final ServiceItem service;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.aquaMist,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ServiceIllustration(
                assetName: _assetNameFor(service.type),
                fallbackIcon: service.icon,
                primary: service.primary,
                secondary: service.secondary,
                size: 40,
                radius: 12,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      service.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      service.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.mutedNavy,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.subtle,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _assetNameFor(ServiceType type) {
  switch (type) {
    case ServiceType.ambulance:
      return 'ambulance';
    case ServiceType.doctors:
      return 'doctor';
    case ServiceType.hospitals:
      return 'hospital';
    case ServiceType.pharmacy:
      return 'pharmacy';
    case ServiceType.nurses:
      return 'nurses';
    case ServiceType.tests:
      return 'tests';
  }
}
