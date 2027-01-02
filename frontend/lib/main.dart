import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/app_state.dart';
import 'core/app_theme.dart';
import 'core/auth_preferences.dart';
import 'firebase_options.dart';
import 'models/marketplace_models.dart';
import 'screens/admin/admin_panel_shell.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'screens/provider/provider_portal_shell.dart';
import 'screens/splash_screen.dart';
import 'services/api_service.dart';
import 'services/auth_service.dart';
import 'state/marketplace_controller.dart';
import 'widgets/home_background.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(
    HealthcareApp(
      initialState: AppState(),
      marketplaceController: MarketplaceController(),
    ),
  );
}

class HealthcareApp extends StatefulWidget {
  const HealthcareApp({
    super.key,
    this.initialState,
    this.marketplaceController,
    this.authStateChanges,
    this.currentUser,
    this.signOut,
    this.resolveRole,
    this.splashDuration = const Duration(milliseconds: 2350),
    this.reducedMotionSplashDuration = const Duration(milliseconds: 300),
  });

  final AppState? initialState;
  final MarketplaceController? marketplaceController;
  final Stream<User?> Function()? authStateChanges;
  final User? Function()? currentUser;
  final Future<void> Function()? signOut;
  final Future<void> Function(User user)? resolveRole;
  final Duration splashDuration;
  final Duration reducedMotionSplashDuration;

  @override
  State<HealthcareApp> createState() => _HealthcareAppState();
}

class _HealthcareAppState extends State<HealthcareApp> {
  late final AppState _state;
  late final MarketplaceController _marketplace;
  late final Stream<User?> _authStream;
  StreamSubscription<User?>? _authSubscription;
  User? _latestUser;
  String? _resolvedStartupUid;
  bool _authChecked = false;
  bool _authStreamEmitted = false;
  bool _splashCompleted = false;
  bool _forcingSignOut = false;
  bool _blockedAccountRedirect = false;
  bool _rememberMeBlockedOnStartup = false;

  @override
  void initState() {
    super.initState();
    _state = widget.initialState ?? AppState();
    _marketplace = widget.marketplaceController ?? MarketplaceController();
    _marketplace.addListener(_onMarketplaceChanged);
    _latestUser = _readCurrentUser();
    _authStream =
        widget.authStateChanges?.call() ??
        FirebaseAuth.instance.authStateChanges();
    _authSubscription = _authStream.listen((user) {
      _authStreamEmitted = true;
      _latestUser = user;
      if (user == null) {
        _resolvedStartupUid = null;
        _blockedAccountRedirect = false;
        _rememberMeBlockedOnStartup = false;
        _state.clear();
        _marketplace.clearSession();
      }
    });
    _bootstrapStartup();
  }

  void _onMarketplaceChanged() {
    if (_marketplace.isVerifyingLogin) return;
    final blockedMessage = _marketplace.authErrorMessage;
    if (blockedMessage != null &&
        !_forcingSignOut &&
        !_blockedAccountRedirect &&
        _latestUser != null) {
      _forceSignOutForBlockedAccount(blockedMessage);
    }
  }

  Future<void> _forceSignOutForBlockedAccount(String message) async {
    if (_forcingSignOut) return;
    _forcingSignOut = true;
    _marketplace.setAuthError(message);
    _resolvedStartupUid = null;
    _latestUser = null;
    _blockedAccountRedirect = true;
    if (mounted) setState(() {});
    try {
      await AuthPreferences.clearSession();
      if (widget.signOut != null) {
        await widget.signOut!();
      } else {
        await AuthService.signOutAll();
      }
    } catch (_) {
      // Keep redirecting to LoginScreen even if signOut fails.
    } finally {
      _forcingSignOut = false;
      if (mounted) setState(() {});
    }
  }

  User? _readCurrentUser() {
    try {
      return widget.currentUser?.call() ?? FirebaseAuth.instance.currentUser;
    } catch (_) {
      return null;
    }
  }

