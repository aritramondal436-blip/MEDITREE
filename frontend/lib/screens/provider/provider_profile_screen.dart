import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/auth_preferences.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';
import '../../state/marketplace_controller.dart';
import '../login_screen.dart';
import 'provider_onboarding_screen.dart';

class ProviderProfileScreen extends StatefulWidget {
  const ProviderProfileScreen({super.key});
  @override
  State<ProviderProfileScreen> createState() => _ProviderProfileScreenState();
}

class _ProviderProfileScreenState extends State<ProviderProfileScreen> {
  bool _signingOut = false;
  bool _refreshing = false;

  Future<void> _logout() async {
    if (_signingOut) return;
    setState(() => _signingOut = true);
    final marketplace = MarketplaceScope.of(context);
    final navigator = Navigator.of(context, rootNavigator: true);
    try {
      await marketplace.clearSession();
      await AuthPreferences.clearSession();
      await AuthService.signOutAll();
      if (!mounted) return;
      navigator.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (r) => false);
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  Future<void> _refreshStatus() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await MarketplaceScope.of(context).refreshStatus();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Status refreshed.')));
    } catch (e) {
      if (!mounted) return;
      final msg = e is ApiException ? e.message : e.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = MarketplaceScope.of(context);
    final p = c.providerProfile;
    final isAdminWithoutProfile = c.isAdmin && p == null;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Provider Profile', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.ink)),
        const SizedBox(height: 12),
        if (isAdminWithoutProfile) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Admin Preview Mode',
                    style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'No provider profile is linked to this admin account. Submit a test profile only if you want to test provider onboarding.',
                    style: TextStyle(color: AppColors.mutedNavy, height: 1.4),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => Scaffold(
                            appBar: AppBar(title: const Text('Provider Onboarding')),
                            body: const SafeArea(child: ProviderOnboardingScreen()),
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.storefront_outlined, size: 18),
                    label: const Text('Submit Test Provider Profile'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        Card(child: ListTile(title: const Text('Account Role'), subtitle: Text(c.role.label))),
        Card(child: ListTile(title: const Text('Name'), subtitle: Text(p?.displayName ?? (c.me?.name.isNotEmpty == true ? c.me!.name : '-')))),
        Card(child: ListTile(title: const Text('Owner'), subtitle: Text(p?.ownerName ?? (c.me?.email ?? '-')))),
        Card(child: ListTile(title: const Text('Type'), subtitle: Text(c.providerType?.label ?? '-'))),
        Card(child: ListTile(title: const Text('Verification'), subtitle: Text(isAdminWithoutProfile ? 'Admin preview' : c.verificationStatus.label))),
        Card(child: ListTile(title: const Text('Phone'), subtitle: Text(p?.phone ?? '-'))),
        Card(child: ListTile(title: const Text('Address'), subtitle: Text(p?.address ?? '-'))),
        Card(child: ListTile(title: const Text('License'), subtitle: Text((p?.licenseNumber ?? '').isEmpty ? '-' : p!.licenseNumber))),
        if ((p?.rejectionReason ?? '').isNotEmpty)
          Card(child: ListTile(title: const Text('Rejection reason'), subtitle: Text(p!.rejectionReason!))),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _refreshing ? null : _refreshStatus,
          icon: _refreshing ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.refresh_rounded),
          label: Text(_refreshing ? 'Refreshing...' : 'Refresh Status'),
        ),
        const SizedBox(height: 8),
        FilledButton.tonalIcon(
          onPressed: _signingOut ? null : _logout,
          icon: const Icon(Icons.logout_rounded),
          label: Text(_signingOut ? 'Signing out...' : 'Logout'),
        ),
      ],
    );
  }
}
