import 'package:flutter/material.dart';

import 'app_models.dart';
import 'app_theme.dart';

const sampleUser = UserProfile(
  name: 'Aritra Sen',
  email: 'aritra.sen@email.com',
  phone: '+91 98765 43210',
  address: '24, Palm Grove Residency, Salt Lake, Kolkata',
  bloodGroup: 'O+',
  memberSince: 'Member since 2022',
);

const serviceItems = <ServiceItem>[
  ServiceItem(
    type: ServiceType.ambulance,
    title: 'Ambulance',
    description: '24/7 rapid response with live tracking',
    primary: AppColors.ambulanceRed,
    secondary: Color(0xFFFF6B73),
  ),
  ServiceItem(
    type: ServiceType.doctors,
    title: 'Doctors',
    description: 'Emergency & routine doctor visits',
    primary: AppColors.doctorPurple,
    secondary: Color(0xFFA694F2),
  ),
  ServiceItem(
    type: ServiceType.hospitals,
    title: 'Hospitals',
    description: 'Nearby beds, distance & hospital type',
    primary: AppColors.hospitalBlue,
    secondary: Color(0xFF67C9F2),
  ),
  ServiceItem(
    type: ServiceType.pharmacy,
    title: 'Pharmacy',
    description: 'Medicines delivered to your doorstep',
    primary: AppColors.pharmacyGreen,
    secondary: Color(0xFF5DD9B3),
  ),
  ServiceItem(
    type: ServiceType.nurses,
    title: 'Nurses (Aya)',
    description: 'Trusted home care & assistance',
    primary: AppColors.doctorPurple,
    secondary: AppColors.purpleLight,
  ),
  ServiceItem(
    type: ServiceType.tests,
    title: 'Blood Tests',
    description: 'Lab tests with home sample collection',
    primary: Color(0xFFF43F5E),
    secondary: Color(0xFFFB7185),
  ),
];

const benefits = <Benefit>[
  Benefit(
    title: 'Quick Booking',
    description: 'Care in a few taps',
    icon: Icons.bolt_rounded,
    color: Color(0xFFF59E0B),
  ),
  Benefit(
    title: 'Verified Doctors',
    description: 'Trusted specialists',
    icon: Icons.verified_user_rounded,
    color: AppColors.hospitalBlue,
  ),
  Benefit(
    title: 'Secure Reports',
    description: 'Encrypted & private',
    icon: Icons.lock_rounded,
    color: AppColors.emerald,
  ),
  Benefit(
    title: '24x7 Support',
    description: 'Always by your side',
    icon: Icons.support_agent_rounded,
    color: AppColors.doctorPurple,
  ),
];

List<Appointment> seedAppointments() {
  final now = DateTime.now();
  return [
    Appointment(
      id: 'APT-1001',
      service: ServiceType.doctors,
      title: 'Cardiology Follow-up',
      subtitle: 'Dr. Ananya Sharma',
      date: now.add(const Duration(days: 1)),
      time: '10:30 AM',
      location: 'MediCare Heart Centre, Sector 5',
      price: 'Rs. 499',
    ),
    Appointment(
      id: 'APT-1002',
      service: ServiceType.tests,
      title: 'Full Body Health Checkup',
      subtitle: 'CityCare Diagnostics',
      date: now.subtract(const Duration(days: 26)),
      time: '08:00 AM',
      location: 'Home sample collection',
      price: 'Rs. 1,499',
      status: AppointmentStatus.completed,
    ),
    Appointment(
      id: 'APT-1003',
      service: ServiceType.nurses,
      title: 'Post-surgery Care',
      subtitle: 'Sunita Devi - Senior Aya',
      date: now.subtract(const Duration(days: 63)),
      time: '07:00 PM',
      location: 'Home visit',
      price: 'Rs. 899',
      status: AppointmentStatus.completed,
    ),
  ];
}

