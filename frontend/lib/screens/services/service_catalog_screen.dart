import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_models.dart';
import '../../core/app_state.dart';
import '../../core/app_data.dart';
import '../../core/app_theme.dart';
import '../../models/marketplace_models.dart';
import '../../services/api_service.dart';
import '../../state/marketplace_controller.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/document_helper.dart';
import '../../widgets/payment_widgets.dart';
import '../../widgets/service_icon_badge.dart';
import '../../widgets/nearby_care_map.dart';
import '../../widgets/section_header.dart';
import '../booking_screen.dart';
import '../reports_screen.dart';

class ServiceCatalogScreen extends StatefulWidget {
  const ServiceCatalogScreen({super.key, required this.config});

  final ServiceCatalogConfig config;

  @override
  State<ServiceCatalogScreen> createState() => _ServiceCatalogScreenState();
}

class _ServiceCatalogScreenState extends State<ServiceCatalogScreen> {
  int _selectedFilter = 0;
  final _searchController = TextEditingController();
  bool _marketplaceLoading = false;
  String? _marketplaceError;
  List<ServiceListing> _marketplaceListings = const [];

  String? get _marketplaceType {
    switch (widget.config.type) {
      case ServiceType.doctors:
        return 'doctor';
      case ServiceType.hospitals:
        return 'hospital';
      case ServiceType.pharmacy:
        return 'pharmacy';
      case ServiceType.nurses:
        return 'nurse';
      case ServiceType.tests:
        return 'diagnostic_centre';
      case ServiceType.ambulance:
        return null;
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadMarketplace());
  }

