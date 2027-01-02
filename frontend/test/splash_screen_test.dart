import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:emergency_app/core/app_state.dart';
import 'package:emergency_app/core/app_theme.dart';
import 'package:emergency_app/core/auth_preferences.dart';
import 'package:emergency_app/main.dart';
import 'package:emergency_app/models/marketplace_models.dart';
import 'package:emergency_app/screens/admin/admin_panel_shell.dart';
import 'package:emergency_app/screens/login_screen.dart';
import 'package:emergency_app/screens/main_shell.dart';
import 'package:emergency_app/screens/provider/provider_portal_shell.dart';
import 'package:emergency_app/screens/splash_screen.dart';
import 'package:emergency_app/state/marketplace_controller.dart';
import 'package:emergency_app/widgets/splash/meditree_splash_painters.dart';

class _FakeUser implements User {
  _FakeUser(this.uid);

  @override
  final String uid;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestMarketplaceController extends MarketplaceController {
  _TestMarketplaceController({required this.resolvedRole});

  final UserRole resolvedRole;
  bool _resolving = false;

  @override
  UserRole get role => resolvedRole;

  @override
  bool get isResolvingRole => _resolving;

  @override
  Future<void> resolveRoleForCurrentUser({
    UserRole? selectedRole,
    ProviderType? selectedProviderType,
    User? user,
    String? uidOverride,
    Map<String, dynamic>? claimsOverride,
  }) async {
    _resolving = true;
    notifyListeners();
    await Future<void>.delayed(Duration.zero);
    _resolving = false;
    notifyListeners();
  }

  @override
  Future<void> refreshForCurrentRole() async {}
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> configureSurface(
    WidgetTester tester, {
    required Size size,
    double textScale = 1.0,
    bool disableAnimations = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    if (disableAnimations) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
    }
  }

  void resetSurface(WidgetTester tester) {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
  }

  const surfaces = <(Size, double)>[
    (Size(320, 568), 1.0),
    (Size(320, 568), 1.3),
    (Size(320, 568), 2.0),
    (Size(360, 640), 1.0),
    (Size(390, 844), 1.0),
    (Size(844, 390), 1.0),
    (Size(1280, 800), 1.0),
    (Size(1440, 900), 1.0),
  ];

  for (final (size, scale) in surfaces) {
    final w = size.width.toInt();
    final h = size.height.toInt();
    testWidgets(
      'splash lays out cleanly without overflow at ${w}x$h @ ${scale}x',
      (tester) async {
        await configureSurface(tester, size: size, textScale: scale);
        addTearDown(() => resetSurface(tester));

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: const MediTreeSplashScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(MediTreeEmblem), findsOneWidget);
        expect(find.text('MediTree'), findsOneWidget);
        expect(find.text('Your Health, Our Priority'), findsOneWidget);
        // Uses real rounded-square MediTree logo image asset with crisp decoding.
        final emblemImageFinder = find.descendant(
          of: find.byType(MediTreeEmblem),
          matching: find.byType(Image),
        );
        expect(emblemImageFinder, findsOneWidget);
        final emblemImage = tester.widget<Image>(emblemImageFinder);
        expect(emblemImage.image, const AssetImage('assets/icon/app_icon.png'));
        expect(emblemImage.fit, BoxFit.cover);
        expect(emblemImage.filterQuality, FilterQuality.high);
        expect(emblemImage.errorBuilder, isNotNull);
        expect(
          find.descendant(
            of: find.byType(MediTreeEmblem),
            matching: find.byType(ClipRRect),
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      },
    );
  }

  testWidgets('animation completes via pumpAndSettle and calls onCompleted once',
      (tester) async {
    await configureSurface(tester, size: const Size(390, 844));
    addTearDown(() => resetSurface(tester));

    var completions = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MediTreeSplashScreen(onCompleted: () => completions++),
      ),
    );

    expect(completions, 0);
    await tester.pumpAndSettle();
    expect(completions, 1);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('reduced motion renders completed frame and completes cleanly',
      (tester) async {
    await configureSurface(
      tester,
      size: const Size(390, 844),
      disableAnimations: true,
    );
    addTearDown(() => resetSurface(tester));

    var completions = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MediTreeSplashScreen(
          reducedMotionDuration: const Duration(milliseconds: 120),
          onCompleted: () => completions++,
        ),
      ),
    );

    await tester.pump();
    expect(find.text('MediTree'), findsOneWidget);
    // Setting _controller.value = 1.0 completes immediately with no lingering animation.
    expect(completions, 1);

    await tester.pump(const Duration(milliseconds: 150));
    expect(completions, 1);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('disposing mid-animation and mid-reduced-motion timer is safe',
      (tester) async {
    await configureSurface(tester, size: const Size(390, 844));
    addTearDown(() => resetSurface(tester));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MediTreeSplashScreen(onCompleted: () {}),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(tester.takeException(), isNull);

    resetSurface(tester);
    await configureSurface(
      tester,
      size: const Size(390, 844),
      disableAnimations: true,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MediTreeSplashScreen(
          reducedMotionDuration: const Duration(milliseconds: 300),
          onCompleted: () {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
  });

  testWidgets('signed-out cold start holds splash then hands off to LoginScreen',
      (tester) async {
    // Use 480px width so pre-existing LoginScreen "Don't have an account? Sign Up"
    // Row does not overflow in Flutter's wide Ahem test font.
    await configureSurface(tester, size: const Size(480, 900));
    addTearDown(() => resetSurface(tester));

    final authController = StreamController<User?>.broadcast();
    addTearDown(authController.close);

    await tester.pumpWidget(
      HealthcareApp(
        initialState: AppState(),
        marketplaceController: _TestMarketplaceController(
          resolvedRole: UserRole.patient,
        ),
        authStateChanges: () => authController.stream,
        currentUser: () => null,
        splashDuration: const Duration(milliseconds: 400),
      ),
    );

    authController.add(null);
    await tester.pump();
    expect(find.byType(MediTreeSplashScreen), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);

    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byType(MediTreeSplashScreen), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Remember me'), findsOneWidget);
    expect(find.text('Forgot Password?'), findsOneWidget);
    expect(find.byKey(const Key('login-email')), findsOneWidget);
    expect(find.byKey(const Key('login-role-patient')), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('slow auth/role lookup keeps splash visible until ready',
      (tester) async {
    await configureSurface(tester, size: const Size(390, 844));
    addTearDown(() => resetSurface(tester));

    SharedPreferences.setMockInitialValues({
      AuthPreferences.rememberMeKey: true,
      AuthPreferences.userRoleKey: UserRole.patient.value,
    });
    final user = _FakeUser('patient-slow');
    final authController = StreamController<User?>.broadcast();
    final roleCompleter = Completer<void>();
    addTearDown(authController.close);

    await tester.pumpWidget(
      HealthcareApp(
        initialState: AppState(),
        marketplaceController: _TestMarketplaceController(
          resolvedRole: UserRole.patient,
        ),
        authStateChanges: () => authController.stream,
        currentUser: () => user,
        resolveRole: (_) => roleCompleter.future,
        splashDuration: const Duration(milliseconds: 300),
      ),
    );

    authController.add(user);
    // Advance well past splash duration while role lookup is still pending.
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(MediTreeSplashScreen), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    roleCompleter.complete();
    await tester.pumpAndSettle();
    expect(find.byType(MainShell), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  for (final (role, expectedShell) in <(UserRole, Type)>[
    (UserRole.patient, MainShell),
    (UserRole.provider, ProviderPortalShell),
    (UserRole.admin, AdminPanelShell),
  ]) {
    testWidgets(
      'signed-in ${role.name} cold start routes directly to $expectedShell without flashing Login',
      (tester) async {
        await configureSurface(tester, size: const Size(390, 844));
        addTearDown(() => resetSurface(tester));

        SharedPreferences.setMockInitialValues({
          AuthPreferences.rememberMeKey: true,
          AuthPreferences.userRoleKey: role.value,
        });
        final user = _FakeUser('${role.name}-uid');
        final authController = StreamController<User?>.broadcast();
        addTearDown(authController.close);

        await tester.pumpWidget(
          HealthcareApp(
            initialState: AppState(),
            marketplaceController: _TestMarketplaceController(
              resolvedRole: role,
            ),
            authStateChanges: () => authController.stream,
            currentUser: () => user,
            resolveRole: (_) async {},
            splashDuration: const Duration(milliseconds: 250),
          ),
        );

        authController.add(user);
        await tester.pump();
        expect(find.byType(MediTreeSplashScreen), findsOneWidget);
        expect(find.byType(LoginScreen), findsNothing);

        await tester.pump(const Duration(milliseconds: 260));
        // Mid-handoff transition: never flash LoginScreen or spinner.
        expect(find.byType(LoginScreen), findsNothing);
        expect(find.byType(CircularProgressIndicator), findsNothing);

        await tester.pumpAndSettle();
        expect(find.byType(expectedShell), findsOneWidget);
        expect(find.byType(LoginScreen), findsNothing);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      },
    );
  }
}
