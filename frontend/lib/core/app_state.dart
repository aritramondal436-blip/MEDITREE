import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';

import '../services/api_service.dart';
import 'app_models.dart';

class AppState extends ChangeNotifier {
  AppState({UserProfile? initialUser}) : _user = initialUser ?? _anonymousUser;

  static const UserProfile _anonymousUser = UserProfile(
    name: 'Patient',
    email: '',
    phone: '',
    address: '',
    bloodGroup: '',
    memberSince: '',
  );

  UserProfile _user;
  final List<Appointment> _appointments = [];
  final List<MedicalReport> _reports = [];
  final List<AppNotification> _notifications = [];
  final List<MedicineOrder> _medicineOrders = [];
  final List<AmbulanceRequest> _ambulanceRequests = [];

  bool notificationsEnabled = true;
  bool biometricEnabled = false;
  bool isLoading = false;
  bool hasLoadedOnce = false;
  String? errorMessage;

  UserProfile get user => _user;
  List<Appointment> get appointments => List.unmodifiable(_appointments);
  List<MedicalReport> get reports => List.unmodifiable(_reports);
  List<AppNotification> get notifications => List.unmodifiable(_notifications);
  List<MedicineOrder> get medicineOrders => List.unmodifiable(_medicineOrders);
  List<AmbulanceRequest> get ambulanceRequests =>
      List.unmodifiable(_ambulanceRequests);

  int get unreadNotificationCount =>
      _notifications.where((notification) => !notification.read).length;

  List<Appointment> get upcomingAppointments => _appointments
      .where((appointment) => appointment.status == AppointmentStatus.upcoming)
      .toList();

  List<Appointment> get pastAppointments => _appointments
      .where((appointment) => appointment.status != AppointmentStatus.upcoming)
      .toList();

  int get readyReportCount => _reports.where((report) => report.isReady).length;

  bool get isAuthenticated {
    try {
      return FirebaseAuth.instance.currentUser != null;
    } catch (_) {
      return false;
    }
  }

  void clear() {
    _user = _anonymousUser;
    _appointments.clear();
    _reports.clear();
    _notifications.clear();
    _medicineOrders.clear();
    _ambulanceRequests.clear();
    notificationsEnabled = true;
    biometricEnabled = false;
    isLoading = false;
    hasLoadedOnce = false;
    errorMessage = null;
    notifyListeners();
  }

  void clearError() {
    if (errorMessage == null) return;
    errorMessage = null;
    notifyListeners();
  }

  void _fail(Object error) {
    final message = error is ApiException
        ? error.message
        : error.toString().replaceFirst('Exception: ', '');
    errorMessage = message.isEmpty ? 'Something went wrong. Please try again.' : message;
    notifyListeners();
  }

  Future<void> loadAll() async {
    if (!isAuthenticated) return;
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    final failures = <String>[];
    Future<void> run(String label, Future<void> Function() fn) async {
      try {
        await fn();
      } catch (e) {
        failures.add(label);
      }
    }
    try {
      await _loadProfile();
    } catch (_) {
      failures.add('profile');
    }
    await Future.wait<void>([
      run('appointments', loadAppointments),
      run('ambulance requests', loadAmbulanceRequests),
      run('medicine orders', loadMedicineOrders),
      run('notifications', loadNotifications),
      run('reports', loadReports),
    ]);
    hasLoadedOnce = true;
    isLoading = false;
    if (failures.isNotEmpty && errorMessage == null) {
      errorMessage = 'Could not load: ${failures.join(', ')}. Pull to retry.';
    }
    notifyListeners();
  }

