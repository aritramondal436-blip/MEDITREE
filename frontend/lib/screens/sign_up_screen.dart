import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/app_theme.dart';
import '../services/api_service.dart';
import '../widgets/auth/auth_background.dart';
import '../widgets/auth/auth_card.dart';
import '../widgets/auth/auth_decorations.dart';
import '../widgets/auth/auth_divider.dart';
import '../widgets/auth/auth_google_button.dart';
import '../widgets/auth/auth_primary_button.dart';
import '../widgets/auth/auth_stethoscope_illustration.dart';
import '../widgets/auth/auth_text_field.dart';
import '../widgets/auth/medicare_logo.dart';
import 'main_shell.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  final FocusNode _nameFocus = FocusNode();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _phoneFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  final FocusNode _confirmFocus = FocusNode();

  bool _isSubmitting = false;
  String? _nameError;
  String? _emailError;
  String? _phoneError;
  String? _passwordError;
  String? _confirmError;

  @override
  void dispose() {
    _nameFocus.dispose();
    _emailFocus.dispose();
    _phoneFocus.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _focus(FocusNode node) => FocusScope.of(context).requestFocus(node);

  void _goBack() {
    final NavigatorState navigator = Navigator.of(context);
    if (navigator.canPop()) navigator.pop();
  }

  void _handleGoogleSignUp() {
    _showMessage('Google sign-up is coming soon');
  }

  Future<void> _submit() async {
    final String name = _nameController.text.trim();
    final String email = _emailController.text.trim();
    final String phone = _phoneController.text.trim();
    final String password = _passwordController.text;
    final String confirm = _confirmController.text;

    final bool validEmail = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
        .hasMatch(email);
    final bool validPhone =
        RegExp(r'^\+?[\d\s-]{7,15}$').hasMatch(phone) &&
        phone.replaceAll(RegExp(r'\D'), '').length >= 7;

    setState(() {
      _nameError = name.isEmpty ? 'Full name is required' : null;
      _emailError = email.isEmpty
          ? 'Email address is required'
          : validEmail
          ? null
          : 'Enter a valid email address';
      _phoneError = phone.isEmpty
          ? 'Phone number is required'
          : validPhone
          ? null
          : 'Enter a valid phone number';
      _passwordError = password.isEmpty
          ? 'Password is required'
          : password.length < 6
          ? 'Password must be at least 6 characters'
          : null;
      _confirmError = confirm.isEmpty
          ? 'Please confirm your password'
          : confirm != password
          ? 'Passwords do not match'
          : null;
    });

    if (_nameError != null ||
        _emailError != null ||
        _phoneError != null ||
        _passwordError != null ||
        _confirmError != null) {
      _showMessage('Please check the highlighted fields');
      return;
    }
    if (_isSubmitting) return;

    setState(() => _isSubmitting = true);
    try {
      final credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email, password: password);
      await credential.user?.updateDisplayName(name);
      try {
        await ApiService.updateProfile({
          'name': name,
          'email': email,
          'phone': phone,
          'address': '',
          'bloodGroup': '',
          'height': '',
          'weight': '',
          'allergies': '',
        });
      } catch (_) {
        // Profile will be created on first load; continue to home.
      }
      if (!mounted) return;
      final state = AppScope.of(context);
      try {
        await state.loadAll();
      } catch (_) {}
      if (!mounted) return;
      _showMessage('Account created successfully.');
      Navigator.of(context).pushAndRemoveUntil(
        premiumRoute(const MainShell()),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      _showMessage(_friendlyAuthError(e));
    } catch (_) {
      _showMessage('Unable to create account. Please try again.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  String _friendlyAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'An account already exists for this email.';
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'network-request-failed':
        return 'Network error. Check your connection and try again.';
      default:
        return e.message ?? 'Unable to create account. Please try again.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final Size viewport = MediaQuery.sizeOf(context);
    final double bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final double illustrationHeight = (viewport.height * 0.17).clamp(
      108.0,
      150.0,
    );

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          const AuthBackground(),
          const AuthDecorations(),
          SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, 12, 20, 24 + bottomInset),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: _BackButton(onPressed: _goBack),
                          ),
                          const MedicareLogo(iconSize: 44, titleSize: 25),
                        ],
                      ),
                      SizedBox(height: illustrationHeight * 0.1),
                      SizedBox(
                        height: illustrationHeight,
                        child: const Center(
                          child: AuthStethoscopeIllustration(),
                        ),
                      ),
                      SizedBox(height: illustrationHeight * 0.08),
                      AuthCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Create Your Account',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.darkNavy,
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.8,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Join MediCare for better health care',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.muted,
                                fontSize: 12.8,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 22),
                            AuthTextField(
                              key: const Key('signup-name'),
                              controller: _nameController,
                              focusNode: _nameFocus,
                              hint: 'Full Name',
                              icon: Icons.person_outline_rounded,
                              errorText: _nameError,
                              textInputAction: TextInputAction.next,
                              onSubmitted: (_) => _focus(_emailFocus),
                            ),
                            const SizedBox(height: 12),
                            AuthTextField(
                              key: const Key('signup-email'),
                              controller: _emailController,
                              focusNode: _emailFocus,
                              hint: 'Email Address',
                              icon: Icons.mail_outline_rounded,
                              errorText: _emailError,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              onSubmitted: (_) => _focus(_phoneFocus),
                            ),
                            const SizedBox(height: 12),
                            AuthTextField(
                              key: const Key('signup-phone'),
                              controller: _phoneController,
                              focusNode: _phoneFocus,
                              hint: 'Phone Number',
                              icon: Icons.phone_outlined,
                              errorText: _phoneError,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.next,
                              onSubmitted: (_) => _focus(_passwordFocus),
                            ),
                            const SizedBox(height: 12),
                            AuthTextField(
                              key: const Key('signup-password'),
                              controller: _passwordController,
                              focusNode: _passwordFocus,
                              hint: 'Password',
                              icon: Icons.lock_outline_rounded,
                              errorText: _passwordError,
                              obscureText: true,
                              hasVisibilityToggle: true,
                              visibilityToggleKey: const Key(
                                'signup-password-visibility-toggle',
                              ),
                              textInputAction: TextInputAction.next,
                              onSubmitted: (_) => _focus(_confirmFocus),
                            ),
                            const SizedBox(height: 12),
                            AuthTextField(
                              key: const Key('signup-confirm-password'),
                              controller: _confirmController,
                              focusNode: _confirmFocus,
                              hint: 'Confirm Password',
                              icon: Icons.lock_outline_rounded,
                              errorText: _confirmError,
                              obscureText: true,
                              hasVisibilityToggle: true,
                              visibilityToggleKey: const Key(
                                'signup-confirm-visibility-toggle',
                              ),
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) => _submit(),
                            ),
                            const SizedBox(height: 20),
                            AuthPrimaryButton(
                              label:
                                  _isSubmitting ? 'Creating account...' : 'Sign Up →',
                              icon: Icons.person_add_alt_1_rounded,
                              onPressed: _isSubmitting ? null : () => _submit(),
                            ),
                            const SizedBox(height: 20),
                            const AuthDivider(),
                            const SizedBox(height: 16),
                            AuthGoogleButton(onTap: _handleGoogleSignUp),
                            const SizedBox(height: 18),
                            Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                const Text(
                                  'Already have an account?',
                                  style: TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                TextButton(
                                  onPressed: _goBack,
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppColors.deepEmerald,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Login',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      SizedBox(width: 4),
                                      Icon(
                                        Icons.arrow_forward_rounded,
                                        size: 15,
                                      ),
                                    ],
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
            ),
          ),
        ],
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: AppColors.deepTeal.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: IconButton(
        key: const Key('signup-back'),
        padding: EdgeInsets.zero,
        icon: const Icon(
          Icons.arrow_back_ios_new_rounded,
          color: Color(0xFF0E6B63),
          size: 18,
        ),
        onPressed: onPressed,
      ),
    );
  }
}
