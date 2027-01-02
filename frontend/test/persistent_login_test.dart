import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:emergency_app/core/app_state.dart';
import 'package:emergency_app/core/auth_preferences.dart';
import 'package:emergency_app/main.dart';
import 'package:emergency_app/models/marketplace_models.dart';
import 'package:emergency_app/screens/admin/admin_panel_shell.dart';
import 'package:emergency_app/screens/login_screen.dart';
import 'package:emergency_app/screens/main_shell.dart';
import 'package:emergency_app/screens/provider/provider_portal_shell.dart';
import 'package:emergency_app/services/api_service.dart';
import 'package:emergency_app/services/marketplace_repository.dart';
import 'package:emergency_app/state/marketplace_controller.dart';

class _FakeUser implements User {
  _FakeUser({required this.uid, this.email, this.displayName});

  @override
  final String uid;

  @override
  final String? email;

  @override
  final String? displayName;

  @override
  Future<String?> getIdToken([bool forceRefresh = false]) async =>
      'fake-id-token-$uid';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeUserCredential implements UserCredential {
  _FakeUserCredential(this.user);

  @override
  final User? user;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubMarketplaceRepository extends MarketplaceRepository {
  _StubMarketplaceRepository({this.me, this.meError});

  final MeProfile? me;
  final Object? meError;

  @override
  Future<MeProfile> fetchMe() async {
    if (meError != null) throw meError!;
    return me!;
  }

  @override
  Future<ProviderProfile?> fetchMyProviderProfile() async => null;

  @override
  Future<List<OrderItem>> getMyOrders() async => const [];

  @override
  Future<List<ServiceListing>> getMyListings() async => const [];

  @override
  Future<List<OrderItem>> getProviderOrders() async => const [];

  @override
  Future<List<ProviderProfile>> getAdminProviders({String? status}) async =>
      const [];

  @override
  Future<List<AdminUserRecord>> getAdminUsers() async => const [];

  @override
  Future<AdminOperationsSummary> getAdminOperations() async =>
      const AdminOperationsSummary(
        totalUsers: 0,
        totalProviders: 0,
        pendingProviders: 0,
        verifiedProviders: 0,
        rejectedProviders: 0,
        totalListings: 0,
        activeListings: 0,
        totalOrders: 0,
        activeOrdersCount: 0,
        ordersByStatus: {},
        recentOrders: [],
        paidOrdersCount: 0,
        codOrdersCount: 0,
        refundedOrdersCount: 0,
        grossVolumeInr: 0,
        platformRevenueInr: 0,
        providerPayoutsInr: 0,
      );

  @override
  Future<List<AdminAuditLog>> getAdminAuditLogs() async => const [];
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> configureSurface(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  testWidgets(
    'AppGate shows loading indicator while auth stream waits, then routes to role home',
    (tester) async {
      await configureSurface(tester, const Size(390, 844));
      final authController = StreamController<User?>.broadcast();
      addTearDown(authController.close);

      final user = _FakeUser(uid: 'p1', email: 'patient@meditree.app');
      final controller = MarketplaceController(
        repository: _StubMarketplaceRepository(
          me: const MeProfile(
            uid: 'p1',
            email: 'patient@meditree.app',
            name: 'Patient',
            phone: '',
            role: UserRole.patient,
          ),
        ),
      );

      await tester.pumpWidget(
        AppScope(
          state: AppState(),
          child: MarketplaceScope(
            controller: controller,
            child: MaterialApp(
              home: AppGate(authStream: authController.stream),
            ),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);

      authController.add(user);
      await tester.pumpAndSettle();

      expect(find.byType(MainShell), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );

  testWidgets(
    'AppGate shows LoginScreen only after auth stream emits null',
    (tester) async {
      await configureSurface(tester, const Size(480, 900));
      final authController = StreamController<User?>.broadcast();
      addTearDown(authController.close);

      final controller = MarketplaceController(
        repository: _StubMarketplaceRepository(),
      );

      await tester.pumpWidget(
        AppScope(
          state: AppState(),
          child: MarketplaceScope(
            controller: controller,
            child: MaterialApp(
              home: AppGate(authStream: authController.stream),
            ),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);

      authController.add(null);
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );

  testWidgets(
    'persisted user with unset remember_me is not signed out during splash and routes home',
    (tester) async {
      await configureSurface(tester, const Size(390, 844));
      SharedPreferences.setMockInitialValues({});
      var signOutCalls = 0;
      final user = _FakeUser(uid: 'u-unset', email: 'care@meditree.app');
      final authController = StreamController<User?>.broadcast();
      addTearDown(authController.close);

      final controller = MarketplaceController(
        repository: _StubMarketplaceRepository(
          me: const MeProfile(
            uid: 'u-unset',
            email: 'care@meditree.app',
            name: 'Care User',
            phone: '',
            role: UserRole.patient,
          ),
        ),
      );

      await tester.pumpWidget(
        HealthcareApp(
          initialState: AppState(),
          marketplaceController: controller,
          authStateChanges: () => authController.stream,
          currentUser: () => user,
          signOut: () async => signOutCalls++,
          splashDuration: const Duration(milliseconds: 120),
        ),
      );

      authController.add(user);
      await tester.pumpAndSettle();

      expect(signOutCalls, 0);
      expect(find.byType(MainShell), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
      expect(await AuthPreferences.savedRole(), UserRole.patient.value);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );

  testWidgets(
    'persisted user with explicitly false remember_me stays on LoginScreen without signing out on splash',
    (tester) async {
      await configureSurface(tester, const Size(480, 900));
      SharedPreferences.setMockInitialValues({
        AuthPreferences.rememberMeKey: false,
      });
      var signOutCalls = 0;
      final user = _FakeUser(uid: 'u-explicit-false', email: 'care@meditree.app');
      final authController = StreamController<User?>.broadcast();
      addTearDown(authController.close);

      final controller = MarketplaceController(
        repository: _StubMarketplaceRepository(
          me: const MeProfile(
            uid: 'u-explicit-false',
            email: 'care@meditree.app',
            name: 'Care User',
            phone: '',
            role: UserRole.patient,
          ),
        ),
      );

      await tester.pumpWidget(
        HealthcareApp(
          initialState: AppState(),
          marketplaceController: controller,
          authStateChanges: () => authController.stream,
          currentUser: () => user,
          signOut: () async => signOutCalls++,
          splashDuration: const Duration(milliseconds: 120),
        ),
      );

      authController.add(user);
      await tester.pumpAndSettle();

      expect(signOutCalls, 0);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(MainShell), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );

  for (final (cachedRole, expectedShell) in <(UserRole, Type)>[
    (UserRole.admin, AdminPanelShell),
    (UserRole.provider, ProviderPortalShell),
    (UserRole.patient, MainShell),
  ]) {
    testWidgets(
      'cold-start timeout on /api/me falls back to cached ${cachedRole.name} role without redirecting to Login',
      (tester) async {
        await configureSurface(tester, const Size(390, 844));
        SharedPreferences.setMockInitialValues({
          AuthPreferences.rememberMeKey: true,
          AuthPreferences.savedEmailKey: 'user@meditree.app',
          AuthPreferences.userRoleKey: cachedRole.value,
        });
        var signOutCalls = 0;
        final user = _FakeUser(
          uid: 'cached-${cachedRole.name}',
          email: 'user@meditree.app',
        );
        final authController = StreamController<User?>.broadcast();
        addTearDown(authController.close);

        final controller = MarketplaceController(
          repository: _StubMarketplaceRepository(
            meError: const ApiException('The server took too long to respond.'),
          ),
        );

        await tester.pumpWidget(
          HealthcareApp(
            initialState: AppState(),
            marketplaceController: controller,
            authStateChanges: () => authController.stream,
            currentUser: () => user,
            signOut: () async => signOutCalls++,
            splashDuration: const Duration(milliseconds: 120),
          ),
        );

        authController.add(user);
        await tester.pumpAndSettle();

        expect(signOutCalls, 0);
        expect(find.byType(expectedShell), findsOneWidget);
        expect(find.byType(LoginScreen), findsNothing);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      },
    );
  }

  testWidgets(
    'Google Sign-In persists remember_me=true, saved_email, and role even when checkbox is unchecked',
    (tester) async {
      await configureSurface(tester, const Size(480, 900));
      final fakeUser = _FakeUser(
        uid: 'google-admin-1',
        email: 'admin.google@meditree.app',
        displayName: 'Google Admin',
      );
      final controller = MarketplaceController(
        repository: _StubMarketplaceRepository(),
      );

      await tester.pumpWidget(
        AppScope(
          state: AppState(),
          child: MarketplaceScope(
            controller: controller,
            child: MaterialApp(
              home: LoginScreen(
                googleSignIn: () async => _FakeUserCredential(fakeUser),
                fetchMe: (_) async => {
                  'uid': 'google-admin-1',
                  'email': 'admin.google@meditree.app',
                  'name': 'Google Admin',
                  'phone': '',
                  'role': 'admin',
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Checkbox starts unchecked.
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);

      await tester.tap(find.byKey(const Key('google-sign-in-button')));
      await tester.pumpAndSettle();

      expect(await AuthPreferences.rememberMe(), isTrue);
      expect(await AuthPreferences.rememberMeOrNull(), isTrue);
      expect(await AuthPreferences.savedEmail(), 'admin.google@meditree.app');
      expect(await AuthPreferences.savedRole(), UserRole.admin.value);
      expect(controller.role, UserRole.admin);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );
}