  Future<void> _bootstrapStartup() async {
    try {
      final streamedUser = await _authStream.first.timeout(
        const Duration(seconds: 5),
        onTimeout: _readCurrentUser,
      );
      _authStreamEmitted = true;
      final user = streamedUser ?? _readCurrentUser();
      final rememberMePref = await AuthPreferences.rememberMeOrNull();
      if (!mounted) return;
      if (rememberMePref == false && user != null) {
        // Keep the Firebase session untouched during splash startup, but gate
        // auto-login when remember_me was explicitly saved as false.
        _latestUser = user;
        _resolvedStartupUid = null;
        _rememberMeBlockedOnStartup = true;
      } else if (user != null) {
        _latestUser = user;
        _rememberMeBlockedOnStartup = false;
        try {
          if (widget.resolveRole != null) {
            await widget.resolveRole!(user);
          } else {
            await _marketplace.resolveRoleForCurrentUser(user: user);
          }
          _resolvedStartupUid = user.uid;
        } catch (e) {
          if (MarketplaceController.isAccountRevokedOrSuspended(e)) {
            final msg = e is ApiException ? e.message : e.toString();
            await _forceSignOutForBlockedAccount(msg);
          } else {
            // Allow handoff to proceed with cached/default role rather than
            // hanging or redirecting to LoginScreen.
            _resolvedStartupUid = user.uid;
          }
        }
      } else {
        _latestUser = null;
        _resolvedStartupUid = null;
        _rememberMeBlockedOnStartup = false;
      }
    } catch (_) {
      _authStreamEmitted = true;
    }
    if (!mounted) return;
    setState(() => _authChecked = true);
  }

  void _onInteractiveSignIn() {
    if (!mounted) return;
    if (_rememberMeBlockedOnStartup || _blockedAccountRedirect) {
      setState(() {
        _rememberMeBlockedOnStartup = false;
        _blockedAccountRedirect = false;
      });
    }
  }

