import 'package:flutter/material.dart';

import 'formatters.dart';

enum ServiceType { ambulance, doctors, hospitals, pharmacy, nurses, tests }

extension ServiceTypeInfo on ServiceType {
  String get label {
    switch (this) {
      case ServiceType.ambulance:
        return 'Ambulance';
      case ServiceType.doctors:
        return 'Doctors';
      case ServiceType.hospitals:
        return 'Hospitals';
      case ServiceType.pharmacy:
        return 'Pharmacy';
      case ServiceType.nurses:
        return 'Nurses (Aya)';
      case ServiceType.tests:
        return 'Blood Tests';
    }
  }

  IconData get icon {
    switch (this) {
      case ServiceType.ambulance:
        return Icons.airport_shuttle_rounded;
      case ServiceType.doctors:
        return Icons.medical_services_rounded;
      case ServiceType.hospitals:
        return Icons.local_hospital_rounded;
      case ServiceType.pharmacy:
        return Icons.medication_rounded;
      case ServiceType.nurses:
        return Icons.volunteer_activism_rounded;
      case ServiceType.tests:
        return Icons.bloodtype_rounded;
    }
  }
}

class UserProfile {
  const UserProfile({
    required this.name,
    required this.email,
    required this.phone,
    required this.address,
    required this.bloodGroup,
    required this.memberSince,
    this.height = '172 cm',
    this.weight = '68 kg',
    this.allergies = 'None reported',
  });

  final String name;
  final String email;
  final String phone;
  final String address;
  final String bloodGroup;
  final String memberSince;
  final String height;
  final String weight;
  final String allergies;

  String get firstName {
    final parts = name.trim().split(' ');
    return parts.isEmpty ? name : parts.first;
  }

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'U';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  UserProfile copyWith({
    String? name,
    String? email,
    String? phone,
    String? address,
    String? bloodGroup,
    String? height,
    String? weight,
    String? allergies,
  }) {
    return UserProfile(
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      memberSince: memberSince,
      height: height ?? this.height,
      weight: weight ?? this.weight,
      allergies: allergies ?? this.allergies,
    );
  }

  Map<String, dynamic> toApiJson() => {
        'name': name,
        'email': email,
        'phone': phone,
        'address': address,
        'bloodGroup': bloodGroup,
        'height': height,
        'weight': weight,
        'allergies': allergies,
      };

  factory UserProfile.fromApiJson(
    Map<String, dynamic> json, {
    String? fallbackEmail,
  }) {
    return UserProfile(
      name: (json['name'] ?? '').toString().trim().isEmpty
          ? 'MediCare User'
          : json['name'].toString(),
      email: (json['email'] ?? fallbackEmail ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      bloodGroup: (json['bloodGroup'] ?? '').toString(),
      memberSince: 'Member since ${DateTime.now().year}',
      height: (json['height'] ?? '').toString().isEmpty
          ? '172 cm'
          : json['height'].toString(),
      weight: (json['weight'] ?? '').toString().isEmpty
          ? '68 kg'
          : json['weight'].toString(),
      allergies: (json['allergies'] ?? '').toString().isEmpty
          ? 'None reported'
          : json['allergies'].toString(),
    );
  }
}

DateTime? _parseDate(Object? value) {
  if (value is! String || value.isEmpty) return null;
  return DateTime.tryParse(value)?.toLocal();
}

String _relativeTime(DateTime? date) {
  if (date == null) return 'Just now';
  final difference = DateTime.now().difference(date);
  if (difference.inMinutes < 1) return 'Just now';
  if (difference.inMinutes < 60) return '${difference.inMinutes} min ago';
  if (difference.inHours < 24) return '${difference.inHours} hours ago';
  if (difference.inDays == 1) return 'Yesterday';
  if (difference.inDays < 7) return '${difference.inDays} days ago';
  return '${date.day}/${date.month}/${date.year}';
}

enum AppointmentStatus { upcoming, completed, cancelled }

extension AppointmentStatusInfo on AppointmentStatus {
  String get label {
    switch (this) {
      case AppointmentStatus.upcoming:
        return 'Upcoming';
      case AppointmentStatus.completed:
        return 'Completed';
      case AppointmentStatus.cancelled:
        return 'Cancelled';
    }
  }
}

enum AmbulanceRequestStatus {
  requested,
  assigned,
  enRoute,
  arrived,
  completed,
  cancelled,
}

extension AmbulanceRequestStatusInfo on AmbulanceRequestStatus {
  String get label {
    switch (this) {
      case AmbulanceRequestStatus.requested:
        return 'Requested';
      case AmbulanceRequestStatus.assigned:
        return 'Assigned';
      case AmbulanceRequestStatus.enRoute:
        return 'On the way';
      case AmbulanceRequestStatus.arrived:
        return 'Arrived';
      case AmbulanceRequestStatus.completed:
        return 'Completed';
      case AmbulanceRequestStatus.cancelled:
        return 'Cancelled';
    }
  }
}

class AmbulanceRequest {
  const AmbulanceRequest({
    required this.id,
    required this.pickupAddress,
    required this.destinationAddress,
    required this.patientName,
    required this.phone,
    required this.createdAt,
    this.notes = '',
    this.latitude,
    this.longitude,
    this.locationUrl,
    this.status = AmbulanceRequestStatus.requested,
    this.assignedUnit = 'MediCare Ambulance',
    this.contactNumber = '1800 200 911',
    this.eta = '8 min',
  });