  Future<void> _loadMarketplace() async {
    final type = _marketplaceType;
    if (type == null) return;
    setState(() {
      _marketplaceLoading = true;
      _marketplaceError = null;
    });
    try {
      final controller = MarketplaceScope.of(context);
      await controller.loadMarketplaceListings(type: type);
      if (!mounted) return;
      setState(() => _marketplaceListings = controller.marketplaceListings);
    } catch (e) {
      if (!mounted) return;
      final msg = e is ApiException
          ? e.message
          : e.toString().replaceFirst('Exception: ', '');
      setState(() => _marketplaceError = msg);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) setState(() => _marketplaceLoading = false);
    }
  }

  String _marketplaceOrderType(ServiceType type) {
    switch (type) {
      case ServiceType.doctors:
      case ServiceType.hospitals:
      case ServiceType.nurses:
        return 'appointment';
      case ServiceType.tests:
        return 'diagnostic';
      case ServiceType.pharmacy:
        return 'medicine';
      case ServiceType.ambulance:
        return 'ambulance';
    }
  }

  Future<void> _orderMarketplaceListing(ServiceListing listing) async {
    final app = AppScope.of(context);
    final orderType = _marketplaceOrderType(widget.config.type);
    final isMedicineOrder = orderType == 'medicine';
    final nameController = TextEditingController(text: app.user.name);
    final phoneController = TextEditingController(text: app.user.phone);
    final notesController = TextEditingController();
    PickedDocument? prescriptionFile;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Place order'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  listing.title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Patient name'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: phoneController,
                  decoration: const InputDecoration(labelText: 'Patient phone'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: notesController,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                  ),
                  maxLines: 2,
                ),
                if (isMedicineOrder) ...[
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await pickDocumentFile(ctx);
                        if (picked != null) {
                          setDialogState(() => prescriptionFile = picked);
                        }
                      },
                      icon: const Icon(Icons.upload_file_rounded, size: 18),
                      label: Text(
                        prescriptionFile == null
                            ? 'Attach Prescription (optional)'
                            : prescriptionFile!.fileName,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Confirm'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    final controller = MarketplaceScope.of(context);
    try {
      final created = await controller.placeMarketplaceOrder(
        type: orderType,
        providerId: listing.providerId,
        serviceId: listing.id,
        serviceTitle: listing.title,
        patientName: nameController.text.trim(),
        patientPhone: phoneController.text.trim(),
        amount: listing.price,
        notes: notesController.text.trim(),
      );
      if (prescriptionFile != null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Order placed. Uploading prescription...'),
            ),
          );
        }
        try {
          await controller.uploadOrderPrescription(
            created.id,
            bytes: prescriptionFile!.bytes,
            fileName: prescriptionFile!.fileName,
          );
          if (!mounted) return;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              const SnackBar(
                content: Text('Order placed with prescription attached.'),
              ),
            );
        } catch (e) {
          if (!mounted) return;
          final msg = e is ApiException
              ? e.message
              : e.toString().replaceFirst('Exception: ', '');
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  'Order placed, but prescription upload failed: $msg',
                ),
              ),
            );
        }
        if (mounted) {
          await showSandboxCheckoutSheet(
            context,
            order: created,
            isPostOrder: true,
          );
        }
        return;
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Order placed.')));
      await showSandboxCheckoutSheet(
        context,
        order: created,
        isPostOrder: true,
      );
    } catch (e) {
      if (!mounted) return;
      final msg = e is ApiException
          ? e.message
          : e.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openBooking(
    CatalogEntry entry, {
    String? initialTime,
    String? initialRequirement,
  }) {
    final isTest = widget.config.type == ServiceType.tests;
    Navigator.of(context).push(
      premiumRoute(
        BookingScreen(
          serviceType: widget.config.type,
          title: entry.title,
          subtitle: entry.subtitle,
          price: entry.price,
          actionLabel: widget.config.actionLabel,
          availableSlots: entry.availableSlots.isEmpty
              ? null
              : entry.availableSlots,
          initialTime: initialTime,
          serviceRequirementOptions: entry.serviceOptions,
          initialRequirement: initialRequirement,
          labOptions: isTest ? entry.availableLabs : const [],
          homeCollectionAvailable: isTest
              ? entry.homeCollectionAvailable
              : true,
          providerName: entry.providerName,
          mapQuery: entry.mapQuery.isNotEmpty
              ? entry.mapQuery
              : entry.providerName,
        ),
      ),
    );
  }

  void _openDoctorDetails(CatalogEntry entry) {
    final config = widget.config;
    String? selectedSlot = entry.availableSlots.isNotEmpty
        ? entry.availableSlots.first
        : null;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ServiceIconBadge(
                          type: config.type,
                          size: 52,
                          radius: 16,
                          glow: false,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.title,
                                style: const TextStyle(
                                  color: AppColors.ink,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                entry.specialization ?? entry.subtitle,
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          entry.price,
                          style: TextStyle(
                            color: config.primary,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _DetailLine(
                      label: 'Qualification',
                      value: entry.qualification ?? '-',
                    ),
                    _DetailLine(
                      label: 'Experience',
                      value: entry.experience ?? '-',
                    ),
                    _DetailLine(label: 'Consultation fee', value: entry.price),
                    _DetailLine(
                      label: 'Rating',
                      value: entry.rating > 0
                          ? '${entry.rating.toStringAsFixed(1)} / 5.0'
                          : '-',
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Available appointment slots',
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final slot in entry.availableSlots)
                          ChoiceChip(
                            label: Text(slot),
                            selected: selectedSlot == slot,
                            onSelected: (_) =>
                                setSheetState(() => selectedSlot = slot),
                            selectedColor: config.primary.withValues(
                              alpha: 0.12,
                            ),
                            labelStyle: TextStyle(
                              color: selectedSlot == slot
                                  ? config.primary
                                  : AppColors.mutedNavy,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                            side: BorderSide(
                              color: selectedSlot == slot
                                  ? config.primary
                                  : AppColors.border,
                            ),
                            showCheckmark: false,
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          _openBooking(entry, initialTime: selectedSlot);
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: config.primary,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Book appointment'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openBookingHistory() {
    final isDoctor = widget.config.type == ServiceType.doctors;
    final isHospital = widget.config.type == ServiceType.hospitals;
    final isNurse = widget.config.type == ServiceType.nurses;
    final isTest = widget.config.type == ServiceType.tests;
    Navigator.of(context).push(
      premiumRoute(
        _BookingHistoryScreen(
          serviceType: widget.config.type,
          title: isDoctor
              ? 'Doctor booking history'
              : isHospital
              ? 'Hospital booking history'
              : isNurse
              ? 'Nursing booking status'
              : isTest
              ? 'Test booking history'
              : 'Booking history',
        ),
      ),
    );
  }

  void _openNurseDetails(CatalogEntry entry) {
    final config = widget.config;
    String? selectedSlot = entry.availableSlots.isNotEmpty
        ? entry.availableSlots.first
        : null;
    String? selectedRequirement = entry.serviceOptions.isNotEmpty
        ? entry.serviceOptions.first
        : null;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          return SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ServiceIconBadge(
                        type: config.type,
                        size: 52,
                        radius: 16,
                        glow: false,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.title,
                              style: const TextStyle(
                                color: AppColors.ink,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              entry.subtitle,
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        entry.price,
                        style: TextStyle(
                          color: config.primary,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _DetailLine(
                    label: 'Experience',
                    value: entry.experience ?? '-',
                  ),
                  _DetailLine(
                    label: 'Contact',
                    value: entry.contactNumber ?? 'Available after assignment',
                  ),
                  _DetailLine(
                    label: 'Rating',
                    value: entry.rating > 0
                        ? '${entry.rating.toStringAsFixed(1)} / 5.0'
                        : '-',
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Service requirements',
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in entry.serviceOptions)
                        ChoiceChip(
                          label: Text(s),
                          selected: selectedRequirement == s,
                          onSelected: (_) =>
                              setSheetState(() => selectedRequirement = s),
                          selectedColor: config.primary.withValues(alpha: 0.12),
                          labelStyle: TextStyle(
                            color: selectedRequirement == s
                                ? config.primary
                                : AppColors.mutedNavy,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                          side: BorderSide(
                            color: selectedRequirement == s
                                ? config.primary
                                : AppColors.border,
                          ),
                          showCheckmark: false,
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Available time slots',
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final slot in entry.availableSlots)
                        ChoiceChip(
                          label: Text(slot),
                          selected: selectedSlot == slot,
                          onSelected: (_) =>
                              setSheetState(() => selectedSlot = slot),
                          selectedColor: config.primary.withValues(alpha: 0.12),
                          labelStyle: TextStyle(
                            color: selectedSlot == slot
                                ? config.primary
                                : AppColors.mutedNavy,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                          side: BorderSide(
                            color: selectedSlot == slot
                                ? config.primary
                                : AppColors.border,
                          ),
                          showCheckmark: false,
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: entry.contactNumber == null
                              ? null
                              : () => _callNumber(entry.contactNumber!),
                          icon: const Icon(Icons.call_rounded, size: 16),
                          label: const Text('Contact'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            Navigator.pop(sheetContext);
                            _openBooking(
                              entry,
                              initialTime: selectedSlot,
                              initialRequirement: selectedRequirement,
                            );
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: config.primary,
                          ),
                          child: const Text('Request service'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openTestDetails(CatalogEntry entry) {
    final config = widget.config;
    String? selectedLab = entry.availableLabs.isNotEmpty
        ? entry.availableLabs.first
        : null;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          ServiceIconBadge(
                            type: config.type,
                            size: 52,
                            radius: 16,
                            glow: false,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.title,
                                  style: const TextStyle(
                                    color: AppColors.ink,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  entry.category.isEmpty
                                      ? entry.subtitle
                                      : entry.category,
                                  style: const TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            entry.price,
                            style: TextStyle(
                              color: config.primary,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _DetailLine(label: 'Price', value: entry.price),
                      _DetailLine(label: 'Provider', value: entry.providerName),
                      if (entry.sampleType.isNotEmpty)
                        _DetailLine(
                          label: 'Sample / type',
                          value: entry.sampleType,
                        ),
                      if (entry.reportTime.isNotEmpty)
                        _DetailLine(
                          label: 'Report time',
                          value: entry.reportTime,
                        ),
                      _DetailLine(
                        label: 'Fasting',
                        value: entry.fastingRequired
                            ? 'Fasting required'
                            : 'Not required',
                      ),
                      _DetailLine(
                        label: 'Visit type',
                        value: entry.homeCollectionAvailable
                            ? 'Home collection or centre visit'
                            : 'Centre visit (at diagnostic centre)',
                      ),
                      _DetailLine(
                        label: 'Details',
                        value: entry.medicineInfo ?? entry.subtitle,
                      ),
                      const SizedBox(height: 10),
                      if (entry.availableLabs.isNotEmpty) ...[
                        const Text(
                          'Select laboratory',
                          style: TextStyle(
                            color: AppColors.ink,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final lab in entry.availableLabs)
                              ChoiceChip(
                                label: Text(lab),
                                selected: selectedLab == lab,
                                onSelected: (_) =>
                                    setSheetState(() => selectedLab = lab),
                                selectedColor: config.primary.withValues(
                                  alpha: 0.12,
                                ),
                                labelStyle: TextStyle(
                                  color: selectedLab == lab
                                      ? config.primary
                                      : AppColors.mutedNavy,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                                side: BorderSide(
                                  color: selectedLab == lab
                                      ? config.primary
                                      : AppColors.border,
                                ),
                                showCheckmark: false,
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (!entry.homeCollectionAvailable) ...[
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => openGoogleMaps(
                              entry.mapQuery.isNotEmpty
                                  ? entry.mapQuery
                                  : entry.providerName,
                              context: context,
                            ),
                            icon: const Icon(
                              Icons.directions_outlined,
                              size: 18,
                            ),
                            label: const Text('Get directions'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: config.primary,
                              side: BorderSide(color: config.primary),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () {
                            Navigator.pop(sheetContext);
                            final labs = entry.availableLabs;
                            final orderedLabs = <String>[
                              ?selectedLab,
                              ...labs.where((l) => l != selectedLab),
                            ];
                            Navigator.of(context).push(
                              premiumRoute(
                                BookingScreen(
                                  serviceType: widget.config.type,
                                  title: entry.title,
                                  subtitle: entry.subtitle,
                                  price: entry.price,
                                  actionLabel: widget.config.actionLabel,
                                  labOptions: orderedLabs,
                                  homeCollectionAvailable:
                                      entry.homeCollectionAvailable,
                                  providerName: entry.providerName,
                                  mapQuery: entry.mapQuery.isNotEmpty
                                      ? entry.mapQuery
                                      : entry.providerName,
                                ),
                              ),
                            );
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: config.primary,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text('Book test'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openMap(String address) async {
    final uri = Uri.https('www.openstreetmap.org', '/search', {
      'query': address,
    });
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _callNumber(String number) async {
    final uri = Uri(scheme: 'tel', path: number.replaceAll(' ', ''));
    await launchUrl(uri);
  }

  void _openHospitalDetails(CatalogEntry entry) {
    final config = widget.config;
    final doctors = entry.associatedDoctors
        .map(
          (name) => doctorCatalog.entries
              .where((d) => d.title == name)
              .cast<CatalogEntry?>()
              .firstWhere((e) => e != null, orElse: () => null),
        )
        .whereType<CatalogEntry>()
        .toList();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ServiceIconBadge(
                      type: config.type,
                      size: 52,
                      radius: 16,
                      glow: false,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.title,
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            entry.subtitle,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _DetailLine(label: 'Address', value: entry.address ?? '-'),
                _DetailLine(
                  label: 'Contact',
                  value: entry.contactNumber ?? '-',
                ),
                _DetailLine(
                  label: 'Distance',
                  value: entry.distanceKm != null
                      ? '${entry.distanceKm!.toStringAsFixed(1)} km away'
                      : '-',
                ),
                _DetailLine(
                  label: 'Rating',
                  value: entry.rating > 0
                      ? '${entry.rating.toStringAsFixed(1)} / 5.0'
                      : '-',
                ),
                const SizedBox(height: 8),
                const Text(
                  'Facilities',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final f in entry.facilities)
                      AppChip(label: f, color: config.primary, dense: true),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: entry.contactNumber == null
                            ? null
                            : () => _callNumber(entry.contactNumber!),
                        icon: const Icon(Icons.call_rounded, size: 16),
                        label: const Text('Call'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: entry.address == null
                            ? null
                            : () => _openMap(entry.address!),
                        icon: const Icon(Icons.map_outlined, size: 16),
                        label: const Text('Map'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'Associated doctors',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                if (doctors.isEmpty)
                  const Text(
                    'Doctor information will be available soon.',
                    style: TextStyle(color: AppColors.muted, fontSize: 11.5),
                  )
                else
                  ...doctors.map(
                    (d) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  d.title,
                                  style: const TextStyle(
                                    color: AppColors.ink,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${d.specialization ?? ''} • ${d.price}',
                                  style: const TextStyle(
                                    color: AppColors.mutedNavy,
                                    fontSize: 10.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.pop(sheetContext);
                              _openBooking(
                                d,
                                initialTime: d.availableSlots.isNotEmpty
                                    ? d.availableSlots.first
                                    : null,
                              );
                            },
                            child: const Text('Book'),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      _openBooking(entry);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: config.primary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('Request appointment'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final config = widget.config;
    final isDoctor = config.type == ServiceType.doctors;
    final isHospital = config.type == ServiceType.hospitals;
    final isPharmacy = config.type == ServiceType.pharmacy;
    final isNurse = config.type == ServiceType.nurses;
    final isTest = config.type == ServiceType.tests;
    final selectedLabel = config.filters[_selectedFilter];
    final query = _searchController.text.trim().toLowerCase();
    final entries = config.entries.where((entry) {
      final matchesFilter =
          selectedLabel == 'All' ||
          entry.tags.contains(selectedLabel) ||
          entry.specialization == selectedLabel ||
          entry.category == selectedLabel;
      final haystack =
          '${entry.title} ${entry.subtitle} ${entry.specialization ?? ''} ${entry.qualification ?? ''} ${entry.address ?? ''} ${entry.facilities.join(' ')} ${entry.associatedDoctors.join(' ')} ${entry.medicineInfo ?? ''} ${entry.serviceOptions.join(' ')} ${entry.availableLabs.join(' ')} ${entry.tags.join(' ')} ${entry.category} ${entry.sampleType} ${entry.reportTime} ${entry.providerName} ${entry.fastingRequired ? 'fasting required' : ''}'
              .toLowerCase();
      final matchesQuery = query.isEmpty || haystack.contains(query);
      return matchesFilter && matchesQuery;
    }).toList();
    if (isHospital) {
      entries.sort(
        (a, b) => (a.distanceKm ?? 999).compareTo(b.distanceKm ?? 999),
      );
    }
    final filteredLiveListings = isPharmacy
        ? _marketplaceListings.where((listing) {
            final meta = listing.metadata;
            final tags = <String>[
              if (meta['category'] != null) meta['category'].toString(),
              if (meta['tag'] != null) meta['tag'].toString(),
              if (meta['tags'] is List)
                ...(meta['tags'] as List).map((e) => e.toString()),
            ];
            final haystack =
                '${listing.title} ${listing.description} ${meta['subtitle'] ?? ''} ${meta['medicineInfo'] ?? ''} ${meta['details'] ?? ''} ${meta['usage'] ?? ''} ${tags.join(' ')}'
                    .toLowerCase();
            final filterLower = selectedLabel.toLowerCase();
            final matchesFilter =
                selectedLabel == 'All' ||
                tags.any((t) => t.toLowerCase() == filterLower) ||
                haystack.contains(filterLower);
            final matchesQuery = query.isEmpty || haystack.contains(query);
            return matchesFilter && matchesQuery;
          }).toList()
        : _marketplaceListings;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 34),
          children: [
            _CatalogHeader(config: config),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHeader(
                    title: isDoctor
                        ? 'Find doctors'
                        : isHospital
                        ? 'Nearby hospitals'
                        : isPharmacy
                        ? 'Find medicines'
                        : isNurse
                        ? 'Find nursing professionals'
                        : isTest
                        ? 'Find medical tests'
                        : 'Available care',
                    subtitle: isDoctor
                        ? 'Search, compare and book specialists'
                        : isHospital
                        ? 'Sorted by nearest distance'
                        : isPharmacy
                        ? 'Search medicines and place orders'
                        : isNurse
                        ? 'Request home nursing care and track status'
                        : isTest
                        ? 'Search, compare and book diagnostic tests'
                        : 'Verified providers near you',
                    actionLabel: (isDoctor || isHospital || isNurse || isTest)
                        ? 'History'
                        : null,
                    onAction: (isDoctor || isHospital || isNurse || isTest)
                        ? _openBookingHistory
                        : null,
                  ),
                  if (isTest) ...[
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          premiumRoute(const ReportsScreen(initialFilter: 1)),
                        ),
                        icon: const Icon(Icons.description_outlined, size: 16),
                        label: const Text('View completed test reports'),
                      ),
                    ),
                  ],
                  if (isDoctor ||
                      isHospital ||
                      isPharmacy ||
                      isNurse ||
                      isTest) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: isDoctor
                            ? 'Search doctors or specialization'
                            : isHospital
                            ? 'Search hospitals, facilities, doctors'
                            : isPharmacy
                            ? 'Search medicines or health needs'
                            : isNurse
                            ? 'Search nurses or care needs'
                            : 'Search CBC, X-Ray, ECG, Full Body...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: query.isEmpty
                            ? null
                            : IconButton(
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {});
                                },
                                icon: const Icon(Icons.close_rounded),
                              ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: config.filters.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        return FilterPill(
                          label: config.filters[index],
                          selected: index == _selectedFilter,
                          activeColor: config.primary,
                          onTap: () => setState(() => _selectedFilter = index),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_marketplaceType != null) ...[
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Live marketplace listings',
                            style: TextStyle(
                              color: AppColors.ink,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: _marketplaceLoading
                              ? null
                              : _loadMarketplace,
                          icon: const Icon(Icons.refresh_rounded),
                        ),
                      ],
                    ),
                    if (_marketplaceLoading)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: LinearProgressIndicator(),
                      ),
                    if (_marketplaceError != null)
                      isPharmacy
                          ? Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(22),
                                boxShadow: AppShadows.card,
                              ),
                              child: Column(
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    color: Colors.red,
                                    size: 28,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _marketplaceError!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.red,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  FilledButton.icon(
                                    onPressed: _marketplaceLoading
                                        ? null
                                        : _loadMarketplace,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: config.primary,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.refresh_rounded,
                                      size: 17,
                                    ),
                                    label: const Text('Retry'),
                                  ),
                                ],
                              ),
                            )
                          : Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(
                                _marketplaceError!,
                                style: const TextStyle(color: Colors.red),
                              ),
                            ),
                    if (!_marketplaceLoading &&
                        _marketplaceError == null &&
                        _marketplaceListings.isEmpty)
                      isPharmacy
                          ? _EmptyPharmacyState(
                              color: config.primary,
                              loading: _marketplaceLoading,
                              onRetry: _loadMarketplace,
                            )
                          : const Card(
                              child: Padding(
                                padding: EdgeInsets.all(16),
                                child: Text('No live listings available yet.'),
                              ),
                            ),
                    if (isPharmacy) ...[
                      if (!_marketplaceLoading &&
                          _marketplaceError == null &&
                          _marketplaceListings.isNotEmpty &&
                          filteredLiveListings.isEmpty)
                        _EmptyFilter(
                          color: config.primary,
                          label: query.isNotEmpty ? query : selectedLabel,
                        )
                      else
                        for (final listing in filteredLiveListings)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _PharmacyListingCard(
                              listing: listing,
                              primaryColor: config.primary,
                              onOrder: () => _orderMarketplaceListing(listing),
                            ),
                          ),
                    ] else ...[
                      for (final listing in _marketplaceListings)
                        Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            title: Text(listing.title),
                            subtitle: Text(
                              '${listing.description}\n${listing.price}',
                            ),
                            isThreeLine: true,
                            trailing: FilledButton(
                              onPressed: () =>
                                  _orderMarketplaceListing(listing),
                              child: const Text('Order'),
                            ),
                          ),
                        ),
                      const SizedBox(height: 10),
                      const Divider(),
                      const SizedBox(height: 10),
                      const Text(
                        'Sample local catalog (demo)',
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                  if (!isPharmacy) ...[
                    if (entries.isEmpty)
                      _EmptyFilter(color: config.primary, label: selectedLabel)
                    else
                      ...entries.map(
                        (entry) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _CatalogCard(
                            entry: entry,
                            config: config,
                            onBook: () => isDoctor
                                ? _openDoctorDetails(entry)
                                : isHospital
                                ? _openHospitalDetails(entry)
                                : isNurse
                                ? _openNurseDetails(entry)
                                : isTest
                                ? _openTestDetails(entry)
                                : _openBooking(entry),
                            onSecondary: isHospital
                                ? () => _openBooking(entry)
                                : null,
                          ),
                        ),
                      ),
                  ],
                  const SizedBox(height: 8),
                  _SupportCard(color: config.primary),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CatalogHeader extends StatelessWidget {
  const _CatalogHeader({required this.config});

  final ServiceCatalogConfig config;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [config.primary, config.secondary],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: config.primary.withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -32,
            top: -38,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Material(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      borderRadius: BorderRadius.circular(12),
                      child: const SizedBox(
                        width: 38,
                        height: 38,
                        child: Icon(
                          Icons.arrow_back_rounded,
                          color: Colors.white,
                          size: 19,
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.verified_rounded,
                          color: Colors.white,
                          size: 12,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Verified',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (config.type == ServiceType.nurses)
                    const ServiceIconBadge(
                      type: ServiceType.nurses,
                      size: 58,
                      radius: 18,
                    )
                  else
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.15),
                        ),
                      ),
                      child: Center(
                        child: SizedBox(
                          width: 30,
                          height: 30,
                          child: CustomPaint(
                            painter: ServiceIconPainter(type: config.type),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          config.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.7,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          config.tagline,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.78),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                config.description,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.82),
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CatalogCard extends StatelessWidget {
  const _CatalogCard({
    required this.entry,
    required this.config,
    required this.onBook,
    this.onSecondary,
  });

  final CatalogEntry entry;
  final ServiceCatalogConfig config;
  final VoidCallback onBook;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final isDoctor = config.type == ServiceType.doctors;
    final isHospital = config.type == ServiceType.hospitals;
    final isPharmacy = config.type == ServiceType.pharmacy;
    final isNurse = config.type == ServiceType.nurses;
    final isTest = config.type == ServiceType.tests;
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ServiceIconBadge(
                type: config.type,
                size: 50,
                radius: 16,
                glow: false,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isDoctor
                          ? (entry.specialization ?? entry.subtitle)
                          : entry.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w500,
                        height: 1.35,
                      ),
                    ),
                    if (entry.rating > 0) ...[
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: AppColors.warning,
                            size: 13,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            entry.rating.toStringAsFixed(1),
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 86),
                child: Text(
                  entry.price,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: config.primary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
          if (isDoctor) ...[
            const SizedBox(height: 10),
            _InfoRow(
              icon: Icons.school_outlined,
              text: entry.qualification ?? 'Verified qualification',
            ),
            const SizedBox(height: 4),
            _InfoRow(
              icon: Icons.work_history_outlined,
              text: entry.experience ?? 'Experienced specialist',
            ),
            const SizedBox(height: 4),
            _InfoRow(
              icon: Icons.schedule_rounded,
              text: entry.availableSlots.isEmpty
                  ? 'Slots available'
                  : 'Slots: ${entry.availableSlots.take(2).join(', ')}',
            ),
          ],
          if (isHospital) ...[
            const SizedBox(height: 10),
            _InfoRow(
              icon: Icons.location_on_outlined,
              text: entry.address ?? 'Address unavailable',
            ),
            const SizedBox(height: 4),
            _InfoRow(
              icon: Icons.call_outlined,
              text: entry.contactNumber ?? 'Contact unavailable',
            ),
            const SizedBox(height: 4),
            _InfoRow(
              icon: Icons.local_hospital_outlined,
              text: entry.facilities.isEmpty
                  ? 'Facilities info unavailable'
                  : 'Facilities: ${entry.facilities.take(3).join(', ')}',
            ),
            if (entry.associatedDoctors.isNotEmpty) ...[
              const SizedBox(height: 4),
              _InfoRow(
                icon: Icons.medical_services_outlined,
                text: 'Doctors: ${entry.associatedDoctors.take(2).join(', ')}',
              ),
            ],
          ],
          if (isPharmacy) ...[
            const SizedBox(height: 10),
            _InfoRow(
              icon: Icons.info_outline_rounded,
              text: entry.medicineInfo ?? entry.subtitle,
            ),
            const SizedBox(height: 4),
            _InfoRow(
              icon: entry.inStock
                  ? Icons.check_circle_outline
                  : Icons.cancel_outlined,
              text: entry.inStock ? 'Available / In stock' : 'Out of stock',
            ),
            const SizedBox(height: 4),
            _InfoRow(
              icon: Icons.receipt_long_outlined,
              text: entry.requiresPrescription
                  ? 'Prescription required'
                  : 'No prescription required',
            ),
          ],
          if (isNurse) ...[
            const SizedBox(height: 10),
            _InfoRow(
              icon: Icons.work_history_outlined,
              text: entry.experience ?? entry.subtitle,
            ),
            const SizedBox(height: 4),
            _InfoRow(
              icon: Icons.home_repair_service_outlined,
              text: entry.serviceOptions.isEmpty
                  ? 'Home nursing services'
                  : 'Services: ${entry.serviceOptions.take(2).join(', ')}',
            ),
            const SizedBox(height: 4),
            _InfoRow(
              icon: Icons.call_outlined,
              text: entry.contactNumber ?? 'Contact after assignment',
            ),
          ],
          if (isTest) ...[
            const SizedBox(height: 10),
            _InfoRow(
              icon: Icons.science_outlined,
              text: entry.fastingRequired
                  ? '${entry.medicineInfo ?? entry.subtitle} • Fasting required'
                  : (entry.medicineInfo ?? entry.subtitle),
            ),
            const SizedBox(height: 4),
            _InfoRow(
              icon: Icons.schedule_rounded,
              text: entry.reportTime.isEmpty
                  ? 'Report time available at booking'
                  : entry.reportTime,
            ),
            const SizedBox(height: 4),
            _InfoRow(
              icon: Icons.local_hospital_outlined,
              text: entry.providerName,
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color:
                      (entry.homeCollectionAvailable
                              ? AppColors.emerald
                              : AppColors.royal)
                          .withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  entry.homeCollectionAvailable
                      ? 'Home Collection'
                      : 'Centre Visit',
                  style: TextStyle(
                    color: entry.homeCollectionAvailable
                        ? AppColors.emerald
                        : AppColors.royal,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 11),
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: AppChip(
                    label: entry.badge,
                    color: config.primary,
                    icon: Icons.bolt_rounded,
                    dense: true,
                  ),
                ),
              ),
              if (isHospital && onSecondary != null) ...[
                Flexible(
                  child: TextButton(
                    onPressed: onSecondary,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 36),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      config.actionLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: config.primary,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Material(
                  color: config.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(11),
                  child: InkWell(
                    onTap: onBook,
                    borderRadius: BorderRadius.circular(11),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              isDoctor
                                  ? 'View & Book'
                                  : isHospital
                                  ? 'View / Request'
                                  : isPharmacy
                                  ? 'View / Order'
                                  : isNurse
                                  ? 'View / Request'
                                  : isTest
                                  ? 'View / Book'
                                  : config.actionLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: config.primary,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 3),
                          Icon(
                            Icons.arrow_forward_rounded,
                            color: config.primary,
                            size: 12,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PharmacyListingCard extends StatelessWidget {
  const _PharmacyListingCard({
    required this.listing,
    required this.primaryColor,
    required this.onOrder,
  });

  final ServiceListing listing;
  final Color primaryColor;
  final VoidCallback onOrder;

  static String? _firstNonEmpty(List<dynamic> candidates) {
    for (final value in candidates) {
      if (value == null) continue;
      final text = value.toString().trim();
      if (text.isNotEmpty) return text;
    }
    return null;
  }

  static bool? _parseNullableBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) {
      if (value == 1) return true;
      if (value == 0) return false;
    }
    if (value is String) {
      final lower = value.trim().toLowerCase();
      if (lower == 'true' || lower == 'yes' || lower == '1') return true;
      if (lower == 'false' || lower == 'no' || lower == '0') return false;
    }
    return null;
  }

  static double? _parseNullableRating(dynamic value) {
    if (value is num) {
      final r = value.toDouble();
      return r > 0 ? r : null;
    }
    if (value is String) {
      final parsed = double.tryParse(value.trim());
      if (parsed != null && parsed > 0) return parsed;
    }
    return null;
  }

  static String _formatListingPrice(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '—';
    final hasDigits = RegExp(r'\d').hasMatch(trimmed);
    if (!hasDigits) return trimmed;
    final parsed = parseInrAmount(trimmed);
    if (parsed > 0 || RegExp(r'^[\s₹rRs.]*0+(?:\.0+)?\s*$').hasMatch(trimmed)) {
      return formatInr(parsed);
    }
    return trimmed;
  }

  @override
  Widget build(BuildContext context) {
    final meta = listing.metadata;
    final title = _firstNonEmpty([listing.title]) ?? 'Medicine';
    final subtitle = _firstNonEmpty([
          meta['subtitle'],
          meta['packInfo'],
          listing.description,
        ]) ??
        'Pharmacy listing';
    final infoText = _firstNonEmpty([
          meta['medicineInfo'],
          meta['details'],
          meta['usage'],
          listing.description,
        ]) ??
        'Consult a physician or pharmacist before use.';
    final rating = _parseNullableRating(meta['rating']);
    final inStock = _parseNullableBool(meta['inStock']) ?? listing.active;
    final rxRequired = _parseNullableBool(
      meta['requiresPrescription'] ??
          meta['rxRequired'] ??
          meta['prescriptionRequired'],
    );
    final prescriptionText = rxRequired == true
        ? 'Prescription required'
        : rxRequired == false
        ? 'No prescription required'
        : 'Prescription check at checkout';
    final badgeLabel = _firstNonEmpty([meta['badge']]) ??
        (inStock ? 'In stock' : 'Unavailable');
    final priceText = _formatListingPrice(listing.price);

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ServiceIconBadge(
                type: ServiceType.pharmacy,
                size: 50,
                radius: 16,
                glow: false,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w500,
                        height: 1.35,
                      ),
                    ),
                    if (rating != null) ...[
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: AppColors.warning,
                            size: 13,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            rating.toStringAsFixed(1),
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 86),
                child: Text(
                  priceText,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: primaryColor,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _InfoRow(
            icon: Icons.info_outline_rounded,
            text: infoText,
          ),
          const SizedBox(height: 4),
          _InfoRow(
            icon: inStock
                ? Icons.check_circle_outline
                : Icons.cancel_outlined,
            text: inStock ? 'Available / In stock' : 'Currently unavailable',
          ),
          const SizedBox(height: 4),
          _InfoRow(
            icon: Icons.receipt_long_outlined,
            text: prescriptionText,
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: AppChip(
                    label: badgeLabel,
                    color: inStock ? primaryColor : AppColors.muted,
                    icon: Icons.bolt_rounded,
                    dense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Material(
                  color: primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(11),
                  child: InkWell(
                    onTap: onOrder,
                    borderRadius: BorderRadius.circular(11),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              'View / Order',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: primaryColor,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 3),
                          Icon(
                            Icons.arrow_forward_rounded,
                            color: primaryColor,
                            size: 12,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyPharmacyState extends StatelessWidget {
  const _EmptyPharmacyState({
    required this.color,
    required this.loading,
    required this.onRetry,
  });

  final Color color;
  final bool loading;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        children: [
          Icon(
            Icons.local_pharmacy_outlined,
            color: color,
            size: 34,
          ),
          const SizedBox(height: 10),
          const Text(
            'No live medicines available right now',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.ink,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Check back soon or tap Retry to refresh listings.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: loading ? null : onRetry,
            style: FilledButton.styleFrom(
              backgroundColor: color,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.refresh_rounded, size: 17),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

class _SupportCard extends StatelessWidget {
  const _SupportCard({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.softBlue,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(Icons.support_agent_rounded, color: color, size: 21),
          ),
          const SizedBox(width: 11),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Not sure what you need?',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Talk to a care advisor, 24x7',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('A care advisor will call you shortly.'),
                ),
              );
            },
            child: const Text('Call', style: TextStyle(fontSize: 10.5)),
          ),
        ],
      ),
    );
  }
}

class _EmptyFilter extends StatelessWidget {
  const _EmptyFilter({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Icon(Icons.search_off_rounded, color: color, size: 34),
          const SizedBox(height: 10),
          Text(
            'No results for "$label"',
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          const Text(
            'Try another filter to see more options.',
            style: TextStyle(color: AppColors.muted, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 13, color: AppColors.mutedNavy),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.mutedNavy,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    if (value.trim().isEmpty || value.trim() == '-')
      return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingHistoryScreen extends StatelessWidget {
  const _BookingHistoryScreen({required this.serviceType, required this.title});

  final ServiceType serviceType;
  final String title;

  @override
  Widget build(BuildContext context) {
    final appointments = AppScope.of(context).appointments
        .where((a) => a.service == serviceType)
        .toList();
    final isNurse = serviceType == ServiceType.nurses;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: appointments.isEmpty
          ? const Center(
              child: Text(
                'No bookings yet.',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              itemCount: appointments.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final a = appointments[index];
                final nurse = isNurse
                    ? nurseCatalog.entries
                          .where((e) => e.title == a.title)
                          .cast<CatalogEntry?>()
                          .firstWhere((e) => e != null, orElse: () => null)
                    : null;
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: AppShadows.card,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              a.title,
                              style: const TextStyle(
                                color: AppColors.ink,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text(
                            a.status.label,
                            style: TextStyle(
                              color: a.status == AppointmentStatus.upcoming
                                  ? AppColors.emerald
                                  : AppColors.muted,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        a.subtitle,
                        style: const TextStyle(
                          color: AppColors.mutedNavy,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${a.time} • ${a.price}',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (isNurse) ...[
                        const SizedBox(height: 6),
                        Text(
                          a.location,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 10.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: OutlinedButton.icon(
                            onPressed: nurse?.contactNumber == null
                                ? null
                                : () async {
                                    final uri = Uri(
                                      scheme: 'tel',
                                      path: nurse!.contactNumber!.replaceAll(
                                        ' ',
                                        '',
                                      ),
                                    );
                                    await launchUrl(uri);
                                  },
                            icon: const Icon(Icons.call_rounded, size: 15),
                            label: const Text('Contact professional'),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
    );
  }
}