  void _onSplashCompleted() {
    if (!mounted || _splashCompleted) return;
    setState(() => _splashCompleted = true);
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _marketplace.removeListener(_onMarketplaceChanged);
    _state.dispose();
    _marketplace.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool ready = _authChecked && _splashCompleted;

    return AppScope(
      state: _state,
      child: MarketplaceScope(
        controller: _marketplace,
        child: MaterialApp(
          title: 'MediTree',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          themeMode: ThemeMode.light,
          builder: (context, child) {
            return Stack(
              fit: StackFit.expand,
              children: [
                const HomeBackground(),
                child ?? const SizedBox.shrink(),
              ],
            );
          },
          home: Builder(
            builder: (context) {
              final disableAnimations =
                  MediaQuery.maybeDisableAnimationsOf(context) ?? false;
              return AnimatedSwitcher(
                duration: disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 400),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) {
                  if (disableAnimations) return child;
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.03),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  );
                },
                child: !ready
                    ? MediTreeSplashScreen(
                        key: const ValueKey('app-splash'),
                        duration: widget.splashDuration,
                        reducedMotionDuration:
                            widget.reducedMotionSplashDuration,
                        onCompleted: _onSplashCompleted,
                      )
                    : AppGate(
                        key: const ValueKey('app-gate-content'),
                        authStream: _authStream,
                        initialUser: _latestUser,
                        authResolved: _authStreamEmitted,
                        resolvedStartupUid: _resolvedStartupUid,
                        blockedAccountRedirect: _blockedAccountRedirect,
                        rememberMeBlocked: _rememberMeBlockedOnStartup,
                        resolveRole: widget.resolveRole,
                        onBlockedAccount: _forceSignOutForBlockedAccount,
                        onInteractiveSignIn: _onInteractiveSignIn,
                      ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class AppGate extends StatelessWidget {
  const AppGate({
    super.key,
    required this.authStream,
    this.initialUser,
    this.authResolved = false,
    this.resolvedStartupUid,
    this.blockedAccountRedirect = false,
    this.rememberMeBlocked = false,
    this.resolveRole,
    this.onBlockedAccount,
    this.onInteractiveSignIn,
  });

  final Stream<User?> authStream;
  final User? initialUser;
  final bool authResolved;
  final String? resolvedStartupUid;
  final bool blockedAccountRedirect;
  final bool rememberMeBlocked;
  final Future<void> Function(User user)? resolveRole;
  final Future<void> Function(String message)? onBlockedAccount;
  final VoidCallback? onInteractiveSignIn;

  @override
  Widget build(BuildContext context) {
    final controller = MarketplaceScope.of(context);
    return StreamBuilder<User?>(
      stream: authStream,
      initialData: initialUser,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData &&
            !authResolved &&
            !blockedAccountRedirect &&
            !controller.isVerifyingLogin) {
          return const Scaffold(
            backgroundColor: Colors.transparent,
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final user = snapshot.data;
        if (user == null ||
            blockedAccountRedirect ||
            rememberMeBlocked ||
            controller.isVerifyingLogin) {
          return LoginScreen(onSignedIn: onInteractiveSignIn);
        }
        if ((resolvedStartupUid == user.uid ||
                controller.hasResolvedUser(user.uid)) &&
            !controller.isResolvingRole) {
          return _workspaceShellFor(controller);
        }
        return RoleGate(
          user: user,
          resolveRole: resolveRole,
          onBlockedAccount: onBlockedAccount,
        );
      },
    );
  }
}

Widget _workspaceShellFor(MarketplaceController controller) {
  final workspace = controller.activeWorkspace;
  switch (workspace) {
    case AppWorkspace.admin:
      return const KeyedSubtree(
        key: ValueKey('workspace-admin'),
        child: AdminPanelShell(),
      );
    case AppWorkspace.provider:
      return const KeyedSubtree(
        key: ValueKey('workspace-provider'),
        child: ProviderPortalShell(),
      );
    case AppWorkspace.patient:
      return const KeyedSubtree(
        key: ValueKey('workspace-patient'),
        child: MainShell(),
      );
  }
}

class RoleGate extends StatefulWidget {
  const RoleGate({
    super.key,
    required this.user,
    this.resolveRole,
    this.onBlockedAccount,
  });
  final User user;
  final Future<void> Function(User user)? resolveRole;
  final Future<void> Function(String message)? onBlockedAccount;

  @override
  State<RoleGate> createState() => _RoleGateState();
}

class _RoleGateState extends State<RoleGate> {
  Future<void>? _future;
  String? _uid;
  bool _handledBlockedAccount = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ensureResolved();
  }

  @override
  void didUpdateWidget(covariant RoleGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.uid != widget.user.uid) _ensureResolved(force: true);
  }

  void _ensureResolved({bool force = false}) {
    if (!force && _uid == widget.user.uid && _future != null) return;
    final user = widget.user;
    _uid = user.uid;
    _handledBlockedAccount = false;
    final controller = MarketplaceScope.of(context);
    final resolve = widget.resolveRole;
    final completer = Completer<void>();
    _future = completer.future;
    // Defer invocation past the build phase because resolveRoleForCurrentUser
    // calls notifyListeners() synchronously.
    Future<void>.microtask(() async {
      if (!mounted || _uid != user.uid) {
        if (!completer.isCompleted) completer.complete();
        return;
      }
      try {
        if (resolve != null) {
          await resolve(user);
        } else {
          await controller.resolveRoleForCurrentUser(user: user);
        }
        if (!completer.isCompleted) completer.complete();
      } catch (e, st) {
        if (MarketplaceController.isAccountRevokedOrSuspended(e)) {
          _handledBlockedAccount = true;
          final msg = e is ApiException ? e.message : e.toString();
          controller.setAuthError(msg);
          if (widget.onBlockedAccount != null) {
            await widget.onBlockedAccount!(msg);
          } else {
            await AuthPreferences.clearSession();
            try {
              await AuthService.signOutAll();
            } catch (_) {}
          }
          if (!completer.isCompleted) completer.complete();
          return;
        }
        if (!completer.isCompleted) completer.completeError(e, st);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = MarketplaceScope.of(context);
    return FutureBuilder<void>(
      future: _future,
      builder: (context, snapshot) {
        final waiting =
            snapshot.connectionState == ConnectionState.waiting ||
            controller.isResolvingRole ||
            _handledBlockedAccount;
        if (waiting) {
          return const Scaffold(
            backgroundColor: Colors.transparent,
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: Colors.transparent,
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Could not load your account.', style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Text(controller.errorMessage ?? snapshot.error.toString(), textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => setState(() => _ensureResolved(force: true)),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        return _workspaceShellFor(controller);
      },
    );
  }
}