  Future<void> _loadProfile() async {
    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser == null) return;
    try {
      final data = await ApiService.getProfile();
      _user = UserProfile.fromApiJson(
        data,
        fallbackEmail: firebaseUser.email,
      );
    } on ApiException catch (error) {
      if (error.statusCode != 404) rethrow;
      final created = await ApiService.updateProfile({
        'name': firebaseUser.displayName?.trim().isEmpty == false
            ? firebaseUser.displayName!.trim()
            : (firebaseUser.email ?? 'MediCare User').split('@').first,
        'email': firebaseUser.email ?? '',
        'phone': '',
        'address': '',
        'bloodGroup': '',
        'height': '',
        'weight': '',
        'allergies': '',
      });
      _user = UserProfile.fromApiJson(
        created,
        fallbackEmail: firebaseUser.email,
      );
    }
    notifyListeners();
  }

  Future<void> loadProfile() async {
    try {
      await _loadProfile();
    } catch (error) {
      _fail(error);
      rethrow;
    }
  }

  Future<void> updateProfile(UserProfile profile) async {
    try {
      final data = await ApiService.updateProfile(profile.toApiJson());
      _user = UserProfile.fromApiJson(data, fallbackEmail: profile.email);
      errorMessage = null;
      notifyListeners();
    } catch (error) {
      _fail(error);
      rethrow;
    }
  }

  Future<void> loadAppointments() async {
    try {
      final items = await ApiService.getAppointments();
      _appointments
        ..clear()
        ..addAll(items.map(Appointment.fromApiJson));
      notifyListeners();
    } catch (error) {
      _fail(error);
      rethrow;
    }
  }

  Future<Appointment> addAppointment(Appointment appointment) async {
    try {
      final data = await ApiService.placeAppointment(appointment.toApiJson());
      final created = Appointment.fromApiJson(data);
      _appointments.insert(0, created);
      await loadNotifications();
      errorMessage = null;
      notifyListeners();
      return created;
    } catch (error) {
      _fail(error);
      rethrow;
    }
  }

  Future<void> cancelAppointment(String id) async {
    try {
      final data = await ApiService.cancelAppointment(id);
      final index = _appointments.indexWhere((item) => item.id == id);
      if (index != -1) {
        _appointments[index] = Appointment.fromApiJson(data);
      }
      await loadNotifications();
      notifyListeners();
    } catch (error) {
      _fail(error);
      rethrow;
    }
  }

  Future<void> loadAmbulanceRequests() async {
    try {
      final items = await ApiService.getAmbulanceRequests();
      _ambulanceRequests
        ..clear()
        ..addAll(items.map(AmbulanceRequest.fromApiJson));
      notifyListeners();
    } catch (error) {
      _fail(error);
      rethrow;
    }
  }

  Future<AmbulanceRequest> requestAmbulance(AmbulanceRequest request) async {
    try {
      final data = await ApiService.placeAmbulanceRequest(request.toApiJson());
      final created = AmbulanceRequest.fromApiJson(data);
      _ambulanceRequests.insert(0, created);
      await loadNotifications();
      errorMessage = null;
      notifyListeners();
      return created;
    } catch (error) {
      _fail(error);
      rethrow;
    }
  }

  Future<void> cancelAmbulanceRequest(String id) async {
    try {
      final data = await ApiService.cancelAmbulanceRequest(id);
      final index = _ambulanceRequests.indexWhere((item) => item.id == id);
      if (index != -1) {
        _ambulanceRequests[index] = AmbulanceRequest.fromApiJson(data);
      }
      await loadNotifications();
      notifyListeners();
    } catch (error) {
      _fail(error);
      rethrow;
    }
  }

  Future<MedicineOrder> placeMedicineOrder(MedicineOrder order) async {
    try {
      final data = await ApiService.placeMedicineOrder(order.toApiJson());
      final created = MedicineOrder.fromJson(data);
      _medicineOrders.insert(0, created);
      await loadNotifications();
      errorMessage = null;
      notifyListeners();
      return created;
    } catch (error) {
      _fail(error);
      rethrow;
    }
  }

  Future<void> loadMedicineOrders() async {
    try {
      final items = await ApiService.getMedicineOrders();
      _medicineOrders
        ..clear()
        ..addAll(items.map(MedicineOrder.fromJson));
      notifyListeners();
    } catch (error) {
      _fail(error);
      rethrow;
    }
  }

  Future<void> cancelMedicineOrder(String id) async {
    try {
      final data = await ApiService.cancelMedicineOrder(id);
      final index = _medicineOrders.indexWhere((item) => item.id == id);
      if (index != -1) {
        _medicineOrders[index] = MedicineOrder.fromJson(data);
      }
      await loadNotifications();
      notifyListeners();
    } catch (error) {
      _fail(error);
      rethrow;
    }
  }

  Future<void> loadReports() async {
    try {
      final items = await ApiService.getReports();
      _reports
        ..clear()
        ..addAll(items.map(MedicalReport.fromApiJson));
      notifyListeners();
    } catch (error) {
      _fail(error);
      rethrow;
    }
  }

  Future<void> loadNotifications() async {
    try {
      final items = await ApiService.getNotifications();
      _notifications
        ..clear()
        ..addAll(items.map(AppNotification.fromApiJson));
      notifyListeners();
    } catch (error) {
      _fail(error);
      rethrow;
    }
  }

  Future<void> markNotificationRead(String id) async {
    final index = _notifications.indexWhere(
      (notification) => notification.id == id,
    );
    if (index == -1 || _notifications[index].read) return;
    try {
      final data = await ApiService.markNotificationRead(id);
      _notifications[index] = AppNotification.fromApiJson(data);
      notifyListeners();
    } catch (error) {
      _fail(error);
      rethrow;
    }
  }

  Future<void> markAllNotificationsRead() async {
    final unread = _notifications
        .where((notification) => !notification.read)
        .toList();
    if (unread.isEmpty) return;
    try {
      await ApiService.markAllNotificationsRead(
        unread
            .map(
              (n) => {
                'id': n.id,
                'read': n.read,
              },
            )
            .toList(),
      );
      await loadNotifications();
    } catch (error) {
      _fail(error);
      rethrow;
    }
  }

  void setNotificationsEnabled(bool value) {
    notificationsEnabled = value;
    notifyListeners();
  }

  void setBiometricEnabled(bool value) {
    biometricEnabled = value;
    notifyListeners();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope was not found above this context.');
    return scope!.notifier!;
  }
}
