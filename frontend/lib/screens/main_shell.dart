import 'package:flutter/material.dart';

import '../core/app_data.dart';
import '../core/app_models.dart';
import '../core/app_state.dart';
import '../core/app_theme.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/app_drawer.dart';
import '../widgets/gradient_icon.dart';
import 'appointments_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'reports_screen.dart';
import 'services/ambulance_screen.dart';
import 'services/service_catalog_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = AppScope.of(context);
      if (state.isAuthenticated && !state.hasLoadedOnce) {
        state.loadAll();
      }
    });
  }

  void _selectTab(int index) {
    if (_index == index) return;
    setState(() => _index = index);
  }

  void _selectFromDrawer(int index) {
    _scaffoldKey.currentState?.closeDrawer();
    _selectTab(index);
  }

  void _pushPage(Widget page) {
    Navigator.of(context).push(premiumRoute(page));
  }

  void _openService(ServiceType type) {
    if (type == ServiceType.ambulance) {
      _pushPage(const AmbulanceScreen());
      return;
    }
    final config = catalogFor(type);
    if (config != null) {
      _pushPage(ServiceCatalogScreen(config: config));
    }
  }

  void _showQuickBooking() {
    final ambulanceService = serviceItems.firstWhere(
      (item) => item.type == ServiceType.ambulance,
    );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Quick booking',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'What do you need help with today?',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 18),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.42,
                  children: [
                    _QuickOption(
                      title: 'Doctor visit',
                      subtitle: 'Clinic or home',
                      icon: Icons.medical_services_rounded,
                      color: const Color(0xFF4F46E5),
                      onTap: () {
                        Navigator.pop(sheetContext);
                        _openService(ServiceType.doctors);
                      },
                    ),
                    _QuickOption(
                      title: 'Blood test',
                      subtitle: 'Home collection',
                      icon: Icons.bloodtype_rounded,
                      color: const Color(0xFFF43F5E),
                      onTap: () {
                        Navigator.pop(sheetContext);
                        _openService(ServiceType.tests);
                      },
                    ),
                    _QuickOption(
                      title: 'Pharmacy',
                      subtitle: 'Express delivery',
                      icon: Icons.medication_rounded,
                      color: const Color(0xFF14B8A6),
                      onTap: () {
                        Navigator.pop(sheetContext);
                        _openService(ServiceType.pharmacy);
                      },
                    ),
                    _QuickOption(
                      title: 'Ambulance',
                      subtitle: 'Rapid response',
                      icon: Icons.airport_shuttle_rounded,
                      color: ambulanceService.primary,
                      secondary: ambulanceService.secondary,
                      onTap: () {
                        Navigator.pop(sheetContext);
                        _openService(ServiceType.ambulance);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.softBlue,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.support_agent_rounded,
                        color: AppColors.royal,
                        size: 20,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Need help choosing? Our care team is available 24x7.',
                          style: TextStyle(
                            color: AppColors.royalDark,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showHelp() {
    _scaffoldKey.currentState?.closeDrawer();
    Future<void>.delayed(const Duration(milliseconds: 220), () {
      if (!mounted) return;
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
                  'Help & support',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'We are here for you, every day of the year.',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 18),
                _HelpTile(
                  icon: Icons.call_rounded,
                  title: 'Call care team',
                  subtitle: '1800 200 3000 - 24x7',
                  color: AppColors.royal,
                  onTap: () {
                    Navigator.pop(sheetContext);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Care team: 1800 200 3000')),
                    );
                  },
                ),
                const SizedBox(height: 10),
                _HelpTile(
                  icon: Icons.chat_bubble_rounded,
                  title: 'Chat with us',
                  subtitle: 'Typical reply in 2 minutes',
                  color: AppColors.teal,
                  onTap: () {
                    Navigator.pop(sheetContext);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'A care advisor will be with you shortly.',
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),
                _HelpTile(
                  icon: Icons.mail_rounded,
                  title: 'Email support',
                  subtitle: 'care@medicare.app',
                  color: AppColors.purple,
                  onTap: () {
                    Navigator.pop(sheetContext);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Write to us at care@medicare.app'),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);

    return Scaffold(
      key: _scaffoldKey,
      drawer: AppDrawer(
        user: state.user,
        selectedIndex: _index,
        onSelect: _selectFromDrawer,
        onEmergency: () {
          _scaffoldKey.currentState?.closeDrawer();
          _openService(ServiceType.ambulance);
        },
        onHelp: _showHelp,
      ),
      body: Column(
        children: [
          if (state.errorMessage != null)
            Material(
              color: AppColors.danger.withValues(alpha: 0.1),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: AppColors.danger,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        state.errorMessage!,
                        style: const TextStyle(
                          color: AppColors.danger,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => state.loadAll(),
                      icon: const Icon(
                        Icons.refresh_rounded,
                        color: AppColors.danger,
                        size: 18,
                      ),
                      tooltip: 'Retry loading data',
                    ),
                    IconButton(
                      onPressed: state.clearError,
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.danger,
                        size: 18,
                      ),
                      tooltip: 'Dismiss',
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: IndexedStack(
              index: _index,
              children: [
                HomeScreen(
                  onOpenDrawer: () => _scaffoldKey.currentState?.openDrawer(),
                  onBookNow: _showQuickBooking,
                ),
                const AppointmentsScreen(),
                const ReportsScreen(),
                const ProfileScreen(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _index,
        onSelected: _selectTab,
        onPlus: _showQuickBooking,
      ),
    );
  }
}

class _QuickOption extends StatelessWidget {
  const _QuickOption({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
    this.secondary,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color? secondary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              GradientIcon(
                icon: icon,
                primary: color,
                secondary: secondary ?? Color.lerp(color, Colors.white, 0.4)!,
                size: 38,
                radius: 12,
                glow: false,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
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
            ],
          ),
        ),
      ),
    );
  }
}

class _HelpTile extends StatelessWidget {
  const _HelpTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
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
          padding: const EdgeInsets.all(13),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 19),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.subtle,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
