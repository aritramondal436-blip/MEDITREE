import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:emergency_app/core/auth_preferences.dart';
import 'package:emergency_app/models/marketplace_models.dart';
import 'package:emergency_app/services/api_service.dart';
import 'package:emergency_app/services/marketplace_repository.dart';
import 'package:emergency_app/state/marketplace_controller.dart';

class FakeMarketplaceRepository extends MarketplaceRepository {
  FakeMarketplaceRepository({
    this.me,
    this.meError,
    List<ProviderProfile>? providers,
  }) : _providers = providers ?? <ProviderProfile>[];

  MeProfile? me;
  Object? meError;
  final List<ProviderProfile> _providers;

  @override
  Future<MeProfile> fetchMe() async {
    if (meError != null) throw meError!;
    final value = me;
    if (value == null) throw Exception('no me');
    return value;
  }

  @override
  Future<List<ProviderProfile>> getAdminProviders({String? status}) async {
    if (status == null) return List.unmodifiable(_providers);
    return _providers.where((p) => p.status.name == status).toList();
  }

  @override
  Future<ProviderProfile> verifyProvider(String providerId) async {
    final index = _providers.indexWhere((p) => p.id == providerId);
    final updated = _providers[index].copyWith(
      status: VerificationStatus.verified,
      clearRejectionReason: true,
    );
    _providers[index] = updated;
    return updated;
  }

  @override
  Future<ProviderProfile> rejectProvider(
    String providerId, {
    required String rejectionReason,
  }) async {
    final index = _providers.indexWhere((p) => p.id == providerId);
    final updated = _providers[index].copyWith(
      status: VerificationStatus.rejected,
      rejectionReason: rejectionReason,
    );
    _providers[index] = updated;
    return updated;
  }

  @override
  Future<ProviderProfile?> fetchMyProviderProfile() async => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('resolveRoleForCurrentUser uses /me role from repository', () async {
    final repo = FakeMarketplaceRepository(
      me: const MeProfile(
        uid: 'u1',
        email: 'patient@example.com',
        name: 'Patient',
        phone: '',
        role: UserRole.patient,
      ),
    );
    final controller = MarketplaceController(repository: repo);

    await controller.resolveRoleForCurrentUser(uidOverride: 'u1');

    expect(controller.role, UserRole.patient);
    expect(controller.me?.uid, 'u1');
  });

  test('resolveRoleForCurrentUser reflects admin role from /me', () async {
    final repo = FakeMarketplaceRepository(
      me: const MeProfile(
        uid: 'admin1',
        email: 'admin@example.com',
        name: 'Admin',
        phone: '',
        role: UserRole.admin,
      ),
    );
    final controller = MarketplaceController(repository: repo);

    await controller.resolveRoleForCurrentUser(uidOverride: 'admin1');

    expect(controller.role, UserRole.admin);
    expect(controller.isAdmin, isTrue);
  });

  test('approve/reject updates provider status via repository', () async {
    final repo = FakeMarketplaceRepository(
      providers: [
        ProviderProfile(
          id: 'p1',
          ownerUid: 'owner1',
          ownerEmail: 'p@x.com',
          ownerName: 'P',
          providerType: ProviderType.doctor,
          displayName: 'Clinic',
          phone: '1234567890',
          address: 'MEDTREE Healthcare Center',
          status: VerificationStatus.pending,
          submittedAt: DateTime(2026, 1, 1),
        ),
      ],
    );
    final controller = MarketplaceController(repository: repo);
    await controller.loadAdminProviders();

    await controller.approveProvider('p1');
    expect(controller.providers.single.status, VerificationStatus.verified);

    await controller.rejectProvider('p1', reason: 'Missing license');
    expect(controller.providers.single.status, VerificationStatus.rejected);
    expect(controller.providers.single.rejectionReason, 'Missing license');
  });

  test('clearSession clears in-memory session state', () async {
    final repo = FakeMarketplaceRepository(
      me: const MeProfile(
        uid: 'owner2',
        email: 'p2@x.com',
        name: 'P2',
        phone: '',
        role: UserRole.provider,
      ),
      providers: [
        ProviderProfile(
          id: 'p_store',
          ownerUid: 'owner2',
          ownerEmail: 'p2@x.com',
          ownerName: 'P2',
          providerType: ProviderType.pharmacy,
          displayName: 'Pharm',
          phone: '9999999999',
          address: 'Addr',
          status: VerificationStatus.pending,
          submittedAt: DateTime(2026, 1, 2),
        ),
      ],
    );
    final controller = MarketplaceController(repository: repo);
    await controller.resolveRoleForCurrentUser(uidOverride: 'owner2');
    await controller.loadAdminProviders();
    expect(controller.me, isNotNull);
    expect(controller.providers, isNotEmpty);

    await controller.clearSession();

    expect(controller.me, isNull);
    expect(controller.providerProfile, isNull);
    expect(controller.providers, isEmpty);
    expect(controller.orders, isEmpty);
    expect(controller.errorMessage, isNull);
  });

  test('resolveRoleForCurrentUser caches resolved role in SharedPreferences',
      () async {
    final repo = FakeMarketplaceRepository(
      me: const MeProfile(
        uid: 'prov-1',
        email: 'doc@meditree.app',
        name: 'Dr. Roy',
        phone: '',
        role: UserRole.provider,
        providerType: ProviderType.doctor,
        providerStatus: VerificationStatus.verified,
      ),
    );
    final controller = MarketplaceController(repository: repo);

    await controller.resolveRoleForCurrentUser(uidOverride: 'prov-1');

    expect(await AuthPreferences.savedRole(), 'provider');
    expect(await AuthPreferences.savedProviderType(), 'doctor');
    expect(
      await AuthPreferences.savedProviderVerificationStatus(),
      'verified',
    );
  });

  test(
      'resolveRoleForCurrentUser falls back to cached role on cold-start timeout',
      () async {
    SharedPreferences.setMockInitialValues({
      AuthPreferences.userRoleKey: UserRole.provider.value,
      AuthPreferences.providerTypeKey: ProviderType.pharmacy.apiValue,
      AuthPreferences.providerVerificationStatusKey:
          VerificationStatus.verified.name,
    });
    final repo = FakeMarketplaceRepository(
      meError: const ApiException('The server took too long to respond.'),
    );
    final controller = MarketplaceController(repository: repo);

    await controller.resolveRoleForCurrentUser(uidOverride: 'prov-cached');

    expect(controller.role, UserRole.provider);
    expect(controller.activeWorkspace, AppWorkspace.provider);
    expect(controller.providerType, ProviderType.pharmacy);
    expect(controller.verificationStatus, VerificationStatus.verified);
    expect(controller.hasResolvedUser('prov-cached'), isTrue);
    expect(controller.authErrorMessage, isNull);
  });

  test(
      'resolveRoleForCurrentUser still rethrows for suspended/revoked account',
      () async {
    SharedPreferences.setMockInitialValues({
      AuthPreferences.userRoleKey: UserRole.admin.value,
    });
    final repo = FakeMarketplaceRepository(
      meError: const ApiException(
        'Your account has been suspended by an administrator.',
        statusCode: 403,
      ),
    );
    final controller = MarketplaceController(repository: repo);

    await expectLater(
      () => controller.resolveRoleForCurrentUser(uidOverride: 'banned-1'),
      throwsA(isA<ApiException>()),
    );
    expect(controller.me, isNull);
    expect(controller.authErrorMessage, contains('suspended'));
  });
}
