import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../core/app_models.dart';
import '../core/app_state.dart';
import '../core/app_theme.dart';
import '../core/auth_preferences.dart';
import '../services/api_service.dart';
import '../state/marketplace_controller.dart';
import '../widgets/auth/auth_background.dart';
import '../widgets/auth/auth_card.dart';
import '../widgets/auth/auth_decorations.dart';
import '../widgets/auth/auth_divider.dart';
import '../widgets/auth/auth_primary_button.dart';
import '../widgets/auth/auth_social_buttons.dart';
import '../widgets/auth/auth_text_field.dart';
import '../widgets/auth/meditree_logo.dart';
import '../models/marketplace_models.dart';
import 'admin/admin_panel_shell.dart';
import 'health_onboarding_screen.dart';
import 'login_screen.dart';
import 'provider/provider_portal_shell.dart';

enum _PasswordStrength { weak, medium, strong }

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key, this.createAccount});

  final Future<void> Function({
    required String name,
    required String email,
    required String password,
  })?
  createAccount;

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  static final RegExp _emailPattern = RegExp(
    r'^[\w.\-]+@([\w\-]+\.)+[\w\-]{2,}$',
  );
  static final RegExp _indianMobilePattern = RegExp(r'^[6-9]\d{9}$');
  static final RegExp _sameDigitPattern = RegExp(r'^(\d)\1{9}$');
  static const Set<String> _sequentialPhones = {
    '0123456789',
    '1234567890',
    '2345678901',
    '3456789012',
    '4567890123',
    '5678901234',
    '6789012345',
    '7890123456',
    '8901234567',
    '9876543210',
    '8765432109',
    '7654321098',
    '6543210987',
    '5432109876',
    '4321098765',
    '3210987654',
    '2109876543',
    '1098765432',
  };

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
  String _submitStatus = 'Creating account...';
  Timer? _submitStatusTimer;

  String? _nameError;
  String? _emailError;
  String? _phoneError;
  String? _passwordError;
  String? _confirmError;

  @override
  void initState() {
    super.initState();
    _warmUpBackend();
  }

  void _warmUpBackend() {
    unawaited(() async {
      try {
        await http
            .get(Uri.parse('${ApiService.baseUrl}/health'))
            .timeout(const Duration(seconds: 5));
      } catch (_) {}
    }());
  }

  @override
  void dispose() {
    _submitStatusTimer?.cancel();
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
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacement(premiumRoute(const LoginScreen()));
    }
  }

  void _handleGoogleSignUp() {
    _showMessage('Google sign-up is coming soon');
  }

  String _normalizeIndianPhone(String raw) {
    var digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('91') && digits.length == 12) {
      digits = digits.substring(2);
    } else if (digits.startsWith('0') && digits.length == 11) {
      digits = digits.substring(1);
    }
    return digits;
  }

  String? _validateName(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return 'Full name is required';
    if (trimmed.length < 2) return 'Full name must be at least 2 characters';
    return null;
  }

  String? _validateEmail(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return 'Email address is required';
    if (!_emailPattern.hasMatch(trimmed)) return 'Enter a valid email address';
    return null;
  }

  String? _validatePhone(String value) {
    final digits = _normalizeIndianPhone(value);
    if (digits.isEmpty) return 'Phone number is required';
    if (digits.length != 10 ||
        !_indianMobilePattern.hasMatch(digits) ||
        _sameDigitPattern.hasMatch(digits) ||
        _sequentialPhones.contains(digits)) {
      return 'Enter a valid 10-digit Indian mobile number';
    }
    return null;
  }

  _PasswordStrength _passwordStrength(String value) {
    if (value.isEmpty) return _PasswordStrength.weak;
    final hasMinLength = value.length >= 8;
    final hasUpper = RegExp(r'[A-Z]').hasMatch(value);
    final hasLower = RegExp(r'[a-z]').hasMatch(value);
    final hasDigit = RegExp(r'\d').hasMatch(value);
    final hasSpecial = RegExp(r'''[!@#\$%^&*(),.?":{}|<>\[\]\\\/'`~_+=;\-]''')
        .hasMatch(value);
    var score = 0;
    if (hasUpper) score++;
    if (hasLower) score++;
    if (hasDigit) score++;
    if (hasSpecial) score++;
    if (!hasMinLength || score <= 2) return _PasswordStrength.weak;
    if (score == 3) return _PasswordStrength.medium;
    return _PasswordStrength.strong;
  }

  List<String> _passwordMissing(String value) {
    final missing = <String>[];
    if (value.length < 8) missing.add('Use at least 8 characters');
    if (!RegExp(r'[A-Z]').hasMatch(value)) missing.add('Add an uppercase letter');
    if (!RegExp(r'[a-z]').hasMatch(value)) missing.add('Add a lowercase letter');
    if (!RegExp(r'\d').hasMatch(value)) missing.add('Add a number');
    if (!RegExp(r'''[!@#\$%^&*(),.?":{}|<>\[\]\\\/'`~_+=;\-]''').hasMatch(value)) {
      missing.add('Add a special character (!@#\$)');
    }
    return missing;
  }

  String? _validatePassword(String value) {
    if (value.isEmpty) return 'Password is required';
    if (value.length < 8) return 'Password must be at least 8 characters';
    final strength = _passwordStrength(value);
    if (strength == _PasswordStrength.weak) {
      return 'Use upper, lower case and a number for a stronger password';
    }
    return null;
  }

  String? _validateConfirm(String password, String confirm) {
    if (confirm.isEmpty) return 'Please confirm your password';
    if (confirm != password) return 'Passwords do not match';
    return null;
  }

  String? _confirmFieldError(String password, String confirm) {
    if (confirm.isEmpty) return 'Please confirm your password';
    // mismatch is shown by the live hint below the field
    return null;
  }

  void _onNameChanged(String value) {
    final error = _validateName(value);
    if (_nameError != error) setState(() => _nameError = error);
  }

  void _onEmailChanged(String value) {
    final error = _validateEmail(value);
    if (_emailError != error) setState(() => _emailError = error);
  }

  void _onPhoneChanged(String value) {
    final error = _validatePhone(value);
    if (_phoneError != error) setState(() => _phoneError = error);
  }

  void _onPasswordChanged(String value) {
    setState(() {
      _passwordError = _validatePassword(value);
      if (_confirmController.text.isNotEmpty) {
        _confirmError = _confirmFieldError(value, _confirmController.text);
      }
    });
  }

  void _onConfirmChanged(String value) {
    setState(() {
      _confirmError = _confirmFieldError(_passwordController.text, value);
    });
  }

  Future<void> _submit() async {
    final String name = _nameController.text.trim();
    final String email = _emailController.text.trim();
    final String phone = _normalizeIndianPhone(_phoneController.text);
    final String password = _passwordController.text;
    final String confirm = _confirmController.text;

    final nameError = _validateName(name);
    final emailError = _validateEmail(email);
    final phoneError = _validatePhone(phone);
    final passwordError = _validatePassword(password);
    final confirmError = _validateConfirm(password, confirm);

    setState(() {
      _nameError = nameError;
      _emailError = emailError;
      _phoneError = phoneError;
      _passwordError = passwordError;
      _confirmError = confirm.isEmpty ? confirmError : null;
    });

    if (nameError != null ||
        emailError != null ||
        phoneError != null ||
        passwordError != null ||
        confirmError != null) {
      _showMessage('Please check the highlighted fields');
      return;
    }
    if (_isSubmitting) return;

    setState(() {
      _isSubmitting = true;
      _submitStatus = 'Creating account...';
    });
    _submitStatusTimer?.cancel();
    _submitStatusTimer = Timer(const Duration(seconds: 4), () {
      if (!mounted || !_isSubmitting) return;
      setState(() => _submitStatus = 'Waking up server, almost ready...');
    });

    try {
      if (widget.createAccount != null) {
        await widget.createAccount!(
          name: name,
          email: email,
          password: password,
        );
      } else {
        final credential = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(email: email, password: password);
        await credential.user?.updateDisplayName(name);
        await credential.user?.getIdToken(false);
      }

      if (!mounted) return;
      final marketplace = MarketplaceScope.maybeOf(context);
      await AuthPreferences.save(rememberMe: true, email: email);
      User? firebaseUser;
      try {
        firebaseUser = FirebaseAuth.instance.currentUser;
      } catch (_) {
        firebaseUser = null;
      }
      if (marketplace != null && firebaseUser != null) {
        try {
          await marketplace.resolveRoleForCurrentUser(user: firebaseUser);
        } catch (_) {
          // AppGate will resolve on handoff if this fails.
        }
      } else {
        try {
          await ApiService.getMe();
        } catch (_) {}
      }

      if (!mounted) return;
      final formattedPhone = '+91 $phone';
      final appState = AppScope.maybeOf(context);
      final profile = UserProfile(
        name: name,
        email: email,
        phone: formattedPhone,
        address: '',
        bloodGroup: '',
        memberSince: appState?.user.memberSince ?? 'Member since ${DateTime.now().year}',
      );
      try {
        await ApiService.updateProfile(profile.toApiJson());
      } catch (_) {}
      if (!mounted) return;
      appState?.setProfile(profile);

      _showMessage('Account created successfully.');

      final workspace = marketplace?.activeWorkspace ?? AppWorkspace.patient;
      final Widget destination = switch (workspace) {
        AppWorkspace.admin => const AdminPanelShell(),
        AppWorkspace.provider => const ProviderPortalShell(),
        AppWorkspace.patient => HealthOnboardingScreen(
          name: name,
          email: email,
          phone: formattedPhone,
        ),
      };

      Navigator.of(
        context,
      ).pushAndRemoveUntil(premiumRoute(destination), (route) => false);
    } on FirebaseAuthException catch (e) {
      _showMessage(_friendlyAuthError(e));
    } catch (_) {
      _showMessage('Unable to create account. Please try again.');
    } finally {
      _submitStatusTimer?.cancel();
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _submitStatus = 'Creating account...';
        });
      }
    }
  }

  String _friendlyAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'An account already exists for this email.';
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'weak-password':
        return 'Password is too weak. Use at least 8 characters.';
      case 'network-request-failed':
        return 'Network error. Check your connection and try again.';
      default:
        return e.message ?? 'Unable to create account. Please try again.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final password = _passwordController.text;
    final confirm = _confirmController.text;
    final strength = _passwordStrength(password);
    final missing = _passwordMissing(password);
    final showStrength = password.isNotEmpty;
    final confirmMatches = confirm.isNotEmpty && confirm == password;
    final confirmMismatch = confirm.isNotEmpty && confirm != password;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          const AuthBackground(),
          const AuthDecorations(),
          SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(22, 14, 22, 22 + bottomInset),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          const MediTreeLogo(iconSize: 104, titleSize: 26),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: _BackButton(
                              key: const Key('signup-back'),
                              onPressed: _goBack,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Create Your Account',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFF122F38),
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.7,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Join MediTree for better health care',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFF6E8089),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 20),
                      AuthCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AuthTextField(
                              key: const Key('signup-name'),
                              controller: _nameController,
                              focusNode: _nameFocus,
                              label: 'Full Name',
                              hint: 'Enter your full name',
                              icon: Icons.person_outline_rounded,
                              errorText: _nameError,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.name],
                              onChanged: _onNameChanged,
                              onSubmitted: (_) => _focus(_emailFocus),
                            ),
                            const SizedBox(height: 12),
                            AuthTextField(
                              key: const Key('signup-email'),
                              controller: _emailController,
                              focusNode: _emailFocus,
                              label: 'Email Address',
                              hint: 'Enter your email address',
                              icon: Icons.mail_outline_rounded,
                              errorText: _emailError,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                              onChanged: _onEmailChanged,
                              onSubmitted: (_) => _focus(_phoneFocus),
                            ),
                            const SizedBox(height: 12),
                            AuthTextField(
                              key: const Key('signup-phone'),
                              controller: _phoneController,
                              focusNode: _phoneFocus,
                              label: 'Phone Number',
                              hint: '9876543210',
                              icon: Icons.phone_outlined,
                              errorText: _phoneError,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [
                                AutofillHints.telephoneNumber,
                              ],
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(10),
                              ],
                              maxLength: 10,
                              counterText: '',
                              prefixText: '+91 ',
                              onChanged: _onPhoneChanged,
                              onSubmitted: (_) => _focus(_passwordFocus),
                            ),
                            const SizedBox(height: 12),
                            AuthTextField(
                              key: const Key('signup-password'),
                              controller: _passwordController,
                              focusNode: _passwordFocus,
                              label: 'Password',
                              hint: 'Create a password',
                              icon: Icons.lock_outline_rounded,
                              errorText: _passwordError,
                              obscureText: true,
                              hasVisibilityToggle: true,
                              visibilityToggleKey: const Key(
                                'signup-password-visibility-toggle',
                              ),
                              autofillHints: const [AutofillHints.newPassword],
                              textInputAction: TextInputAction.next,
                              onChanged: _onPasswordChanged,
                              onSubmitted: (_) => _focus(_confirmFocus),
                            ),
                            if (showStrength) ...[
                              const SizedBox(height: 8),
                              _PasswordStrengthMeter(
                                strength: strength,
                                missing: missing,
                              ),
                            ],
                            const SizedBox(height: 12),
                            AuthTextField(
                              key: const Key('signup-confirm-password'),
                              controller: _confirmController,
                              focusNode: _confirmFocus,
                              label: 'Confirm Password',
                              hint: 'Re-enter your password',
                              icon: Icons.lock_outline_rounded,
                              errorText: _confirmError,
                              obscureText: true,
                              hasVisibilityToggle: true,
                              visibilityToggleKey: const Key(
                                'signup-confirm-visibility-toggle',
                              ),
                              autofillHints: const [AutofillHints.newPassword],
                              textInputAction: TextInputAction.done,
                              onChanged: _onConfirmChanged,
                              onSubmitted: (_) => _submit(),
                            ),
                            if (confirmMatches || confirmMismatch) ...[
                              const SizedBox(height: 6),
                              _MatchHint(matches: confirmMatches),
                            ],
                            const SizedBox(height: 18),
                            AuthPrimaryButton(
                              key: const Key('signup-submit'),
                              label: _isSubmitting ? _submitStatus : 'Sign Up →',
                              isLoading: _isSubmitting,
                              onPressed: _isSubmitting ? null : () => _submit(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      const AuthDivider(label: 'or sign up with'),
                      const SizedBox(height: 16),
                      AuthSocialButtons(
                        onGoogle: _handleGoogleSignUp,
                      ),
                      const SizedBox(height: 18),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text(
                            'Already have an account? ',
                            style: TextStyle(
                              color: Color(0xFF445A64),
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          TextButton(
                            onPressed: _goBack,
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFF0C8A6D),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 6,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'Login →',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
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
          ),
        ],
      ),
    );
  }
}