  final String id;
  final String pickupAddress;
  final String destinationAddress;
  final String patientName;
  final String phone;
  final DateTime createdAt;
  final String notes;
  final double? latitude;
  final double? longitude;
  final String? locationUrl;
  final AmbulanceRequestStatus status;
  final String assignedUnit;
  final String contactNumber;
  final String eta;

  AmbulanceRequest copyWith({AmbulanceRequestStatus? status}) {
    return AmbulanceRequest(
      id: id,
      pickupAddress: pickupAddress,
      destinationAddress: destinationAddress,
      patientName: patientName,
      phone: phone,
      createdAt: createdAt,
      notes: notes,
      latitude: latitude,
      longitude: longitude,
      locationUrl: locationUrl,
      status: status ?? this.status,
      assignedUnit: assignedUnit,
      contactNumber: contactNumber,
      eta: eta,
    );
  }

  Map<String, dynamic> toApiJson() => {
        'pickupAddress': pickupAddress,
        'destinationAddress': destinationAddress,
        'patientName': patientName,
        'phone': phone,
        'notes': notes,
        'latitude': latitude,
        'longitude': longitude,
      };

  factory AmbulanceRequest.fromApiJson(Map<String, dynamic> json) {
    final lat = json['latitude'];
    final lon = json['longitude'];
    final statusValue = (json['status'] ?? 'requested').toString();
    final status = AmbulanceRequestStatus.values.firstWhere(
      (value) => value.name == statusValue,
      orElse: () => AmbulanceRequestStatus.requested,
    );
    final latValue = lat is num ? lat.toDouble() : null;
    final lonValue = lon is num ? lon.toDouble() : null;
    return AmbulanceRequest(
      id: (json['id'] ?? '').toString(),
      pickupAddress: (json['pickupAddress'] ?? '').toString(),
      destinationAddress: (json['destinationAddress'] ?? '').toString(),
      patientName: (json['patientName'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      notes: (json['notes'] ?? '').toString(),
      createdAt: _parseDate(json['createdAt']) ?? DateTime.now(),
      latitude: latValue,
      longitude: lonValue,
      locationUrl: latValue != null && lonValue != null
          ? 'https://www.openstreetmap.org/?mlat=$latValue&mlon=$lonValue'
              '#map=16/$latValue/$lonValue'
          : null,
      status: status,
    );
  }
}

class Appointment {
  const Appointment({
    required this.id,
    required this.service,
    required this.title,
    required this.subtitle,
    required this.date,
    required this.time,
    required this.location,
    required this.price,
    this.status = AppointmentStatus.upcoming,
  });

  final String id;
  final ServiceType service;
  final String title;
  final String subtitle;
  final DateTime date;
  final String time;
  final String location;
  final String price;
  final AppointmentStatus status;

  Appointment copyWith({AppointmentStatus? status}) {
    return Appointment(
      id: id,
      service: service,
      title: title,
      subtitle: subtitle,
      date: date,
      time: time,
      location: location,
      price: price,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toApiJson() => {
        'service': service.name,
        'title': title,
        'subtitle': subtitle,
        'date':
            '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
        'time': time,
        'location': location,
        'price': price,
      };

  factory Appointment.fromApiJson(Map<String, dynamic> json) {
    final serviceValue = (json['service'] ?? 'doctors').toString();
    final service = ServiceType.values.firstWhere(
      (value) => value.name == serviceValue,
      orElse: () => ServiceType.doctors,
    );
    final statusValue = (json['status'] ?? 'upcoming').toString();
    final status = switch (statusValue) {
      'cancelled' => AppointmentStatus.cancelled,
      'completed' => AppointmentStatus.completed,
      _ => AppointmentStatus.upcoming,
    };
    return Appointment(
      id: (json['id'] ?? '').toString(),
      service: service,
      title: (json['title'] ?? '').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      date: _parseDate(json['date']) ??
          _parseDate(json['createdAt']) ??
          DateTime.now(),
      time: (json['time'] ?? '').toString(),
      location: (json['location'] ?? '').toString(),
      price: (json['price'] ?? '').toString(),
      status: status,
    );
  }
}

enum ReportFlag { normal, high, low }

class ReportParameter {
  const ReportParameter({
    required this.name,
    required this.value,
    required this.reference,
    this.flag = ReportFlag.normal,
  });

  final String name;
  final String value;
  final String reference;
  final ReportFlag flag;
}

class MedicalReport {
  const MedicalReport({
    required this.id,
    required this.title,
    required this.lab,
    required this.category,
    required this.date,
    required this.status,
    required this.summary,
    required this.parameters,
  });

  final String id;
  final String title;
  final String lab;
  final String category;
  final String date;
  final String status;
  final String summary;
  final List<ReportParameter> parameters;

  bool get isReady => status.toLowerCase() == 'ready';

  factory MedicalReport.fromApiJson(Map<String, dynamic> json) {
    final date = _parseDate(json['createdAt']) ??
        _parseDate(json['date']) ??
        DateTime.now();
    return MedicalReport(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Medical report').toString(),
      lab: (json['lab'] ?? 'MediCare Labs').toString(),
      category: (json['category'] ?? 'Pathology').toString(),
      date: '${date.day} ${monthShort[date.month - 1]} ${date.year}',
      status: (json['status'] ?? 'Pending').toString(),
      summary: (json['summary'] ?? 'No summary available.').toString(),
      parameters: const [],
    );
  }
}

enum AppNotificationType { appointment, report, offer, system }

class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.time,
    required this.type,
    this.read = false,
  });

  final String id;
  final String title;
  final String message;
  final String time;
  final AppNotificationType type;
  final bool read;

  AppNotification copyWith({bool? read}) {
    return AppNotification(
      id: id,
      title: title,
      message: message,
      time: time,
      type: type,
      read: read ?? this.read,
    );
  }

  factory AppNotification.fromApiJson(Map<String, dynamic> json) {
    final title = (json['title'] ?? 'Update').toString();
    final message = (json['message'] ?? '').toString();
    final combined = '$title $message'.toLowerCase();
    final type = combined.contains('report')
        ? AppNotificationType.report
        : combined.contains('offer') || combined.contains('discount')
        ? AppNotificationType.offer
        : combined.contains('booking') ||
            combined.contains('appointment') ||
            combined.contains('ambulance')
        ? AppNotificationType.appointment
        : AppNotificationType.system;
    return AppNotification(
      id: (json['id'] ?? '').toString(),
      title: title,
      message: message,
      time: _relativeTime(_parseDate(json['createdAt'])),
      type: type,
      read: json['read'] == true,
    );
  }
}

class ServiceItem {
  const ServiceItem({
    required this.type,
    required this.title,
    required this.description,
    required this.primary,
    required this.secondary,
  });

