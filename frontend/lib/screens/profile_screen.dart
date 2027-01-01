import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_constants.dart';
import '../core/app_models.dart';
import '../core/app_state.dart';
import '../core/app_theme.dart';
import '../core/auth_preferences.dart';
import '../services/auth_service.dart';
import '../state/marketplace_controller.dart';
import '../widgets/app_chip.dart';
import '../widgets/gradient_button.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/workspace_switcher.dart';
import 'edit_profile_screen.dart';
import 'login_screen.dart';
import 'provider/provider_onboarding_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.signOut});

  final Future<void> Function()? signOut;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isSigningOut = false;

  Future<void> _logout(BuildContext context) async {
    if (_isSigningOut) return;
    final state = AppScope.of(context);
    final marketplace = MarketplaceScope.maybeOf(context);
    final navigator = Navigator.of(context, rootNavigator: true);
    setState(() => _isSigningOut = true);
    try {
      await AuthPreferences.clearSession();
      await marketplace?.clearSession();
      if (!context.mounted) return;
      if (widget.signOut != null) {
        await widget.signOut!();
      } else {
        await AuthService.signOutAll();
      }
      if (!context.mounted) return;
      state.clear();
      navigator.pushAndRemoveUntil(
        premiumRoute(const LoginScreen()),
        (route) => false,
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to sign out. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _isSigningOut = false);
    }
  }

  void _openEdit(BuildContext context) {
    Navigator.of(context).push(premiumRoute(const EditProfileScreen()));
  }

  void _showSettings(BuildContext context) {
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
                'Settings',
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 14),
              _SettingsTile(
                icon: Icons.privacy_tip_rounded,
                title: 'Privacy & security',
                subtitle: 'Control who can see your health data',
                onTap: () {
                  Navigator.pop(sheetContext);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Privacy settings are up to date.'),
                    ),
                  );
                },
              ),
              _SettingsTile(
                icon: Icons.help_center_rounded,
                title: 'Help & support',
                subtitle:
                    'Call ${AppConstants.meditreeHelplineDisplay}, available 24x7',
                onTap: () {
                  Navigator.pop(sheetContext);
                  _showHelplineSheet(context);
                },
              ),
              _SettingsTile(
                icon: Icons.info_rounded,
                title: 'About MediTree',
                subtitle: 'Version 1.0.0',
                onTap: () {
                  Navigator.pop(sheetContext);
                  showAboutDialog(
                    context: context,
                    applicationName: 'MediTree',
                    applicationVersion: '1.0.0',
                    applicationIcon: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.royal, AppColors.sky],
                        ),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Icon(
                        Icons.health_and_safety_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    children: const [
                      Text(
                        'Premium healthcare services, appointments and reports in one place.',
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _copyNumber(
    BuildContext context,
    String displayNumber, {
    String? message,
  }) async {
    await Clipboard.setData(ClipboardData(text: displayNumber));
    if (!context.mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(message ?? 'Copied $displayNumber to clipboard.'),
      ),
    );
  }

  Future<void> _dialOrCopy(
    BuildContext context, {
    required String rawNumber,
    required String displayNumber,
  }) async {
    final uri = Uri(scheme: 'tel', path: rawNumber);
    if (kIsWeb) {
      var launched = false;
      try {
        launched = await launchUrl(uri, mode: LaunchMode.platformDefault);
      } catch (_) {
        launched = false;
      }
      if (!launched && context.mounted) {
        await _copyNumber(
          context,
          displayNumber,
          message: 'Dialer unavailable. Copied $displayNumber to clipboard.',
        );
      }
      return;
    }

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        await _copyNumber(
          context,
          displayNumber,
          message: 'Could not open dialer. Copied $displayNumber to clipboard.',
        );
      }
    } catch (_) {
      if (!context.mounted) return;
      await _copyNumber(
        context,
        displayNumber,
        message: 'Could not open dialer. Copied $displayNumber to clipboard.',
      );
    }
  }

  void _showHelplineSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.support_agent_rounded,
                      color: AppColors.danger,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          AppConstants.meditreeHelplineName,
                          style: TextStyle(
                            color: AppColors.ink,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            const Text(
                              AppConstants.meditreeHelplineDisplay,
                              style: TextStyle(
                                color: AppColors.royal,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.warning.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: AppColors.warning.withValues(
                                    alpha: 0.35,
                                  ),
                                ),
                              ),
                              child: const Text(
                                'Prototype / Demo Helpline',
                                style: TextStyle(
                                  color: Color(0xFF92400E),
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      key: const Key('helpline-open-dialer'),
                      onPressed: () => _dialOrCopy(
                        sheetContext,
                        rawNumber: AppConstants.meditreeHelplineRaw,
                        displayNumber: AppConstants.meditreeHelplineDisplay,
                      ),
                      icon: const Icon(Icons.call_rounded, size: 18),
                      label: const Text('Open Dialer'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.royal,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('helpline-copy-number'),
                      onPressed: () => _copyNumber(
                        sheetContext,
                        AppConstants.meditreeHelplineDisplay,
                      ),
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const Text('Copy Number'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.ink,
                        side: const BorderSide(color: AppColors.border),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFECACA)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Life-threatening emergency? Call 108 (Ambulance) or 112 (National Emergency)',
                      style: TextStyle(
                        color: Color(0xFF991B1B),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ActionChip(
                          key: const Key('helpline-chip-108'),
                          avatar: const Icon(
                            Icons.emergency_rounded,
                            size: 15,
                            color: Color(0xFFB91C1C),
                          ),
                          label: const Text('Call 108'),
                          onPressed: () => _dialOrCopy(
                            sheetContext,
                            rawNumber: '108',
                            displayNumber: '108',
                          ),
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFFFCA5A5)),
                          labelStyle: const TextStyle(
                            color: Color(0xFFB91C1C),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        ActionChip(
                          key: const Key('helpline-chip-112'),
                          avatar: const Icon(
                            Icons.call_rounded,
                            size: 15,
                            color: Color(0xFFB91C1C),
                          ),
                          label: const Text('Call 112'),
                          onPressed: () => _dialOrCopy(
                            sheetContext,
                            rawNumber: '112',
                            displayNumber: '112',
                          ),
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFFFCA5A5)),
                          labelStyle: const TextStyle(
                            color: Color(0xFFB91C1C),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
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

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final user = state.user;
    final firebaseUser = _safeCurrentUser();
    final marketplaceUid = MarketplaceScope.maybeOf(context)?.me?.uid;
    final storageKey = avatarStorageKey(
      uid: (firebaseUser?.uid.trim().isNotEmpty == true)
          ? firebaseUser!.uid.trim()
          : marketplaceUid,
      email: user.email,
    );
    final avatarNetworkUrl = user.photoUrl.trim().isNotEmpty
        ? user.photoUrl.trim()
        : firebaseUser?.photoURL;
    final totalAppointments = state.appointments.length;
    final totalReports = state.reports.length;

    return ColoredBox(
      color: Colors.transparent,
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 116),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'My Profile',
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                      ),
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: AppShadows.card,
                    ),
                    child: IconButton(
                      onPressed: () => _showSettings(context),
                      icon: const Icon(
                        Icons.tune_rounded,
                        color: AppColors.ink,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _ProfileHero(
                user: user,
                avatarStorageKey: storageKey,
                avatarNetworkUrl: avatarNetworkUrl,
                avatarRevision: state.avatarRevision,
                onEdit: () => _openEdit(context),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  _StatCard(
                    value: '$totalAppointments',
                    label: 'Appointments',
                    icon: Icons.calendar_month_rounded,
                    color: AppColors.royal,
                  ),
                  const SizedBox(width: 10),
                  _StatCard(
                    value: '$totalReports',
                    label: 'Reports',
                    icon: Icons.description_rounded,
                    color: AppColors.teal,
                  ),
                  const SizedBox(width: 10),
                  _StatCard(
                    value: 'Plus',
                    label: 'Membership',
                    icon: Icons.workspace_premium_rounded,
                    color: AppColors.warning,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _SectionTitle(
                title: 'Personal information',
                action: 'Edit',
                onAction: () => _openEdit(context),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: AppShadows.card,
                ),
                child: Column(
                  children: [
                    _InfoRow(
                      icon: Icons.phone_outlined,
                      label: 'Phone',
                      value: user.phone,
                    ),
                    const Divider(height: 22),
                    _InfoRow(
                      icon: Icons.mail_outline_rounded,
                      label: 'Email',
                      value: user.email,
                    ),
                    const Divider(height: 22),
                    _InfoRow(
                      icon: Icons.location_on_outlined,
                      label: 'Address',
                      value: user.address,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _SectionTitle(
                title: 'Health snapshot',
                action: 'Edit',
                onAction: () => _openEdit(context),
              ),
              const SizedBox(height: 10),
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                shadowColor: Colors.black,
                elevation: 0,
                child: InkWell(
                  key: const Key('health-snapshot-card'),
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => _openEdit(context),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: AppShadows.card,
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            _HealthChip(
                              label: 'Blood group',
                              value: user.bloodGroup,
                              color: AppColors.danger,
                            ),
                            const SizedBox(width: 10),
                            _HealthChip(
                              label: 'Height',
                              value: user.height,
                              color: AppColors.royal,
                            ),
                            const SizedBox(width: 10),
                            _HealthChip(
                              label: 'Weight',
                              value: user.weight,
                              color: AppColors.teal,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              color: AppColors.warning,
                              size: 17,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Allergies: ${user.allergies.trim().isEmpty ? 'Not set' : user.allergies}',
                                style: TextStyle(
                                  color: user.allergies.trim().isEmpty
                                      ? AppColors.subtle
                                      : AppColors.muted,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const _SectionTitle(title: 'Marketplace'),
              const SizedBox(height: 10),
              if (MarketplaceScope.maybeOf(context)?.canSwitchWorkspace == true)
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: AppShadows.card,
                  ),
                  child: const WorkspaceSwitcherSection(),
                )
              else
                Container(
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: AppShadows.card),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      leading: const _TintIcon(icon: Icons.storefront_rounded, color: AppColors.emerald),
                      title: const Text(
                        'Become a provider',
                        style: TextStyle(color: AppColors.ink, fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        MarketplaceScope.maybeOf(context)?.hasProviderApplication == true
                            ? 'Status: ${MarketplaceScope.maybeOf(context)?.verificationStatus.label ?? 'Pending'}'
                            : 'List your services on MediTree',
                        style: const TextStyle(color: AppColors.muted, fontSize: 9, fontWeight: FontWeight.w500),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.subtle),
                      onTap: () {
                        final c = MarketplaceScope.maybeOf(context);
                        if (c == null) return;
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => Scaffold(
                              appBar: AppBar(title: const Text('Provider Onboarding')),
                              body: const SafeArea(child: ProviderOnboardingScreen()),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              const SizedBox(height: 24),
              const _SectionTitle(title: 'Preferences'),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: AppShadows.card,
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      SwitchListTile.adaptive(
                        value: state.notificationsEnabled,
                        onChanged: state.setNotificationsEnabled,
                        activeTrackColor: AppColors.royal,
                        secondary: _TintIcon(
                          icon: Icons.notifications_active_rounded,
                          color: AppColors.royal,
                        ),
                        title: const Text(
                          'Push notifications',
                          style: TextStyle(
                            color: AppColors.ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: const Text(
                          'Appointment reminders and report updates',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 9,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const Divider(indent: 16, endIndent: 16),
                      SwitchListTile.adaptive(
                        value: state.biometricEnabled,
                        onChanged: state.setBiometricEnabled,
                        activeTrackColor: AppColors.royal,
                        secondary: _TintIcon(
                          icon: Icons.fingerprint_rounded,
                          color: AppColors.purple,
                        ),
                        title: const Text(
                          'Biometric login',
                          style: TextStyle(
                            color: AppColors.ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: const Text(
                          'Use fingerprint or face unlock',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 9,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const _SectionTitle(title: 'Emergency contact'),
              const SizedBox(height: 10),
              _EmergencyContactCard(
                contactName: user.emergencyContactName,
                contactPhone: user.emergencyContactPhone,
                onViewHelpline: () => _showHelplineSheet(context),
                onEditPersonal: () => _openEdit(context),
              ),
              const SizedBox(height: 22),
              GradientButton(
                label: 'Edit profile',
                icon: Icons.edit_rounded,
                onPressed: () => _openEdit(context),
              ),
              const SizedBox(height: 12),
              Material(
                key: const Key('logout-button'),
                color: AppColors.danger.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  onTap: _isSigningOut ? null : () => _logout(context),
                  borderRadius: BorderRadius.circular(18),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.logout_rounded,
                          color: AppColors.danger,
                          size: 18,
                        ),
                        const SizedBox(width: 9),
                        Text(
                          _isSigningOut ? 'Signing out...' : 'Logout',
                          style: const TextStyle(
                            color: AppColors.danger,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Center(
                child: Text(
                  'MediTree - Your Health, Our Priority',
                  style: TextStyle(
                    color: AppColors.subtle,
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(height: 110),
            ],
          ),
        ),
      ),
    );
  }
}

User? _safeCurrentUser() {
  try {
    return FirebaseAuth.instance.currentUser;
  } catch (_) {
    return null;
  }
}

class _EmergencyContactCard extends StatelessWidget {
  const _EmergencyContactCard({
    required this.contactName,
    required this.contactPhone,
    required this.onViewHelpline,
    required this.onEditPersonal,
  });

  final String contactName;
  final String contactPhone;
  final VoidCallback onViewHelpline;
  final VoidCallback onEditPersonal;

  @override
  Widget build(BuildContext context) {
    final trimmedName = contactName.trim();
    final trimmedPhone = contactPhone.trim();
    final hasPersonal = trimmedName.isNotEmpty || trimmedPhone.isNotEmpty;

    final personalTitle = trimmedName.isNotEmpty
        ? trimmedName
        : 'Personal emergency contact';
    final personalSubtitle = hasPersonal
        ? (trimmedPhone.isNotEmpty
              ? trimmedPhone
              : 'Tap Edit profile to add phone')
        : 'Not set — tap Edit profile to add';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppShadows.card,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.support_agent_rounded,
                      color: AppColors.danger,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppConstants.meditreeHelplineName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          '${AppConstants.meditreeHelplineDisplay} (Toll-free • Demo)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    key: const Key('helpline-view-button'),
                    onPressed: onViewHelpline,
                    child: const Text(
                      'View',
                      style: TextStyle(fontSize: 11.5),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, indent: 16, endIndent: 16),
            InkWell(
              key: const Key('personal-emergency-contact-row'),
              onTap: onEditPersonal,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.danger.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.emergency_rounded,
                        color: AppColors.danger,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            personalTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            personalSubtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: hasPersonal
                                  ? AppColors.muted
                                  : AppColors.subtle,
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: onEditPersonal,
                      child: const Text(
                        'Edit',
                        style: TextStyle(fontSize: 11.5),
                      ),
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

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({
    required this.user,
    required this.avatarStorageKey,
    this.avatarNetworkUrl,
    this.avatarRevision = 0,
    required this.onEdit,
  });

  final UserProfile user;
  final String avatarStorageKey;
  final String? avatarNetworkUrl;
  final int avatarRevision;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.royalDark, AppColors.royal, Color(0xFF2563EB)],
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: AppColors.royal.withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -34,
            top: -36,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.07),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Column(
            children: [
              Row(
                children: [
                  ProfileAvatar(
                    storageKey: avatarStorageKey,
                    initials: user.initials,
                    networkImageUrl: avatarNetworkUrl,
                    revision: avatarRevision,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          user.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72),
                            fontSize: 9.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 7),
                        const AppChip(
                          label: 'Verified patient',
                          color: Colors.white,
                          icon: Icons.verified_rounded,
                          dense: true,
                        ),
                      ],
                    ),
                  ),
                  Material(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      onTap: onEdit,
                      borderRadius: BorderRadius.circular(12),
                      child: const SizedBox(
                        width: 38,
                        height: 38,
                        child: Icon(
                          Icons.edit_rounded,
                          color: Colors.white,
                          size: 17,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.workspace_premium_rounded,
                      color: Color(0xFFFDE68A),
                      size: 17,
                    ),
                    const SizedBox(width: 7),
                    const Expanded(
                      child: Text(
                        'MediTree Plus member',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      user.memberSince.replaceFirst('Member since ', 'Since '),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.66),
                        fontSize: 8.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
  });

  final String value;
  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 9),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: AppShadows.card,
        ),
        child: Column(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: color, size: 17),
            ),
            const SizedBox(height: 7),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 14,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 8,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 15,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.25,
            ),
          ),
        ),
        if (action != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 0),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              action!,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final isEmpty = value.trim().isEmpty;
    final display = isEmpty ? 'Not set' : value;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: AppColors.muted, size: 17),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.subtle,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                display,
                style: TextStyle(
                  color: isEmpty ? AppColors.subtle : AppColors.ink,
                  fontSize: 10.5,
                  fontWeight: isEmpty ? FontWeight.w500 : FontWeight.w600,
                  fontStyle: isEmpty ? FontStyle.italic : FontStyle.normal,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HealthChip extends StatelessWidget {
  const _HealthChip({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isEmpty = value.trim().isEmpty;
    final display = isEmpty ? 'Not set' : value;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 7.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              display,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isEmpty ? AppColors.subtle : color,
                fontSize: isEmpty ? 10.5 : 12,
                fontWeight: isEmpty ? FontWeight.w600 : FontWeight.w800,
                fontStyle: isEmpty ? FontStyle.italic : FontStyle.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TintIcon extends StatelessWidget {
  const _TintIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 19),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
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
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: AppColors.royal, size: 18),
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
      ),
    );
  }
}
