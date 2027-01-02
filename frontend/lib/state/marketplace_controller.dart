import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../core/auth_preferences.dart';
import '../models/marketplace_models.dart';
import '../services/api_service.dart';
import '../services/marketplace_repository.dart';

class MarketplaceController extends ChangeNotifier {
  MarketplaceController({MarketplaceRepository? repository})
      : _repository = repository ?? const MarketplaceRepository();

  final MarketplaceRepository _repository;

  MeProfile? _me;
  ProviderProfile? _providerProfile;
  AppWorkspace? _activeWorkspace;
  bool _isLoading = false;
  bool _isResolvingRole = false;
  bool _verifyingLogin = false;
  String? _errorMessage;
  String? _authErrorMessage;
  String? _activeUid;
  int _sessionToken = 0;

  List<ProviderProfile> _providers = const [];
  List<ServiceListing> _listings = const [];
  List<OrderItem> _orders = const [];
  List<OrderItem> _myOrders = const [];
  List<ServiceListing> _marketplaceListings = const [];
  List<AdminAuditLog> _auditLogs = const [];
  List<AdminUserRecord> _adminUsers = const [];
  AdminOperationsSummary? _operations;

  MeProfile? get me => _me;
  UserRole get role => _me?.role ?? UserRole.patient;
  bool get isAdmin => role == UserRole.admin;
  List<AppWorkspace> get availableWorkspaces => AppWorkspace.allowedForRole(role);
  bool get canSwitchWorkspace => availableWorkspaces.length > 1;
  AppWorkspace get activeWorkspace {
    final allowed = availableWorkspaces;
    final current = _activeWorkspace;
    if (current != null && allowed.contains(current)) return current;
    return AppWorkspace.defaultForRole(role);
  }

  ProviderType? get providerType => _providerProfile?.providerType ?? _me?.providerType;
  VerificationStatus get verificationStatus =>
      _providerProfile?.status ?? _me?.providerStatus ?? VerificationStatus.pending;
  ProviderProfile? get providerProfile => _providerProfile;
  bool get isLoading => _isLoading;
  bool get isResolvingRole => _isResolvingRole;
  bool get isVerifyingLogin => _verifyingLogin;
  bool hasResolvedUser(String uid) => _me != null && _activeUid == uid;
  String? get errorMessage => _errorMessage;
  String? get authErrorMessage => _authErrorMessage;
  List<ProviderProfile> get providers => List.unmodifiable(_providers);
  List<ServiceListing> get listings => List.unmodifiable(_listings);
  List<OrderItem> get orders => List.unmodifiable(_orders);
  List<OrderItem> get myOrders => List.unmodifiable(_myOrders);
  List<ServiceListing> get marketplaceListings => List.unmodifiable(_marketplaceListings);
  List<AdminAuditLog> get auditLogs => List.unmodifiable(_auditLogs);
  List<AdminUserRecord> get adminUsers => List.unmodifiable(_adminUsers);
  AdminOperationsSummary? get operations => _operations;

  bool get isProviderVerified => role == UserRole.provider && verificationStatus == VerificationStatus.verified;
  bool get hasProviderApplication => _providerProfile != null || _me?.providerProfile != null;

