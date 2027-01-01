import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/auth_preferences.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';
import '../../state/marketplace_controller.dart';
import '../../widgets/workspace_switcher.dart';
import 'admin_audit_log_screen.dart';
import 'admin_dashboard_screen.dart';
import 'admin_operations_screen.dart';
import 'admin_provider_verification_screen.dart';
import 'admin_users_screen.dart';

class AdminPanelShell extends StatefulWidget {
  const AdminPanelShell({super.key});
  @override
  State<AdminPanelShell> createState() => _AdminPanelShellState();
}

class _AdminPanelShellState extends State<AdminPanelShell> {
  int _index = 0;
  bool _signingOut = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      try {
        await MarketplaceScope.of(context).refreshForActiveWorkspace();
      } catch (e) {
        if (!mounted) return;
        final msg = e is ApiException ? e.message : e.toString().replaceFirst('Exception: ', '');
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    });
  }

  Future<void> _logout() async {
    if (_signingOut) return;
    setState(() => _signingOut = true);
    final marketplace = MarketplaceScope.of(context);
    try {
      await AuthPreferences.clearSession();
      await marketplace.clearSession();
      await AuthService.signOutAll();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to sign out. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = const <Widget>[
      AdminDashboardScreen(),
      AdminProviderVerificationScreen(),
      AdminUsersScreen(),
      AdminOperationsScreen(),
      AdminAuditLogScreen(),
    ];
    final items = const [
      (icon: Icons.dashboard_outlined, label: 'Overview'),
      (icon: Icons.verified_user_outlined, label: 'Verify'),
      (icon: Icons.people_outline, label: 'Users'),
      (icon: Icons.monitor_heart_outlined, label: 'Ops'),
      (icon: Icons.history_rounded, label: 'Audit'),
    ];

    final appBar = AppBar(
      backgroundColor: Colors.white.withValues(alpha: 0.92),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      title: const Text(
        'Admin Panel',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: AppColors.ink,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
      ),
      actions: [
        const Center(child: WorkspaceSwitcherButton()),
        const SizedBox(width: 4),
        IconButton(
          key: const Key('admin-logout-button'),
          tooltip: 'Logout',
          onPressed: _signingOut ? null : _logout,
          icon: const Icon(Icons.logout_rounded, color: AppColors.muted),
        ),
        const SizedBox(width: 4),
      ],
    );

    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 980;
      final content = SafeArea(top: false, child: pages[_index]);
      if (wide) {
        return Scaffold(
          appBar: appBar,
          body: Row(children: [
            NavigationRail(
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              labelType: NavigationRailLabelType.all,
              destinations: [for (final item in items) NavigationRailDestination(icon: Icon(item.icon), label: Text(item.label))],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: content),
          ]),
        );
      }
      return Scaffold(
        appBar: appBar,
        body: content,
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: [for (final item in items) NavigationDestination(icon: Icon(item.icon), label: item.label)],
        ),
      );
    });
  }
}