List<MedicalReport> seedReports() {
  return const [
    MedicalReport(
      id: 'RPT-2031',
      title: 'Full Body Health Checkup',
      lab: 'CityCare Diagnostics',
      category: 'Pathology',
      date: '12 Nov 2026',
      status: 'Ready',
      summary: 'Your overall health indicators are within the healthy range. Vitamin D is slightly low and can be improved with sunlight exposure and a prescribed supplement.',
      parameters: [
        ReportParameter(
          name: 'Hemoglobin',
          value: '14.2 g/dL',
          reference: '13.0 - 17.0 g/dL',
        ),
        ReportParameter(
          name: 'Fasting Glucose',
          value: '92 mg/dL',
          reference: '70 - 100 mg/dL',
        ),
        ReportParameter(
          name: 'Total Cholesterol',
          value: '196 mg/dL',
          reference: '125 - 200 mg/dL',
        ),
        ReportParameter(
          name: 'Vitamin D',
          value: '18 ng/mL',
          reference: '30 - 100 ng/mL',
          flag: ReportFlag.low,
        ),
        ReportParameter(
          name: 'Creatinine',
          value: '0.9 mg/dL',
          reference: '0.7 - 1.3 mg/dL',
        ),
      ],
    ),
    MedicalReport(
      id: 'RPT-2028',
      title: 'Lipid Profile',
      lab: 'Nova Pathology Lab',
      category: 'Pathology',
      date: '28 Oct 2026',
      status: 'Ready',
      summary: 'Cholesterol levels are well controlled. Continue your current diet and activity routine.',
      parameters: [
        ReportParameter(
          name: 'LDL Cholesterol',
          value: '104 mg/dL',
          reference: '0 - 130 mg/dL',
        ),
        ReportParameter(
          name: 'HDL Cholesterol',
          value: '48 mg/dL',
          reference: '40 - 60 mg/dL',
        ),
        ReportParameter(
          name: 'Triglycerides',
          value: '142 mg/dL',
          reference: '0 - 150 mg/dL',
        ),
      ],
    ),
    MedicalReport(
      id: 'RPT-2044',
      title: 'Thyroid Profile',
      lab: 'MediCare Labs',
      category: 'Hormones',
      date: '09 Dec 2026',
      status: 'Pending',
      summary: 'Your sample has been received and is being processed. The report will be available within 12 hours.',
      parameters: [],
    ),
    MedicalReport(
      id: 'RPT-2019',
      title: 'Chest X-Ray',
      lab: 'MediCare Imaging',
      category: 'Radiology',
      date: '02 Sep 2026',
      status: 'Ready',
      summary: 'Lungs are clear with no signs of infection. Heart size appears normal.',
      parameters: [],
    ),
  ];
}

List<AppNotification> seedNotifications() {
  return const [
    AppNotification(
      id: 'NTF-1',
      title: 'Appointment confirmed',
      message: 'Your cardiology follow-up with Dr. Ananya Sharma is confirmed for tomorrow at 10:30 AM.',
      time: '12 min ago',
      type: AppNotificationType.appointment,
    ),
    AppNotification(
      id: 'NTF-2',
      title: 'Report is ready',
      message: 'Your Full Body Health Checkup report is now available to view.',
      time: '2 hours ago',
      type: AppNotificationType.report,
    ),
    AppNotification(
      id: 'NTF-3',
      title: '20% off on lab tests',
      message: 'Book any full body checkup this week and save 20%. Home collection included.',
      time: 'Yesterday',
      type: AppNotificationType.offer,
    ),
    AppNotification(
      id: 'NTF-4',
      title: 'Stay protected this season',
      message: 'Flu shots are now available at all MediCare partner clinics.',
      time: '2 days ago',
      type: AppNotificationType.system,
      read: true,
    ),
  ];
}