class _PasswordStrengthMeter extends StatelessWidget {
  const _PasswordStrengthMeter({required this.strength, required this.missing});

  final _PasswordStrength strength;
  final List<String> missing;

  @override
  Widget build(BuildContext context) {
    final (label, color, value) = switch (strength) {
      _PasswordStrength.weak => ('Weak', const Color(0xFFDC2626), 0.34),
      _PasswordStrength.medium => ('Medium', const Color(0xFFF59E0B), 0.67),
      _PasswordStrength.strong => ('Strong', const Color(0xFF16A34A), 1.0),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  minHeight: 5,
                  value: value,
                  backgroundColor: const Color(0xFFE5ECEA),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        if (missing.isNotEmpty && strength != _PasswordStrength.strong) ...[
          const SizedBox(height: 5),
          Text(
            missing.first,
            style: const TextStyle(
              color: Color(0xFF6B7F88),
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}

class _MatchHint extends StatelessWidget {
  const _MatchHint({required this.matches});

  final bool matches;

  @override
  Widget build(BuildContext context) {
    final color = matches ? const Color(0xFF16A34A) : const Color(0xFFDC2626);
    final text = matches ? 'Passwords match' : 'Passwords do not match';
    final icon = matches ? Icons.check_circle_rounded : Icons.error_rounded;
    return Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 6),
        Text(
          text,
          style: TextStyle(
            color: color,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(
        side: BorderSide(color: Color(0xFFDCE8E4), width: 1.1),
      ),
      elevation: 0,
      shadowColor: Colors.black26,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: const SizedBox(
          width: 40,
          height: 40,
          child: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Color(0xFF17323B),
            size: 17,
          ),
        ),
      ),
    );
  }
}