  final ServiceType type;
  final String title;
  final String description;
  final Color primary;
  final Color secondary;

  IconData get icon => type.icon;
}

class Benefit {
  const Benefit({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
  });

  final String title;
  final String description;
  final IconData icon;
  final Color color;
}

class CatalogEntry {
  const CatalogEntry({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.price,
    required this.badge,
    required this.tags,
    this.rating = 0,
    this.qualification,
    this.experience,
    this.specialization,
    this.availableSlots = const [],
    this.address,
    this.contactNumber,
    this.facilities = const [],
    this.associatedDoctors = const [],
    this.distanceKm,
    this.medicineInfo,
    this.inStock = true,
    this.requiresPrescription = false,
    this.unitLabel,
    this.serviceOptions = const [],
    this.availableLabs = const [],
    this.homeCollectionAvailable = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String price;
  final String badge;
  final List<String> tags;
  final double rating;
  final String? qualification;
  final String? experience;
  final String? specialization;
  final List<String> availableSlots;
  final String? address;
  final String? contactNumber;
  final List<String> facilities;
  final List<String> associatedDoctors;
  final double? distanceKm;
  final String? medicineInfo;
  final bool inStock;
  final bool requiresPrescription;
  final String? unitLabel;
  final List<String> serviceOptions;
  final List<String> availableLabs;
  final bool homeCollectionAvailable;
}

enum MedicineOrderStatus { placed, confirmed, packed, outForDelivery, delivered, cancelled }

extension MedicineOrderStatusInfo on MedicineOrderStatus {
  String get label {
    switch (this) {
      case MedicineOrderStatus.placed:
        return 'Placed';
      case MedicineOrderStatus.confirmed:
        return 'Confirmed';
      case MedicineOrderStatus.packed:
        return 'Packed';
      case MedicineOrderStatus.outForDelivery:
        return 'Out for delivery';
      case MedicineOrderStatus.delivered:
        return 'Delivered';
      case MedicineOrderStatus.cancelled:
        return 'Cancelled';
    }
  }

  static MedicineOrderStatus fromApi(String? value) {
    switch (value) {
      case 'confirmed':
        return MedicineOrderStatus.confirmed;
      case 'packed':
        return MedicineOrderStatus.packed;
      case 'outForDelivery':
      case 'out_for_delivery':
        return MedicineOrderStatus.outForDelivery;
      case 'delivered':
        return MedicineOrderStatus.delivered;
      case 'cancelled':
        return MedicineOrderStatus.cancelled;
      case 'placed':
      default:
        return MedicineOrderStatus.placed;
    }
  }
}

class MedicineOrder {
  const MedicineOrder({
    required this.id,
    required this.medicineName,
    required this.price,
    required this.quantity,
    required this.customerName,
    required this.phone,
    required this.address,
    required this.date,
    required this.status,
    this.prescriptionName,
    this.requiresPrescription = false,
    this.notes = '',
  });

  final String id;
  final String medicineName;
  final String price;
  final int quantity;
  final String customerName;
  final String phone;
  final String address;
  final DateTime date;
  final MedicineOrderStatus status;
  final String? prescriptionName;
  final bool requiresPrescription;
  final String notes;

  MedicineOrder copyWith({MedicineOrderStatus? status}) {
    return MedicineOrder(
      id: id,
      medicineName: medicineName,
      price: price,
      quantity: quantity,
      customerName: customerName,
      phone: phone,
      address: address,
      date: date,
      status: status ?? this.status,
      prescriptionName: prescriptionName,
      requiresPrescription: requiresPrescription,
      notes: notes,
    );
  }

  Map<String, dynamic> toApiJson() {
    return {
      'medicineName': medicineName,
      'price': price,
      'quantity': quantity,
      'customerName': customerName,
      'phone': phone,
      'address': address,
      'prescriptionName': prescriptionName,
      'requiresPrescription': requiresPrescription,
      'notes': notes,
    };
  }

  factory MedicineOrder.fromJson(Map<String, dynamic> json) {
    final rawDate = json['createdAt'] ?? json['date'];
    DateTime parsedDate;
    if (rawDate is String) {
      parsedDate = DateTime.tryParse(rawDate)?.toLocal() ?? DateTime.now();
    } else {
      parsedDate = DateTime.now();
    }
    final rawQty = json['quantity'];
    return MedicineOrder(
      id: (json['id'] ?? '').toString(),
      medicineName: (json['medicineName'] ?? '').toString(),
      price: (json['price'] ?? '').toString(),
      quantity: rawQty is int ? rawQty : int.tryParse('$rawQty') ?? 1,
      customerName: (json['customerName'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      date: parsedDate,
      status: MedicineOrderStatusInfo.fromApi(json['status'] as String?),
      prescriptionName: json['prescriptionName'] as String?,
      requiresPrescription: json['requiresPrescription'] == true,
      notes: (json['notes'] ?? '').toString(),
    );
  }
}

class ServiceCatalogConfig {
  const ServiceCatalogConfig({
    required this.type,
    required this.title,
    required this.tagline,
    required this.description,
    required this.primary,
    required this.secondary,
    required this.filters,
    required this.actionLabel,
    required this.entries,
  });

  final ServiceType type;
  final String title;
  final String tagline;
  final String description;
  final Color primary;
  final Color secondary;
  final List<String> filters;
  final String actionLabel;
  final List<CatalogEntry> entries;
}