  bool setActiveWorkspace(AppWorkspace workspace) {
    if (!availableWorkspaces.contains(workspace)) return false;
    if (_activeWorkspace == workspace) return true;
    _activeWorkspace = workspace;
    notifyListeners();
    return true;
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void setVerifyingLogin(bool value) {
    if (_verifyingLogin == value) return;
    _verifyingLogin = value;
    notifyListeners();
  }

  Future<void> _cacheResolvedRole(
    MeProfile me, {
    ProviderProfile? providerProfile,
  }) async {
    try {
      final type = providerProfile?.providerType ?? me.providerType;
      await AuthPreferences.saveRole(
        role: me.role.value,
        providerType: type?.apiValue,
      );
      final status = providerProfile?.status ?? me.providerStatus;
      if (status != null) {
        await AuthPreferences.saveProviderVerificationStatus(status.name);
      }
    } catch (_) {
      // Non-fatal if SharedPreferences is unavailable.
    }
  }

  void applyResolvedMe(MeProfile me, {required String uid}) {
    _sessionToken++;
    _activeUid = uid;
    _me = me;
    _providerProfile = me.providerProfile;
    _activeWorkspace = AppWorkspace.defaultForRole(me.role);
    _authErrorMessage = null;
    _errorMessage = null;
    _isResolvingRole = false;
    unawaited(_cacheResolvedRole(me, providerProfile: me.providerProfile));
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  void setAuthError(String message) {
    final trimmed = message.trim();
    if (trimmed.isEmpty || _authErrorMessage == trimmed) return;
    _authErrorMessage = trimmed;
    notifyListeners();
  }

  void clearAuthError() {
    if (_authErrorMessage == null) return;
    _authErrorMessage = null;
    notifyListeners();
  }

  static bool isAccountRevokedOrSuspended(Object error) {
    if (error is! ApiException) return false;
    final code = error.statusCode;
    if (code != 401 && code != 403) return false;
    final lower = error.message.toLowerCase();
    return lower.contains('suspended') || lower.contains('revoked');
  }

  bool _isStale(int token, String? uid) => token != _sessionToken || uid != _activeUid;

  String _message(Object error) {
    if (error is ApiException) return error.message;
    return error.toString().replaceFirst('Exception: ', '');
  }

  Future<void> resolveRoleForCurrentUser({
    UserRole? selectedRole,
    ProviderType? selectedProviderType,
    User? user,
    String? uidOverride,
    Map<String, dynamic>? claimsOverride,
  }) async {
    User? current = user;
    if (current == null && uidOverride == null) {
      try {
        current = FirebaseAuth.instance.currentUser;
      } catch (_) {
        current = null;
      }
    }
    final uid = uidOverride ?? current?.uid;
    final isSameUser = uid != null && uid == _activeUid;
    final token = ++_sessionToken;
    _activeUid = uid;
    _isResolvingRole = true;
    _errorMessage = null;
    if (!isSameUser) {
      _activeWorkspace = null;
    }
    notifyListeners();
    try {
      if (uid == null) {
        _me = null;
        _providerProfile = null;
        _activeWorkspace = null;
        return;
      }
      final me = await _repository.fetchMe();
      if (_isStale(token, uid)) return;
      _authErrorMessage = null;
      _me = me;
      _providerProfile = me.providerProfile;
      final allowed = AppWorkspace.allowedForRole(me.role);
      if (!isSameUser || _activeWorkspace == null || !allowed.contains(_activeWorkspace)) {
        _activeWorkspace = AppWorkspace.defaultForRole(me.role);
      }
      await _cacheResolvedRole(me, providerProfile: _providerProfile);
      // If server says provider but profile not embedded, try fetching it.
      if (me.role == UserRole.provider && _providerProfile == null) {
        try {
          final profile = await _repository.fetchMyProviderProfile();
          if (_isStale(token, uid)) return;
          _providerProfile = profile;
          if (profile != null) {
            await _cacheResolvedRole(me, providerProfile: profile);
          }
        } on ApiException catch (e) {
          if (e.statusCode != 404) rethrow;
        }
      }
    } catch (e) {
      if (!_isStale(token, uid)) {
        final msg = _message(e);
        _errorMessage = msg;
        if (isAccountRevokedOrSuspended(e)) {
          _authErrorMessage = msg;
          _me = null;
          _providerProfile = null;
          _activeWorkspace = null;
          rethrow;
        }
        // On transient failure / Render cold start, keep last known in-memory
        // role or fall back to the cached role in SharedPreferences so the
        // user is never locked out or redirected to LoginScreen.
        if (_me == null && uid != null) {
          String? cachedRoleStr;
          String? cachedProviderTypeStr;
          String? cachedStatusStr;
          try {
            cachedRoleStr = await AuthPreferences.savedRole();
            cachedProviderTypeStr = await AuthPreferences.savedProviderType();
            cachedStatusStr =
                await AuthPreferences.savedProviderVerificationStatus();
          } catch (_) {
            // Fall back to default patient role below if prefs are unavailable.
          }
          if (_isStale(token, uid)) return;
          final cachedRole = UserRole.fromValue(cachedRoleStr);
          final cachedProviderType =
              (cachedProviderTypeStr != null && cachedProviderTypeStr.isNotEmpty)
                  ? ProviderType.fromValue(cachedProviderTypeStr)
                  : null;
          final cachedStatus =
              (cachedStatusStr != null && cachedStatusStr.isNotEmpty)
                  ? VerificationStatus.fromValue(cachedStatusStr)
                  : null;
          _me = MeProfile(
            uid: uid,
            email: current?.email ?? '',
            name: current?.displayName ?? '',
            phone: '',
            role: cachedRole,
            providerType: cachedProviderType,
            providerStatus: cachedStatus,
          );
        }
        final allowed = AppWorkspace.allowedForRole(role);
        if (_activeWorkspace == null || !allowed.contains(_activeWorkspace)) {
          _activeWorkspace = AppWorkspace.defaultForRole(role);
        }
      }
    } finally {
      if (!_isStale(token, uid)) {
        _isResolvingRole = false;
        notifyListeners();
      }
    }
  }

  Future<void> refreshStatus() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await user.getIdToken(true);
    await resolveRoleForCurrentUser(user: user);
    await refreshForActiveWorkspace();
  }

  Future<void> loadProviderWorkspaceData() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? _activeUid;
    if (uid == null) return;
    final token = _sessionToken;
    _setLoading(true);
    _errorMessage = null;
    try {
      final profile = await _repository.fetchMyProviderProfile();
      if (_isStale(token, uid)) return;
      _providerProfile = profile;
      if (profile != null || role == UserRole.admin) {
        final results = await Future.wait<dynamic>([
          _repository.getMyListings(),
          _repository.getProviderOrders(),
        ]);
        if (_isStale(token, uid)) return;
        _listings = (results[0] as List).cast<ServiceListing>();
        _orders = (results[1] as List).cast<OrderItem>();
      } else {
        _listings = const [];
        _orders = const [];
      }
    } catch (e) {
      if (!_isStale(token, uid)) _errorMessage = _message(e);
      rethrow;
    } finally {
      if (!_isStale(token, uid)) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> refreshForActiveWorkspace() async {
    final workspace = activeWorkspace;
    if (workspace == AppWorkspace.admin && role == UserRole.admin) {
      await refreshForCurrentRole();
    } else if (workspace == AppWorkspace.provider &&
        (role == UserRole.provider || role == UserRole.admin)) {
      await loadProviderWorkspaceData();
    } else {
      await loadMyOrders();
    }
  }

  Future<void> refreshForCurrentRole() async {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? _activeUid;
    if (uid == null) return;
    final token = _sessionToken;
    _setLoading(true);
    _errorMessage = null;
    try {
      if (role == UserRole.admin) {
        await Future.wait([
          loadAdminProviders(),
          loadAdminUsers(),
          loadAdminOperations(),
          loadAdminAuditLogs(),
        ]);
      } else if (role == UserRole.provider) {
        final profile = await _repository.fetchMyProviderProfile();
        if (_isStale(token, uid)) return;
        _providerProfile = profile;
        if (profile != null) {
          final results = await Future.wait<dynamic>([
            _repository.getMyListings(),
            _repository.getProviderOrders(),
          ]);
          if (_isStale(token, uid)) return;
          _listings = (results[0] as List).cast<ServiceListing>();
          _orders = (results[1] as List).cast<OrderItem>();
        } else {
          _listings = const [];
          _orders = const [];
        }
      } else {
        await loadMyOrders();
      }
    } catch (e) {
      if (!_isStale(token, uid)) _errorMessage = _message(e);
      rethrow;
    } finally {
      if (!_isStale(token, uid)) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  // Provider
  Future<void> loadMyProviderProfile() async {
    _providerProfile = await _repository.fetchMyProviderProfile();
    notifyListeners();
  }

  Future<ProviderProfile> submitProviderProfile({
    required ProviderType providerType,
    required String displayName,
    required String ownerName,
    required String phone,
    required String address,
    required String licenseNumber,
  }) async {
    final saved = await _repository.upsertMyProviderProfile({
      'providerType': providerType.apiValue,
      'displayName': displayName,
      'ownerName': ownerName,
      'phone': phone,
      'address': address,
      'licenseNumber': licenseNumber,
    });
    _providerProfile = saved;
    _me = _me == null
        ? null
        : MeProfile(
            uid: _me!.uid,
            email: _me!.email,
            name: _me!.name,
            phone: _me!.phone,
            // Preserve the server-verified role from GET /api/me.
            role: _me!.role,
            providerType: saved.providerType,
            providerStatus: saved.status,
            providerProfile: saved,
            createdAt: _me!.createdAt,
          );
    notifyListeners();
    return saved;
  }

  Future<void> loadMyListings() async {
    _listings = await _repository.getMyListings();
    notifyListeners();
  }

  Future<ServiceListing> createListing({
    required ProviderType providerType,
    required String title,
    required String description,
    required String price,
    required bool active,
    Map<String, dynamic> metadata = const {},
  }) async {
    final created = await _repository.createMyListing({
      'providerType': providerType.apiValue,
      'title': title,
      'description': description,
      'price': price,
      'active': active,
      'metadata': metadata,
    });
    _listings = [created, ..._listings.where((l) => l.id != created.id)];
    notifyListeners();
    return created;
  }

  Future<ServiceListing> patchListing(String listingId, Map<String, dynamic> patch) async {
    final updated = await _repository.patchMyListing(listingId, patch);
    _listings = _listings.map((l) => l.id == listingId ? updated : l).toList();
    notifyListeners();
    return updated;
  }

  Future<void> loadProviderOrders() async {
    _orders = await _repository.getProviderOrders();
    notifyListeners();
  }

  Future<OrderItem> updateOrderStatus(String orderId, String status, {String? notes}) async {
    final updated = await _repository.patchProviderOrderStatus(orderId, status: status, notes: notes);
    _orders = _orders.map((o) => o.id == orderId ? updated : o).toList();
    _myOrders = _myOrders.map((o) => o.id == orderId ? updated : o).toList();
    notifyListeners();
    return updated;
  }

  // Patient marketplace
  Future<void> loadMarketplaceListings({String? type}) async {
    _marketplaceListings = await _repository.getMarketplaceListings(type: type);
    notifyListeners();
  }

  Future<OrderItem> placeMarketplaceOrder({
    required String type,
    required String providerId,
    required String serviceId,
    required String serviceTitle,
    required String patientName,
    required String patientPhone,
    required String amount,
    String notes = '',
  }) async {
    final created = await _repository.createOrder({
      'type': type,
      'providerId': providerId,
      'serviceId': serviceId,
      'serviceTitle': serviceTitle,
      'patientName': patientName,
      'patientPhone': patientPhone,
      'amount': amount,
      'notes': notes,
    });
    _myOrders = [created, ..._myOrders.where((o) => o.id != created.id)];
    notifyListeners();
    return created;
  }

  Future<void> loadMyOrders() async {
    _myOrders = await _repository.getMyOrders();
    notifyListeners();
  }

  Future<OrderItem> cancelMyOrder(String orderId) async {
    final updated = await _repository.cancelMyOrder(orderId);
    _myOrders = _myOrders.map((o) => o.id == orderId ? updated : o).toList();
    notifyListeners();
    return updated;
  }

  Future<PaymentInitiateResponse> initiateOrderPayment(
    String orderId, {
    required String method,
  }) =>
      _repository.initiateOrderPayment(orderId, method: method);

  Future<OrderItem> verifyOrderPayment(
    String orderId, {
    required String paymentOrderId,
    required String signature,
    required String method,
    String? payerRef,
    bool simulateFailure = false,
  }) async {
    final updated = await _repository.verifyOrderPayment(
      orderId,
      paymentOrderId: paymentOrderId,
      signature: signature,
      method: method,
      payerRef: payerRef,
      simulateFailure: simulateFailure,
    );
    _myOrders = _myOrders.map((o) => o.id == orderId ? updated : o).toList();
    _orders = _orders.map((o) => o.id == orderId ? updated : o).toList();
    notifyListeners();
    return updated;
  }

  // Admin
  Future<void> loadAdminProviders({String? status}) async {
    final items = await _repository.getAdminProviders(status: status);
    if (status == null) {
      _providers = items;
    } else {
      // Merge by id; keep others.
      final byId = {for (final p in _providers) p.id: p};
      for (final p in items) {
        byId[p.id] = p;
      }
      _providers = byId.values.toList();
    }
    notifyListeners();
  }

  Future<void> loadAdminUsers() async {
    _adminUsers = await _repository.getAdminUsers();
    notifyListeners();
  }

  Future<void> banAdminUser(String uid, {String? reason}) async {
    await _repository.banAdminUser(uid, reason: reason);
  }

  Future<void> unbanAdminUser(String uid) async {
    await _repository.unbanAdminUser(uid);
  }

  Future<void> deleteAdminUser(String uid) async {
    await _repository.deleteAdminUser(uid);
  }

  Future<void> loadAdminOperations() async {
    _operations = await _repository.getAdminOperations();
    notifyListeners();
  }

  Future<void> loadAdminAuditLogs() async {
    _auditLogs = await _repository.getAdminAuditLogs();
    notifyListeners();
  }

  Future<void> approveProvider(String providerId) async {
    final updated = await _repository.verifyProvider(providerId);
    _providers = _providers.map((p) => p.id == providerId ? updated : p).toList();
    notifyListeners();
  }

  Future<void> rejectProvider(String providerId, {required String reason}) async {
    final updated = await _repository.rejectProvider(providerId, rejectionReason: reason);
    _providers = _providers.map((p) => p.id == providerId ? updated : p).toList();
    notifyListeners();
  }

  Future<ProviderProfile> purgeProviderKyc(String providerId) async {
    final updated = await _repository.purgeProviderKyc(providerId);
    _providers = _providers.map((p) => p.id == providerId ? updated : p).toList();
    notifyListeners();
    return updated;
  }

  // Phase 4: Document uploads & signed document links
  Future<ProviderProfile?> uploadMyKyc({
    required Uint8List bytes,
    required String fileName,
  }) async {
    final data = await _repository.uploadMyKycDocument(
      bytes: bytes,
      fileName: fileName,
    );
    ProviderProfile? updated;
    if (data.containsKey('id') && data['id'] != null && data['id'].toString().isNotEmpty) {
      updated = ProviderProfile.fromJson(data);
    } else if (_providerProfile != null) {
      updated = _providerProfile!.copyWith(
        kycDocumentUrl: (data['kycDocumentUrl'] ?? data['url'])?.toString(),
        kycFileName: (data['kycFileName'] ?? data['fileName'] ?? fileName).toString(),
        hasKycDocument: true,
      );
    } else {
      updated = await _repository.fetchMyProviderProfile();
    }
    if (updated != null) {
      _providerProfile = updated;
      _me = _me == null
          ? null
          : MeProfile(
              uid: _me!.uid,
              email: _me!.email,
              name: _me!.name,
              phone: _me!.phone,
              role: _me!.role,
              providerType: updated.providerType,
              providerStatus: updated.status,
              providerProfile: updated,
              createdAt: _me!.createdAt,
            );
      notifyListeners();
    }
    return updated;
  }

  Future<SignedDocumentLink> getProviderKycLink(String providerId) =>
      _repository.getProviderKycUrl(providerId);

  Future<OrderItem?> uploadOrderReport(
    String orderId, {
    required Uint8List bytes,
    required String fileName,
  }) async {
    final data = await _repository.uploadOrderReport(
      orderId,
      bytes: bytes,
      fileName: fileName,
    );
    OrderItem? updated;
    if (data.containsKey('id') && data['id'] != null && data['id'].toString().isNotEmpty) {
      updated = OrderItem.fromJson(data);
      _orders = _orders.map((o) => o.id == orderId ? updated! : o).toList();
      _myOrders = _myOrders.map((o) => o.id == orderId ? updated! : o).toList();
    } else {
      final newUrl = (data['reportUrl'] ?? data['url'])?.toString();
      final newName = (data['reportFileName'] ?? data['fileName'] ?? fileName).toString();
      _orders = _orders
          .map((o) => o.id == orderId
              ? o.copyWith(reportUrl: newUrl, reportFileName: newName, hasReport: true)
              : o)
          .toList();
      _myOrders = _myOrders
          .map((o) => o.id == orderId
              ? o.copyWith(reportUrl: newUrl, reportFileName: newName, hasReport: true)
              : o)
          .toList();
      final match = _orders.where((o) => o.id == orderId);
      if (match.isNotEmpty) updated = match.first;
    }
    notifyListeners();
    return updated;
  }

  Future<SignedDocumentLink> getOrderReportLink(
    String orderId, {
    bool download = false,
  }) =>
      _repository.getOrderReportUrl(orderId, download: download);

  Future<OrderItem?> uploadOrderPrescription(
    String orderId, {
    required Uint8List bytes,
    required String fileName,
  }) async {
    final data = await _repository.uploadOrderPrescription(
      orderId,
      bytes: bytes,
      fileName: fileName,
    );
    OrderItem? updated;
    if (data.containsKey('id') && data['id'] != null && data['id'].toString().isNotEmpty) {
      updated = OrderItem.fromJson(data);
      _orders = _orders.map((o) => o.id == orderId ? updated! : o).toList();
      _myOrders = _myOrders.map((o) => o.id == orderId ? updated! : o).toList();
    } else {
      final newUrl = (data['prescriptionUrl'] ?? data['url'])?.toString();
      final newName =
          (data['prescriptionFileName'] ?? data['fileName'] ?? fileName).toString();
      _orders = _orders
          .map((o) => o.id == orderId
              ? o.copyWith(
                  prescriptionUrl: newUrl,
                  prescriptionFileName: newName,
                  hasPrescription: true,
                )
              : o)
          .toList();
      _myOrders = _myOrders
          .map((o) => o.id == orderId
              ? o.copyWith(
                  prescriptionUrl: newUrl,
                  prescriptionFileName: newName,
                  hasPrescription: true,
                )
              : o)
          .toList();
      final match = _myOrders.where((o) => o.id == orderId);
      if (match.isNotEmpty) updated = match.first;
    }
    notifyListeners();
    return updated;
  }

  Future<SignedDocumentLink> getOrderPrescriptionLink(String orderId) =>
      _repository.getOrderPrescriptionUrl(orderId);

  // Legacy compatibility for old screens calling these names.
  Future<void> saveListing(ServiceListing listing) async {
    final isNew = !_listings.any((l) => l.id == listing.id);
    if (isNew) {
      await createListing(
        providerType: listing.providerType,
        title: listing.title,
        description: listing.description,
        price: listing.price,
        active: listing.active,
        metadata: listing.metadata,
      );
    } else {
      await patchListing(listing.id, {
        'title': listing.title,
        'description': listing.description,
        'price': listing.price,
        'active': listing.active,
        'metadata': listing.metadata,
      });
    }
  }

  Future<void> deleteListing(String listingId) async {
    // Backend spec has no delete endpoint; keep safe local removal only if present.
    _listings = _listings.where((l) => l.id != listingId).toList();
    notifyListeners();
  }

  Future<void> clearSession() async {
    _sessionToken++;
    _activeUid = null;
    _me = null;
    _providerProfile = null;
    _activeWorkspace = null;
    _providers = const [];
    _listings = const [];
    _orders = const [];
    _myOrders = const [];
    _marketplaceListings = const [];
    _auditLogs = const [];
    _adminUsers = const [];
    _operations = null;
    _isLoading = false;
    _isResolvingRole = false;
    _errorMessage = null;
    notifyListeners();
  }
}

class MarketplaceScope extends InheritedNotifier<MarketplaceController> {
  const MarketplaceScope({super.key, required MarketplaceController controller, required super.child})
      : super(notifier: controller);

  static MarketplaceController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<MarketplaceScope>();
    assert(scope != null, 'MarketplaceScope not found');
    return scope!.notifier!;
  }

  static MarketplaceController? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<MarketplaceScope>()?.notifier;
  }
}
