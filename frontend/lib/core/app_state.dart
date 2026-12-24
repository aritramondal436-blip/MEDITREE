import 'package:flutter/widgets.dart';

import '../services/api_service.dart';
import 'app_data.dart';
import 'app_models.dart';

class AppState extends ChangeNotifier {
  UserProfile _user = sampleUser;
  final List<Appointment> _appointments = seedAppointments();
  final List<MedicalReport> _reports = seedReports();
  final List<AppNotification> _notifications = seedNotifications();
  final List<MedicineOrder> _medicineOrders = [];
  final List<AmbulanceRequest> _ambulanceRequests = [];

  bool notificationsEnabled = true;
  bool biometricEnabled = false;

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

  void addAppointment(Appointment appointment) {
    _appointments.insert(0, appointment);
    _notifications.insert(
      0,
      AppNotification(
        id: 'NTF-${DateTime.now().millisecondsSinceEpoch}',
        title: 'Booking confirmed',
        message:
            '${appointment.title} is confirmed for ${appointment.time}. We will remind you before your visit.',
        time: 'Just now',
        type: AppNotificationType.appointment,
      ),
    );
    notifyListeners();
  }

  void requestAmbulance(AmbulanceRequest request) {
    _ambulanceRequests.insert(0, request);
    _appointments.insert(
      0,
      Appointment(
        id: 'APT-${request.id}',
        service: ServiceType.ambulance,
        title: 'Emergency ambulance',
        subtitle: '${request.pickupAddress} → ${request.destinationAddress}',
        date: request.createdAt,
        time: 'Now',
        location: request.pickupAddress,
        price: 'Rs. 499 base',
      ),
    );
    _notifications.insert(
      0,
      AppNotification(
        id: 'NTF-${DateTime.now().millisecondsSinceEpoch}',
        title: 'Ambulance requested',
        message: 'Help is being dispatched to ${request.pickupAddress}.',
        time: 'Just now',
        type: AppNotificationType.appointment,
      ),
    );
    notifyListeners();
  }

  void updateAmbulanceRequestStatus(
    String id,
    AmbulanceRequestStatus status,
  ) {
    final index = _ambulanceRequests.indexWhere((request) => request.id == id);
    if (index == -1) return;
    _ambulanceRequests[index] = _ambulanceRequests[index].copyWith(
      status: status,
    );
    final appointmentId = 'APT-$id';
    final appointmentIndex = _appointments.indexWhere(
      (appointment) => appointment.id == appointmentId,
    );
    if (appointmentIndex != -1) {
      final appointmentStatus = switch (status) {
        AmbulanceRequestStatus.completed => AppointmentStatus.completed,
        AmbulanceRequestStatus.cancelled => AppointmentStatus.cancelled,
        _ => AppointmentStatus.upcoming,
      };
      _appointments[appointmentIndex] = _appointments[appointmentIndex]
          .copyWith(status: appointmentStatus);
    }
    _notifications.insert(
      0,
      AppNotification(
        id: 'NTF-${DateTime.now().millisecondsSinceEpoch}',
        title: 'Ambulance status updated',
        message: 'Your ambulance request is now ${status.label.toLowerCase()}.',
        time: 'Just now',
        type: AppNotificationType.appointment,
      ),
    );
    notifyListeners();
  }

  Future<MedicineOrder> placeMedicineOrder(MedicineOrder order) async {
    final created = MedicineOrder.fromJson(
      await ApiService.placeMedicineOrder(order.toApiJson()),
    );
    _medicineOrders.insert(0, created);
    _notifications.insert(
      0,
      AppNotification(
        id: 'NTF-${DateTime.now().millisecondsSinceEpoch}',
        title: 'Medicine order placed',
        message:
            '${created.medicineName} (x${created.quantity}) has been placed. You can track status in Pharmacy orders.',
        time: 'Just now',
        type: AppNotificationType.system,
      ),
    );
    notifyListeners();
    return created;
  }

  Future<void> loadMedicineOrders() async {
    final items = await ApiService.getMedicineOrders();
    _medicineOrders
      ..clear()
      ..addAll(items.map(MedicineOrder.fromJson));
    notifyListeners();
  }

  void updateMedicineOrderStatus(String id, MedicineOrderStatus status) {
    final index = _medicineOrders.indexWhere((o) => o.id == id);
    if (index == -1) return;
    _medicineOrders[index] = _medicineOrders[index].copyWith(status: status);
    notifyListeners();
  }

  void cancelAppointment(String id) {
    final index = _appointments.indexWhere(
      (appointment) => appointment.id == id,
    );
    if (index == -1) return;
    _appointments[index] = _appointments[index].copyWith(
      status: AppointmentStatus.cancelled,
    );
    notifyListeners();
  }

  void updateProfile(UserProfile profile) {
    _user = profile;
    notifyListeners();
  }

  void markNotificationRead(String id) {
    final index = _notifications.indexWhere(
      (notification) => notification.id == id,
    );
    if (index == -1 || _notifications[index].read) return;
    _notifications[index] = _notifications[index].copyWith(read: true);
    notifyListeners();
  }

  void markAllNotificationsRead() {
    for (var i = 0; i < _notifications.length; i++) {
      if (!_notifications[i].read) {
        _notifications[i] = _notifications[i].copyWith(read: true);
      }
    }
    notifyListeners();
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