const doctorCatalog = ServiceCatalogConfig(
  type: ServiceType.doctors,
  title: 'Doctors',
  tagline: 'Care from verified specialists',
  description:
      'Book an in-clinic visit or a home consultation with doctors across 20+ specialities.',
  primary: Color(0xFF4F46E5),
  secondary: Color(0xFF818CF8),
  filters: ['All', 'General', 'Cardiology', 'Pediatrics', 'Orthopedics'],
  actionLabel: 'Book visit',
  entries: [
    CatalogEntry(
      title: 'Dr. Ananya Sharma',
      subtitle: 'Cardiologist - 12 years experience',
      icon: Icons.favorite_rounded,
      price: 'Rs. 499',
      badge: 'Top rated',
      tags: ['Cardiology', 'English', 'Hindi'],
      rating: 4.9,
      specialization: 'Cardiology',
      qualification: 'MBBS, MD (Cardiology)',
      experience: '12 years experience',
      availableSlots: ['09:00 AM', '10:30 AM', '12:00 PM', '03:30 PM'],
    ),
    CatalogEntry(
      title: 'Dr. Rohan Mehta',
      subtitle: 'General Physician - 8 years experience',
      icon: Icons.medical_services_rounded,
      price: 'Rs. 299',
      badge: 'Available today',
      tags: ['General', 'English', 'Bengali'],
      rating: 4.8,
      specialization: 'General',
      qualification: 'MBBS, MD (General Medicine)',
      experience: '8 years experience',
      availableSlots: ['09:30 AM', '11:00 AM', '02:00 PM', '05:00 PM'],
    ),
    CatalogEntry(
      title: 'Dr. Priya Nair',
      subtitle: 'Pediatrician - 10 years experience',
      icon: Icons.child_care_rounded,
      price: 'Rs. 399',
      badge: 'Child specialist',
      tags: ['Pediatrics', 'English', 'Malayalam'],
      rating: 4.9,
      specialization: 'Pediatrics',
      qualification: 'MBBS, DCH, MD (Pediatrics)',
      experience: '10 years experience',
      availableSlots: ['10:00 AM', '11:30 AM', '04:00 PM', '06:00 PM'],
    ),
    CatalogEntry(
      title: 'Dr. Arjun Das',
      subtitle: 'Orthopedic Surgeon - 15 years experience',
      icon: Icons.accessibility_new_rounded,
      price: 'Rs. 599',
      badge: 'Senior consultant',
      tags: ['Orthopedics', 'English', 'Hindi'],
      rating: 4.7,
      specialization: 'Orthopedics',
      qualification: 'MBBS, MS (Orthopedics)',
      experience: '15 years experience',
      availableSlots: ['09:00 AM', '01:00 PM', '03:00 PM', '04:30 PM'],
    ),
  ],
);

