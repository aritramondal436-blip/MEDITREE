import 'package:flutter/material.dart';

import '../core/app_data.dart';
import '../core/app_models.dart';
import '../core/app_state.dart';
import '../core/app_theme.dart';
import '../widgets/benefits_strip.dart';
import '../widgets/hero_banner.dart';
import '../widgets/home_background.dart';
import '../widgets/home_header.dart';
import '../widgets/home_service_tile.dart';
import '../widgets/nearby_care_map.dart';
import '../widgets/section_header.dart';
import '../widgets/service_icon_badge.dart';
import 'notifications_screen.dart';
import 'nearby_hospitals_screen.dart';
import 'marketplace_orders_screen.dart';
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

  static const _homeServiceDescriptions = {
    ServiceType.ambulance: '24/7 rapid response',
    ServiceType.doctors: 'Emergency & routine',
    ServiceType.hospitals: 'Nearby beds & care',
    ServiceType.pharmacy: 'Medicines delivered',
  };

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

    return Stack(
      fit: StackFit.expand,
      children: [
        const HomeBackground(),
        SafeArea(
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
                    const SizedBox(height: 24),
                    SectionHeader(
                      title: 'Our Services',
                      actionLabel: 'View All',
                      onAction: () => _showAllServices(context),
                    ),
                    const SizedBox(height: 12),
                    _ServicesGrid(
                      services: [
                        for (final type in _gridServices) _itemFor(type),
                      ],
                      descriptions: _homeServiceDescriptions,
                      onTap: (type) => _openService(context, type),
                    ),
                    const SizedBox(height: 24),
                    _MyOrdersCard(
                      onTap: () {
                        Navigator.of(context)
                            .push(premiumRoute(const MarketplaceOrdersScreen()));
                      },
                    ),
                    const SizedBox(height: 24),
                    NearbyCareMapSection(
                      onViewAll: () {
                        Navigator.of(context)
                            .push(premiumRoute(const NearbyHospitalsScreen()));
                      },
                    ),
                    const SizedBox(height: 24),
                    BenefitsStrip(
                      benefits: benefits,
                      backgroundColor: Colors.white,
                      borderColor: const Color(0xFFE6EFEC),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showAllServices(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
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
                  'Everything MediTree can help you with.',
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

class _ServicesGrid extends StatelessWidget {
  const _ServicesGrid({
    required this.services,
    required this.descriptions,
    required this.onTap,
  });

  final List<ServiceItem> services;
  final Map<ServiceType, String> descriptions;
  final ValueChanged<ServiceType> onTap;

  Widget _card(ServiceItem service, {required bool compact}) {
    return HomeServiceTile(
      type: service.type,
      title: service.title,
      description: descriptions[service.type] ?? service.description,
      compact: compact,
      onTap: () => onTap(service.type),
    );
  }

  Widget _row(ServiceItem left, ServiceItem right, {required bool compact}) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: _card(left, compact: compact)),
          const SizedBox(width: 12),
          Expanded(child: _card(right, compact: compact)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 320;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _row(services[0], services[1], compact: compact),
            const SizedBox(height: 12),
            _row(services[2], services[3], compact: compact),
          ],
        );
      },
    );
  }
}

class _MyOrdersCard extends StatelessWidget {
  const _MyOrdersCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const Key('dashboard-my-orders'),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.emerald.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.receipt_long_outlined,
                    color: AppColors.emerald,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'My Orders',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'View and track your marketplace orders',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.subtle,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ServiceSheetTile extends StatelessWidget {
  const _ServiceSheetTile({required this.service, required this.onTap});

  final ServiceItem service;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFECEEF2)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              children: [
                ServiceIconBadge(type: service.type, size: 38, radius: 11),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        service.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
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
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.subtle,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