const hospitalCatalog = ServiceCatalogConfig(
  type: ServiceType.hospitals,
  title: 'Hospitals',
  tagline: 'Find the right care nearby',
  description:
      'Compare distance, available beds and hospital type before you head out.',
  primary: Color(0xFF0EA5E9),
  secondary: Color(0xFF38BDF8),
  filters: ['All', 'Private', 'Government', '24x7'],
  actionLabel: 'Book bed',
  entries: [
    CatalogEntry(
      title: 'CityCare Multispeciality',
      subtitle: '2.4 km away - 120 beds',
      icon: Icons.local_hospital_rounded,
      price: 'Est. Rs. 2,500',
      badge: '28 beds free',
      tags: ['Private', '24x7', 'ICU'],
      rating: 4.8,
      distanceKm: 2.4,
      address: '12 Park Street, Salt Lake, Kolkata',
      contactNumber: '+91 33 4000 1122',
      facilities: ['ICU', 'Emergency', 'Pharmacy', 'Diagnostics', '24x7'],
      associatedDoctors: ['Dr. Ananya Sharma', 'Dr. Rohan Mehta'],
    ),
    CatalogEntry(
      title: 'LifeLine Government Hospital',
      subtitle: '3.8 km away - 240 beds',
      icon: Icons.account_balance_rounded,
      price: 'Est. Rs. 800',
      badge: '64 beds free',
      tags: ['Government', 'Emergency', 'Blood bank'],
      rating: 4.5,
      distanceKm: 3.8,
      address: 'NH-12, Sector 3, Bidhannagar, Kolkata',
      contactNumber: '+91 33 2355 2200',
      facilities: ['Emergency', 'Blood bank', 'General ward', 'Trauma'],
      associatedDoctors: ['Dr. Rohan Mehta', 'Dr. Arjun Das'],
    ),
    CatalogEntry(
      title: 'Nova Children Hospital',
      subtitle: '5.1 km away - 80 beds',
      icon: Icons.child_friendly_rounded,
      price: 'Est. Rs. 2,200',
      badge: '12 beds free',
      tags: ['Private', 'Pediatric ICU'],
      rating: 4.7,
      distanceKm: 5.1,
      address: '8 Lake View Road, New Town, Kolkata',
      contactNumber: '+91 33 4088 9090',
      facilities: ['Pediatric ICU', 'NICU', 'Vaccination', 'Pharmacy'],
      associatedDoctors: ['Dr. Priya Nair'],
    ),
    CatalogEntry(
      title: 'Metro Emergency Care',
      subtitle: '1.2 km away - 60 beds',
      icon: Icons.emergency_rounded,
      price: 'Est. Rs. 1,900',
      badge: 'Fast admission',
      tags: ['Private', '24x7', 'Trauma'],
      rating: 4.6,
      distanceKm: 1.2,
      address: '45 EM Bypass, Kolkata',
      contactNumber: '+91 33 2299 4455',
      facilities: ['24x7', 'Trauma', 'ICU', 'Ambulance'],
      associatedDoctors: ['Dr. Arjun Das', 'Dr. Ananya Sharma'],
    ),
  ],
);

const pharmacyCatalog = ServiceCatalogConfig(
  type: ServiceType.pharmacy,
  title: 'Pharmacy',
  tagline: 'Medicines at your doorstep',
  description:
      'Order everyday medicines, wellness essentials and home health devices with express delivery.',
  primary: Color(0xFF14B8A6),
  secondary: Color(0xFF5EEAD4),
  filters: ['All', 'Fever', 'Vitamins', 'Devices', 'Baby care'],
  actionLabel: 'Order now',
  entries: [
    CatalogEntry(
      title: 'Paracetamol 650 mg',
      subtitle: 'Fever & pain relief - strip of 15',
      icon: Icons.medication_rounded,
      price: 'Rs. 35',
      badge: 'In stock',
      tags: ['Fever', 'Pain relief'],
      rating: 4.8,
      medicineInfo: 'Used for fever and mild pain relief. Take as directed by a physician.',
      inStock: true,
      requiresPrescription: false,
      unitLabel: 'strip',
    ),
    CatalogEntry(
      title: 'Vitamin D3 60K',
      subtitle: 'Bone health - pack of 4 capsules',
      icon: Icons.wb_sunny_rounded,
      price: 'Rs. 120',
      badge: 'Best seller',
      tags: ['Vitamins', 'Bone health'],
      rating: 4.9,
      medicineInfo: 'Supports bone health and vitamin D levels. Use as advised.',
      inStock: true,
      requiresPrescription: false,
      unitLabel: 'pack',
    ),
    CatalogEntry(
      title: 'Digital BP Monitor',
      subtitle: 'Fully automatic upper arm monitor',
      icon: Icons.monitor_heart_rounded,
      price: 'Rs. 1,299',
      badge: '2 yr warranty',
      tags: ['Devices', 'Home monitoring'],
      rating: 4.7,
      medicineInfo: 'Automatic BP monitor for home use with memory and cuff.',
      inStock: true,
      requiresPrescription: false,
      unitLabel: 'device',
    ),
    CatalogEntry(
      title: 'Amoxicillin 500 mg',
      subtitle: 'Antibiotic capsule - strip of 10',
      icon: Icons.medication_liquid_rounded,
      price: 'Rs. 95',
      badge: 'Rx required',
      tags: ['Fever', 'Infection'],
      rating: 4.6,
      medicineInfo: 'Antibiotic. Dispensed only against a valid prescription.',
      inStock: true,
      requiresPrescription: true,
      unitLabel: 'strip',
    ),
    CatalogEntry(
      title: 'Baby Care Kit',
      subtitle: 'Gentle essentials for newborns',
      icon: Icons.child_friendly_rounded,
      price: 'Rs. 349',
      badge: 'Dermat tested',
      tags: ['Baby care', 'Sensitive skin'],
      rating: 4.8,
      medicineInfo: 'Gentle baby essentials for daily care and hygiene.',
      inStock: false,
      requiresPrescription: false,
      unitLabel: 'kit',
    ),
  ],
);

const nurseCatalog = ServiceCatalogConfig(
  type: ServiceType.nurses,
  title: 'Nurses (Aya)',
  tagline: 'Compassionate care at home',
  description:
      'Find experienced ayas and home nurses for elder care, recovery and daily assistance.',
  primary: Color(0xFF8B5CF6),
  secondary: Color(0xFFC4B5FD),
  filters: ['All', 'Elder care', 'Night care', 'Postnatal'],
  actionLabel: 'Request service',
  entries: [
    CatalogEntry(
      title: 'Sunita Devi',
      subtitle: 'Senior Aya - 8 years experience',
      icon: Icons.volunteer_activism_rounded,
      price: 'Rs. 899 / day',
      badge: 'Verified',
      tags: ['Elder care', 'Post-surgery'],
      rating: 4.9,
      experience: '8 years experience',
      contactNumber: '+91 98765 11001',
      availableSlots: ['07:00 AM', '09:00 AM', '02:00 PM', '07:00 PM'],
      serviceOptions: ['Elder care', 'Post-surgery care', 'Medication support', 'Mobility assistance'],
    ),
    CatalogEntry(
      title: 'Maya Patil',
      subtitle: 'Home Nurse - 5 years experience',
      icon: Icons.health_and_safety_rounded,
      price: 'Rs. 749 / day',
      badge: 'Verified',
      tags: ['Postnatal', 'Elder care'],
      rating: 4.8,
      experience: '5 years experience',
      contactNumber: '+91 98765 11002',
      availableSlots: ['08:00 AM', '10:00 AM', '01:00 PM', '05:00 PM'],
      serviceOptions: ['Postnatal care', 'Newborn support', 'Elder care', 'Vitals monitoring'],
    ),
    CatalogEntry(
      title: 'Rina Das',
      subtitle: 'Care Assistant - 6 years experience',
      icon: Icons.spa_rounded,
      price: 'Rs. 999 / day',
      badge: 'Top rated',
      tags: ['Night care', 'Physiotherapy support'],
      rating: 4.9,
      experience: '6 years experience',
      contactNumber: '+91 98765 11003',
      availableSlots: ['09:00 AM', '12:00 PM', '06:00 PM', '09:00 PM'],
      serviceOptions: ['Night care', 'Physiotherapy support', 'Bathing & hygiene', 'Mobility assistance'],
    ),
    CatalogEntry(
      title: 'Meera Singh',
      subtitle: 'Night Care Specialist - 4 years experience',
      icon: Icons.nightlight_round,
      price: 'Rs. 1,099 / night',
      badge: 'Background verified',
      tags: ['Night care', 'Dementia care'],
      rating: 4.7,
      experience: '4 years experience',
      contactNumber: '+91 98765 11004',
      availableSlots: ['08:00 PM', '09:00 PM', '10:00 PM', '11:00 PM'],
      serviceOptions: ['Night care', 'Dementia care', 'Medication support', 'Patient monitoring'],
    ),
  ],
);

const testCatalog = ServiceCatalogConfig(
  type: ServiceType.tests,
  title: 'Blood Tests',
  tagline: 'Lab quality, from home',
  description:
      'Book diagnostic tests with free home sample collection and secure digital reports.',
  primary: Color(0xFFF43F5E),
  secondary: Color(0xFFFB7185),
  filters: ['All', 'Popular', 'Fasting', 'Home collection'],
  actionLabel: 'Book test',
  entries: [
    CatalogEntry(
      title: 'Full Body Health Checkup',
      subtitle: '68 tests - reports in 24 hours',
      icon: Icons.health_and_safety_rounded,
      price: 'Rs. 1,499',
      badge: 'Most popular',
      tags: ['Popular', 'Fasting', 'Home collection'],
      rating: 4.9,
      availableLabs: ['CityCare Diagnostics', 'Nova Pathology Lab', 'MediCare Labs'],
      homeCollectionAvailable: true,
      medicineInfo: 'Comprehensive health screening with 68 parameters.',
    ),
    CatalogEntry(
      title: 'Diabetes Care Panel',
      subtitle: '12 tests - reports in 12 hours',
      icon: Icons.bloodtype_rounded,
      price: 'Rs. 499',
      badge: 'Save 30%',
      tags: ['Popular', 'Fasting'],
      rating: 4.8,
      availableLabs: ['CityCare Diagnostics', 'MediCare Labs'],
      homeCollectionAvailable: false,
      medicineInfo: 'Glucose and diabetes markers for monitoring and diagnosis support.',
    ),
    CatalogEntry(
      title: 'Thyroid Profile',
      subtitle: '5 tests - reports in 12 hours',
      icon: Icons.science_rounded,
      price: 'Rs. 349',
      badge: 'Home collection',
      tags: ['Home collection'],
      rating: 4.7,
      availableLabs: ['Nova Pathology Lab', 'MediCare Labs'],
      homeCollectionAvailable: true,
      medicineInfo: 'TSH, T3 and T4 profile for thyroid function assessment.',
    ),
    CatalogEntry(
      title: 'Vitamin & Mineral Panel',
      subtitle: '8 tests - reports in 24 hours',
      icon: Icons.wb_sunny_rounded,
      price: 'Rs. 899',
      badge: 'Wellness',
      tags: ['Home collection'],
      rating: 4.8,
      availableLabs: ['CityCare Diagnostics', 'Nova Pathology Lab'],
      homeCollectionAvailable: true,
      medicineInfo: 'Checks key vitamins and minerals including Vitamin D and B12.',
    ),
  ],
);

ServiceCatalogConfig? catalogFor(ServiceType type) {
  switch (type) {
    case ServiceType.doctors:
      return doctorCatalog;
    case ServiceType.hospitals:
      return hospitalCatalog;
    case ServiceType.pharmacy:
      return pharmacyCatalog;
    case ServiceType.nurses:
      return nurseCatalog;
    case ServiceType.tests:
      return testCatalog;
    case ServiceType.ambulance:
      return null;
  }
}

List<Color> serviceGradient(ServiceType type) {
  final item = serviceItems.firstWhere(
    (element) => element.type == type,
    orElse: () => serviceItems.first,
  );
  return [item.primary, item.secondary];
}

const emergencyTips = <String, String>{
  'CPR basics':
      'Place the heel of your hand at the centre of the chest, '
      'push hard and fast at 100-120 compressions per minute until help arrives.',
  'Control bleeding':
      'Apply firm, direct pressure with a clean cloth. '
      'Keep the injured area elevated and do not remove the cloth if it soaks through.',
  'Burns first aid':
      'Cool the burn under running water for 20 minutes. '
      'Cover with a clean, non-stick dressing and avoid ice or home remedies.',
};

const bookingTimeSlots = [
  '09:00 AM',
  '10:30 AM',
  '12:00 PM',
  '02:30 PM',
  '04:00 PM',
  '06:30 PM',
];

Color serviceColor(ServiceType type) => serviceGradient(type).first;

Color softColor(Color color, [double alpha = 0.12]) =>
    color.withValues(alpha: alpha);

const royalGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [AppColors.royal, Color(0xFF2563EB), AppColors.sky],
);

const homeBackgroundGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0xFFE8FFF7), Color(0xFFDDF8EE)],
);

const headerGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFFCFF5E8), Color(0xFFB8F3E5)],
);
