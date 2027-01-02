import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_data.dart';
import '../../core/app_state.dart';
import '../../core/app_theme.dart';
import '../../models/marketplace_models.dart';
import '../../services/api_service.dart';
import '../../state/marketplace_controller.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/google_maps_embed.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/payment_widgets.dart';
import 'ambulance_request_screen.dart';

enum AmbulanceBookingStage {
  idle,
  requested,
  accepted,
  onTheWay,
  arrived,
  completed,
  cancelled,
}

extension AmbulanceBookingStageInfo on AmbulanceBookingStage {
  String get label {
    switch (this) {
      case AmbulanceBookingStage.idle:
        return 'Ready';
      case AmbulanceBookingStage.requested:
        return 'Waiting for Driver';
      case AmbulanceBookingStage.accepted:
        return 'Request Accepted';
      case AmbulanceBookingStage.onTheWay:
        return 'On the Way';
      case AmbulanceBookingStage.arrived:
        return 'Arrived';
      case AmbulanceBookingStage.completed:
        return 'Completed';
      case AmbulanceBookingStage.cancelled:
        return 'Cancelled';
    }
  }

  String get statusPill {
    switch (this) {
      case AmbulanceBookingStage.idle:
        return 'READY';
      case AmbulanceBookingStage.requested:
        return 'WAITING FOR DRIVER';
      case AmbulanceBookingStage.accepted:
        return 'REQUEST ACCEPTED';
      case AmbulanceBookingStage.onTheWay:
        return 'ON THE WAY';
      case AmbulanceBookingStage.arrived:
        return 'ARRIVED';
      case AmbulanceBookingStage.completed:
        return 'COMPLETED';
      case AmbulanceBookingStage.cancelled:
        return 'CANCELLED';
    }
  }
}

class _ServiceInfo {
  const _ServiceInfo({
    required this.title,
    required this.subtitle,
    required this.phone,
    required this.vehicle,
    required this.stationAddress,
    this.stationLat,
    this.stationLng,
  });

  final String title;
  final String subtitle;
  final String phone;
  final String vehicle;
  final String stationAddress;
  final double? stationLat;
  final double? stationLng;

  String get initials {
    final parts = title.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'A';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }
}

class AmbulanceScreen extends StatefulWidget {
  const AmbulanceScreen({super.key, this.initialOrder});

  final OrderItem? initialOrder;

  @override
  State<AmbulanceScreen> createState() => _AmbulanceScreenState();
}

class _AmbulanceScreenState extends State<AmbulanceScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  Timer? _pollTimer;
  Timer? _resetTimer;
  StreamSubscription<Position>? _positionStream;

  AmbulanceBookingStage _stage = AmbulanceBookingStage.idle;
  OrderItem? _activeOrder;
  ServiceListing? _selectedListing;
  List<ServiceListing> _listings = const [];
  double? _userLat;
  double? _userLng;
  String _pickupAddress = '';
  bool _locating = false;
  bool _sharing = false;
  bool _showCancelledBanner = false;
  bool _pollingInFlight = false;
  bool _requesting = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    _pollTimer?.cancel();
    _resetTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final initial = widget.initialOrder;
    if (initial != null) {
      _setOrder(initial, startPolling: _isTrackableStatus(initial.status));
    }
    unawaited(_initLocationTracking());
    try {
      await _refreshMarketplace();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not refresh ambulance status.')),
      );
    }
  }

  Future<void> _refreshMarketplace() async {
    final c = MarketplaceScope.of(context);
    await c.loadMyOrders();
    if (!mounted) return;
    _syncFromOrders(c.myOrders);
    if (_stage != AmbulanceBookingStage.idle &&
        _stage != AmbulanceBookingStage.cancelled &&
        _stage != AmbulanceBookingStage.completed &&
        _selectedListing == null) {
      await _ensureListingForOrder();
    }
  }

  void _syncFromOrders(List<OrderItem> orders) {
    OrderItem? active;
    for (final o in orders) {
      if (o.type != 'ambulance') continue;
      if (_activeOrder != null && o.id == _activeOrder!.id) {
        active = o;
        break;
      }
    }
    active ??= _pickActiveAmbulanceOrder(orders);
    if (!mounted || active == null) return;
    _setOrder(active, startPolling: _isTrackableStatus(active.status));
  }

  OrderItem? _pickActiveAmbulanceOrder(List<OrderItem> orders) {
    for (final o in orders) {
      if (o.type == 'ambulance' && _isTrackableStatus(o.status)) return o;
    }
    return null;
  }

  bool _isTrackableStatus(String status) {
    return status == 'pending' ||
        status == 'accepted' ||
        status == 'in_progress' ||
        status == 'ready';
  }

  AmbulanceBookingStage _mapOrderStatus(String status) {
    switch (status) {
      case 'pending':
        return AmbulanceBookingStage.requested;
      case 'accepted':
        return AmbulanceBookingStage.accepted;
      case 'in_progress':
        return AmbulanceBookingStage.onTheWay;
      case 'ready':
        return AmbulanceBookingStage.arrived;
      case 'completed':
        return AmbulanceBookingStage.completed;
      case 'cancelled':
      case 'rejected':
        return AmbulanceBookingStage.cancelled;
      default:
        return AmbulanceBookingStage.requested;
    }
  }

  void _setOrder(OrderItem order, {required bool startPolling}) {
    final stage = _mapOrderStatus(order.status);
    final pickup = _pickupFromNotes(order.notes);
    final coords = _coordsFromText(order.notes);
    setState(() {
      _activeOrder = order;
      _stage = stage;
      _showCancelledBanner = stage == AmbulanceBookingStage.cancelled;
      if (pickup.isNotEmpty) _pickupAddress = pickup;
      if (_userLat == null && coords != null) {
        _userLat = coords.$1;
        _userLng = coords.$2;
      }
    });
    if (startPolling && _isTrackableStatus(order.status)) {
      _startPolling();
    } else {
      _stopPolling();
    }
    if (_selectedListing == null || _selectedListing!.id != order.serviceId) {
      _ensureListingForOrder();
    }
  }

  String _pickupFromNotes(String notes) {
    const marker = 'Pickup:';
    final i = notes.indexOf(marker);
    if (i == -1) return '';
    return notes.substring(i + marker.length).trim();
  }

  (double, double)? _coordsFromText(String text) {
    final m = RegExp(r'(-?\d{1,2}\.\d+)\s*,\s*(-?\d{1,3}\.\d+)').firstMatch(text);
    if (m == null) return null;
    final lat = double.tryParse(m.group(1)!);
    final lng = double.tryParse(m.group(2)!);
    if (lat == null || lng == null) return null;
    if (lat.abs() > 90 || lng.abs() > 180) return null;
    return (lat, lng);
  }

  Future<void> _ensureListingForOrder() async {
    final order = _activeOrder;
    if (order == null) return;
    final c = MarketplaceScope.of(context);
    try {
      if (c.marketplaceListings.isEmpty) {
        await c.loadMarketplaceListings(type: 'ambulance_owner');
        if (!mounted) return;
      }
      ServiceListing? match;
      for (final l in c.marketplaceListings) {
        if (l.id == order.serviceId) {
          match = l;
          break;
        }
      }
      if (match == null) {
        for (final l in c.listings) {
          if (l.id == order.serviceId) {
            match = l;
            break;
          }
        }
      }
      if (mounted) {
        setState(() => _selectedListing = match);
      }
    } catch (_) {
      // best-effort; route fallback still works
    }
  }

  Future<bool> _hasLocationPermission({bool requestIfDenied = true}) async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return false;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied && requestIfDenied) {
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
  }

  Future<void> _initLocationTracking() async {
    try {
      final allowed = await _hasLocationPermission(requestIfDenied: false);
      if (!allowed || !mounted) return;
      _startPositionStream();
      if (_userLat == null || _userLng == null) {
        final position = await Geolocator.getCurrentPosition(
          locationSettings:
              const LocationSettings(accuracy: LocationAccuracy.high),
        ).timeout(const Duration(seconds: 10));
        if (!mounted) return;
        setState(() {
          _userLat = position.latitude;
          _userLng = position.longitude;
        });
      }
    } catch (_) {
      // best-effort only; View Route falls back gracefully
    }
  }

  void _startPositionStream() {
    if (_positionStream != null) return;
    _positionStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
      ),
    ).listen(
      (position) {
        if (!mounted) return;
        setState(() {
          _userLat = position.latitude;
          _userLng = position.longitude;
        });
      },
      onError: (_) {
        // best-effort only; manual refresh remains available
      },
    );
  }

  Future<void> _ensureUserLocation({bool force = false}) async {
    if ((!force && _userLat != null && _userLng != null) || _locating) return;
    _locating = true;
    try {
      final allowed = await _hasLocationPermission(requestIfDenied: true);
      if (!allowed) return;
      _startPositionStream();
      final position = await Geolocator.getCurrentPosition(
        locationSettings:
            const LocationSettings(accuracy: LocationAccuracy.high),
      ).timeout(const Duration(seconds: 10));
      if (!mounted) return;
      setState(() {
        _userLat = position.latitude;
        _userLng = position.longitude;
      });
    } catch (_) {
      // best-effort only; View Route falls back gracefully
    } finally {
      _locating = false;
    }
  }

  Future<void> _shareLiveLocation() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      if (_userLat == null || _userLng == null) {
        await _ensureUserLocation(force: true);
      }
      if (!mounted) return;
      final lat = _userLat;
      final lng = _userLng;
      if (lat == null || lng == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not get your live GPS location yet.'),
          ),
        );
        return;
      }
      final message =
          'Emergency! Here is my live location: https://www.google.com/maps?q=${lat.toStringAsFixed(6)},${lng.toStringAsFixed(6)}';
      try {
        await SharePlus.instance.share(ShareParams(text: message));
      } catch (_) {
        await Clipboard.setData(ClipboardData(text: message));
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('Live location link copied! Paste in WhatsApp or SMS.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _pollStatus();
    });
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> _pollStatus() async {
    final orderId = _activeOrder?.id;
    if (orderId == null || !mounted || _pollingInFlight) return;
    _pollingInFlight = true;
    try {
      final c = MarketplaceScope.of(context);
      await c.loadMyOrders();
      if (!mounted) return;
      OrderItem? updated;
      for (final o in c.myOrders) {
        if (o.id == orderId) {
          updated = o;
          break;
        }
      }
      if (updated == null) return;
      _setOrder(updated, startPolling: _isTrackableStatus(updated.status));
      if (!_isTrackableStatus(updated.status)) _stopPolling();
    } catch (_) {
      // keep polling; transient network errors are expected
    } finally {
      _pollingInFlight = false;
    }
  }

  Future<List<ServiceListing>> _fetchAmbulanceListings() async {
    final c = MarketplaceScope.of(context);
    await c.loadMarketplaceListings(type: 'ambulance_owner');
    final list = c.marketplaceListings
        .where((l) => l.active && l.providerType == ProviderType.ambulanceOwner)
        .toList();
    if (mounted) {
      setState(() => _listings = list);
    }
    return list;
  }

  Future<ServiceListing?> _pickListing(List<ServiceListing> listings) async {
    if (listings.isEmpty) return null;
    if (listings.length == 1) return listings.first;
    final chosen = await showModalBottomSheet<ServiceListing>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Select ambulance service',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Verified ambulance providers.',
                  style: TextStyle(color: AppColors.muted, fontSize: 11.5),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: listings.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (ctx, i) {
                      final l = listings[i];
                      final addr = _stationAddressFromMeta(l.metadata);
                      return ListTile(
                        tileColor: AppColors.background,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: const BorderSide(color: AppColors.border),
                        ),
                        title: Text(
                          l.title.isEmpty ? 'Ambulance service' : l.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        subtitle: Text(
                          [
                            if (l.price.isNotEmpty) l.price,
                            if (addr.isNotEmpty) addr,
                            if (l.description.isNotEmpty) l.description,
                          ].join(' • '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => Navigator.of(sheetContext).pop(l),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    return chosen ?? listings.first;
  }

  Future<void> _requestAmbulance() async {
    if (_requesting) return;
    _resetTimer?.cancel();
    _stopPolling();
    setState(() {
      _requesting = true;
      _showCancelledBanner = false;
    });
    await _ensureUserLocation(force: _userLat == null || _userLng == null);
    if (!mounted) return;
    final state = AppScope.of(context);
    final user = state.user;
    final pickupAddress = _pickupAddress.trim().isNotEmpty
        ? _pickupAddress.trim()
        : (user.address.trim().isEmpty
            ? 'Current location'
            : user.address.trim());
    final pickupNote = (_userLat != null && _userLng != null)
        ? '$pickupAddress (${_userLat!.toStringAsFixed(6)}, ${_userLng!.toStringAsFixed(6)})'
        : pickupAddress;

    try {
      final listings = await _fetchAmbulanceListings();
      if (!mounted) return;
      if (listings.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No verified ambulance providers are available right now. Please try again shortly.',
            ),
          ),
        );
        return;
      }
      final selected = await _pickListing(_listings);
      if (!mounted || selected == null) return;

      final created = await MarketplaceScope.of(context).placeMarketplaceOrder(
        type: 'ambulance',
        providerId: selected.providerId,
        serviceId: selected.id,
        serviceTitle: selected.title.isEmpty ? 'Ambulance service' : selected.title,
        patientName: user.name.trim().isEmpty ? 'Patient' : user.name.trim(),
        patientPhone: user.phone.trim().isEmpty ? '0000000000' : user.phone.trim(),
        amount: selected.price,
        notes: 'Pickup: $pickupNote',
      );
      if (!mounted) return;
      setState(() {
        _selectedListing = selected;
        _pickupAddress = pickupAddress;
      });
      _setOrder(created, startPolling: true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ambulance request sent to provider.')),
      );
      await showSandboxCheckoutSheet(
        context,
        order: created,
        isPostOrder: true,
      );
    } catch (error) {
      if (!mounted) return;
      final msg = error is ApiException
          ? error.message
          : error.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) setState(() => _requesting = false);
    }
  }

  Future<void> _cancelAmbulance() async {
    final order = _activeOrder;
    _stopPolling();
    if (order == null) {
      _resetToIdle();
      return;
    }
    try {
      final updated = await MarketplaceScope.of(context).cancelMyOrder(order.id);
      if (!mounted) return;
      _setOrder(updated, startPolling: false);
      setState(() {
        _showCancelledBanner = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking cancelled')),
      );
      _resetTimer?.cancel();
      _resetTimer = Timer(const Duration(seconds: 2), () {
        if (!mounted) return;
        _resetToIdle();
      });
    } catch (error) {
      if (!mounted) return;
      final msg = error is ApiException
          ? error.message
          : error.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      if (_activeOrder != null && _isTrackableStatus(_activeOrder!.status)) {
        _startPolling();
      }
    }
  }

  void _resetToIdle() {
    _stopPolling();
    _resetTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _stage = AmbulanceBookingStage.idle;
      _activeOrder = null;
      _selectedListing = null;
      _showCancelledBanner = false;
      _pickupAddress = '';
    });
  }

  void _openAdvancedRequest() {
    Navigator.of(context).push(premiumRoute(const AmbulanceRequestScreen()));
  }

  void _openRequestStatus() {
    Navigator.of(context).push(premiumRoute(const AmbulanceRequestScreen()));
  }

  Future<void> _callNumber(String number) async {
    if (number.trim().isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Provider phone number is not available.')),
      );
      return;
    }
    final uri = Uri(scheme: 'tel', path: number.replaceAll(' ', ''));
    try {
      final launched =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not start call to $number.')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Calling not supported. Number: $number')),
      );
    }
  }

  Future<void> _openChat(_ServiceInfo info) async {
    final phone = info.phone;
    final controller = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            14,
            20,
            MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.softBlue,
                    child: Text(
                      info.initials,
                      style: const TextStyle(
                        color: AppColors.royal,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Contact ${info.title.split(' ').first}',
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Text(
                          'Reach out to the ambulance provider',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final msg in const [
                    'I am at the entrance',
                    'Please hurry',
                    'Call me on arrival',
                  ])
                    ActionChip(
                      label: Text(msg),
                      onPressed: () {
                        controller.text = msg;
                      },
                      backgroundColor: AppColors.softBlue,
                      side: BorderSide.none,
                      labelStyle: const TextStyle(
                        color: AppColors.royal,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        filled: true,
                        fillColor: AppColors.background,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 48,
                    child: FilledButton(
                      onPressed: () {
                        final text = controller.text.trim();
                        Navigator.of(sheetContext).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              text.isEmpty
                                  ? 'Message ready for ${info.title.split(' ').first}.'
                                  : 'Message to ${info.title.split(' ').first}: "$text"',
                            ),
                          ),
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.royal,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Icon(Icons.send_rounded, size: 18),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () async {
                    if (phone.trim().isEmpty) {
                      ScaffoldMessenger.of(sheetContext).showSnackBar(
                        const SnackBar(
                          content: Text('Provider phone number is not available.'),
                        ),
                      );
                      return;
                    }
                    final smsUri = Uri(
                      scheme: 'sms',
                      path: phone.replaceAll(' ', ''),
                    );
                    try {
                      final launched = await launchUrl(smsUri);
                      if (!launched && sheetContext.mounted && context.mounted) {
                        ScaffoldMessenger.of(sheetContext).showSnackBar(
                          const SnackBar(
                            content: Text('SMS is not available on this device.'),
                          ),
                        );
                      }
                    } catch (_) {
                      if (sheetContext.mounted) {
                        ScaffoldMessenger.of(sheetContext).showSnackBar(
                          const SnackBar(
                            content: Text('SMS is not available on this device.'),
                          ),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.sms_outlined, size: 16),
                  label: const Text('Open SMS instead'),
                ),
              ),
            ],
          ),
        );
      },
    );
    controller.dispose();
  }

  _ServiceInfo _serviceInfo() {
    final listing = _selectedListing;
    final order = _activeOrder;
    final meta = listing?.metadata ?? const <String, dynamic>{};
    final stationAddress = _stationAddressFromMeta(meta);
    final coords = _stationCoordsFromMeta(meta);
    final phone = _metaString(meta, const ['phone', 'contact', 'contactNumber', 'mobile']);
    final vehicle = _metaString(meta, const ['vehicle', 'vehicleNumber', 'vehicleType', 'ambulanceNumber']);
    final title = (order?.serviceTitle.isNotEmpty == true)
        ? order!.serviceTitle
        : (listing?.title.isNotEmpty == true ? listing!.title : 'Ambulance service');
    final subtitle = [
      if (vehicle.isNotEmpty) vehicle,
      if (stationAddress.isNotEmpty) stationAddress,
      if (listing?.description.isNotEmpty == true) listing!.description,
    ].join(' • ');
    return _ServiceInfo(
      title: title,
      subtitle: subtitle.isEmpty ? 'Verified ambulance provider' : subtitle,
      phone: phone,
      vehicle: vehicle,
      stationAddress: stationAddress,
      stationLat: coords?.$1,
      stationLng: coords?.$2,
    );
  }

  static String _metaString(Map<String, dynamic> meta, List<String> keys) {
    for (final key in keys) {
      final v = meta[key];
      if (v == null) continue;
      final s = v.toString().trim();
      if (s.isNotEmpty && s.toLowerCase() != 'null') return s;
    }
    return '';
  }

  static String _stationAddressFromMeta(Map<String, dynamic> meta) {
    return _metaString(meta, const [
      'stationAddress',
      'address',
      'providerAddress',
      'location',
      'baseAddress',
      'pickupAddress',
    ]);
  }

  static (double, double)? _stationCoordsFromMeta(Map<String, dynamic> meta) {
    double? pick(List<String> keys) {
      for (final k in keys) {
        final v = meta[k];
        if (v is num) return v.toDouble();
        if (v is String) {
          final p = double.tryParse(v.trim());
          if (p != null) return p;
        }
      }
      return null;
    }
    final lat = pick(const ['stationLat', 'lat', 'latitude', 'providerLat']);
    final lng = pick(const ['stationLng', 'lng', 'lon', 'longitude', 'providerLng']);
    if (lat == null || lng == null) return null;
    if (lat.abs() > 90 || lng.abs() > 180) return null;
    return (lat, lng);
  }

  String? _buildRouteUrl() {
    final info = _serviceInfo();
    final destLat = _userLat;
    final destLng = _userLng;
    final destAddr = _pickupAddress.trim();

    String? destination;
    if (destLat != null && destLng != null) {
      destination = '${destLat.toStringAsFixed(6)},${destLng.toStringAsFixed(6)}';
    } else if (destAddr.isNotEmpty) {
      destination = destAddr;
    }
    if (destination == null) return null;

    String? origin;
    if (info.stationLat != null && info.stationLng != null) {
      origin = '${info.stationLat!.toStringAsFixed(6)},${info.stationLng!.toStringAsFixed(6)}';
    } else if (info.stationAddress.trim().isNotEmpty) {
      origin = info.stationAddress.trim();
    }

    if (origin == null || origin.isEmpty) {
      final q = Uri.encodeComponent(destination);
      return 'https://www.google.com/maps/search/?api=1&query=$q';
    }

    final o = Uri.encodeComponent(origin);
    final d = Uri.encodeComponent(destination);
    return 'https://www.google.com/maps/dir/?api=1&origin=$o&destination=$d&travelmode=driving';
  }

  Future<void> _openRoute() async {
    final url = _buildRouteUrl();
    if (url == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pickup location is not available yet.')),
      );
      return;
    }
    try {
      final launched = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open route in Maps.')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open route in Maps.')),
      );
    }
  }

  void _showEmergencyNumbers() {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Emergency contacts',
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Direct lines for urgent medical help.',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 16),
              _ContactRow(
                label: 'National ambulance',
                number: '108',
                color: AppColors.danger,
                onTap: () => _callNumber('108'),
              ),
              const SizedBox(height: 10),
              _ContactRow(
                label: 'MediTree emergency desk',
                number: '1800 200 911',
                color: AppColors.royal,
                onTap: () => _callNumber('1800 200 911'),
              ),
              const SizedBox(height: 10),
              _ContactRow(
                label: 'Police',
                number: '100',
                color: AppColors.purple,
                onTap: () => _callNumber('100'),
              ),
              const SizedBox(height: 16),
              GradientButton(
                label: 'Close',
                height: 48,
                onPressed: () => Navigator.of(sheetContext).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
  String _statusMessageFor(OrderItem? order) {
    switch (_stage) {
      case AmbulanceBookingStage.requested:
        return 'Waiting for a verified ambulance provider to accept your request.';
      case AmbulanceBookingStage.accepted:
        return 'Provider accepted your request. Ambulance is getting ready.';
      case AmbulanceBookingStage.onTheWay:
        return 'Ambulance is on the way to your pickup location.';
      case AmbulanceBookingStage.arrived:
        return 'Ambulance has arrived at the pickup location.';
      case AmbulanceBookingStage.completed:
        return 'Ambulance trip completed.';
      case AmbulanceBookingStage.cancelled:
        return order?.status == 'rejected'
            ? 'Request was rejected by provider. You can request another ambulance.'
            : 'Booking was cancelled.';
      case AmbulanceBookingStage.idle:
        return 'Request an ambulance to see live status here.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = _activeOrder;
    final showServiceCard = order != null &&
        _stage != AmbulanceBookingStage.idle &&
        _stage != AmbulanceBookingStage.cancelled;
    final isActiveRequest = _stage == AmbulanceBookingStage.requested ||
        _stage == AmbulanceBookingStage.accepted ||
        _stage == AmbulanceBookingStage.onTheWay ||
        _stage == AmbulanceBookingStage.arrived;
    final info = _serviceInfo();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 34),
          children: [
            _AmbulanceHeader(onBack: () => Navigator.of(context).pop()),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _LiveMapCard(
                    pulse: _pulseController,
                    stage: _stage,
                    pickupAddress: _pickupAddress.isNotEmpty
                        ? _pickupAddress
                        : _pickupFromNotes(order?.notes ?? ''),
                    statusMessage: _statusMessageFor(order),
                    latitude: _userLat,
                    longitude: _userLng,
                    onShareLocation: _sharing ? null : _shareLiveLocation,
                    sharing: _sharing,
                  ),
                  const SizedBox(height: 14),
                  if (_stage == AmbulanceBookingStage.requested)
                    const _FindingAmbulanceBanner(),
                  if (_showCancelledBanner &&
                      _stage == AmbulanceBookingStage.cancelled)
                    const _CancelledBanner(),
                  if (showServiceCard) ...[
                    _DriverDetailsCard(
                      info: info,
                      stage: _stage,
                      order: order,
                      onCall: info.phone.isEmpty ? null : () => _callNumber(info.phone),
                      onChat: info.phone.isEmpty ? null : () => _openChat(info),
                      onViewRoute: _openRoute,
                    ),
                  ],
                  const SizedBox(height: 10),
                  if (_stage == AmbulanceBookingStage.completed) ...[
                    GradientButton(
                      label: 'Request ambulance again',
                      icon: Icons.emergency_rounded,
                      colors: const [Color(0xFFDC2626), Color(0xFFEF4444)],
                      onPressed: _resetToIdle,
                    ),
                  ] else if (isActiveRequest) ...[
                    GradientButton(
                      label: 'Cancel ambulance',
                      icon: Icons.close_rounded,
                      colors: const [Color(0xFFDC2626), Color(0xFFEF4444)],
                      onPressed: _cancelAmbulance,
                    ),
                  ] else ...[
                    GradientButton(
                      label: _requesting ? 'Requesting...' : 'Request ambulance now',
                      icon: Icons.emergency_rounded,
                      colors: const [Color(0xFFDC2626), Color(0xFFEF4444)],
                      onPressed: _requesting ? () {} : _requestAmbulance,
                    ),
                  ],
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: order == null && _stage == AmbulanceBookingStage.idle
                          ? null
                          : _openRequestStatus,
                      icon: const Icon(Icons.local_shipping_outlined, size: 18),
                      label: Text(
                        order == null && _stage == AmbulanceBookingStage.idle
                            ? 'No active ambulance request'
                            : 'Track status • ${_stage.label}',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.royal,
                        side: const BorderSide(color: AppColors.royal),
                        backgroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: OutlinedButton.icon(
                            onPressed: _showEmergencyNumbers,
                            icon: const Icon(Icons.call_rounded, size: 18),
                            label: const Text('Emergency contact'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.ink,
                              side: const BorderSide(color: AppColors.border),
                              backgroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: OutlinedButton.icon(
                            onPressed: _openAdvancedRequest,
                            icon: const Icon(Icons.edit_location_alt_outlined,
                                size: 18),
                            label: const Text('Advanced request'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.ink,
                              side: const BorderSide(color: AppColors.border),
                              backgroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Emergency knowledge',
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.35,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Simple steps that can save a life before help arrives.',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...emergencyTips.entries.map(
                    (tip) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _TipCard(title: tip.key, description: tip.value),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FindingAmbulanceBanner extends StatelessWidget {
  const _FindingAmbulanceBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        children: [
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFD97706)),
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Finding nearby ambulance...',
                  style: TextStyle(
                    color: Color(0xFF92400E),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Connecting you to the nearest available driver.',
                  style: TextStyle(
                    color: Color(0xFFB45309),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CancelledBanner extends StatelessWidget {
  const _CancelledBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline_rounded, color: AppColors.danger, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Booking cancelled. You can request a new ambulance anytime.',
              style: TextStyle(
                color: Color(0xFF991B1B),
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DriverDetailsCard extends StatelessWidget {
  const _DriverDetailsCard({
    required this.info,
    required this.stage,
    required this.order,
    required this.onViewRoute,
    this.onCall,
    this.onChat,
  });

  final _ServiceInfo info;
  final AmbulanceBookingStage stage;
  final OrderItem order;
  final VoidCallback onViewRoute;
  final VoidCallback? onCall;
  final VoidCallback? onChat;

  @override
  Widget build(BuildContext context) {
    final statusText = switch (stage) {
      AmbulanceBookingStage.requested => 'Waiting for provider to accept',
      AmbulanceBookingStage.accepted => 'Provider accepted your request',
      AmbulanceBookingStage.onTheWay => 'Ambulance is on the way',
      AmbulanceBookingStage.arrived => 'Ambulance has arrived',
      AmbulanceBookingStage.completed => 'Trip completed',
      AmbulanceBookingStage.cancelled => 'Request cancelled',
      AmbulanceBookingStage.idle => 'Ready',
    };
    final detailText = info.stationAddress.isNotEmpty
        ? info.stationAddress
        : (info.subtitle.isNotEmpty ? info.subtitle : 'Live status from provider');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: const Color(0xFFE2E8F0),
                    child: Text(
                      info.initials,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Positioned(
                    right: -4,
                    bottom: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.12),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified_rounded,
                            color: Color(0xFF16A34A),
                            size: 12,
                          ),
                          SizedBox(width: 2),
                          Text(
                            'LIVE',
                            style: TextStyle(
                              color: AppColors.ink,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      info.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        info.vehicle.isNotEmpty ? info.vehicle : (order.amount.isNotEmpty ? 'Fare: ${order.amount}' : 'Ambulance'),
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      info.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _CircleAction(
                    icon: Icons.call_rounded,
                    label: 'Call',
                    color: onCall == null ? AppColors.subtle : const Color(0xFF16A34A),
                    bg: onCall == null ? AppColors.background : const Color(0xFFECFDF5),
                    onTap: onCall ?? () {},
                  ),
                  const SizedBox(width: 10),
                  _CircleAction(
                    icon: Icons.chat_bubble_rounded,
                    label: 'Chat',
                    color: onChat == null ? AppColors.subtle : AppColors.royal,
                    bg: onChat == null ? AppColors.background : AppColors.softBlue,
                    onTap: onChat ?? () {},
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFDBEAFE)),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.airport_shuttle_rounded,
                    color: AppColors.royal,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        statusText,
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        detailText,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: onViewRoute,
                  icon: const Icon(Icons.near_me_outlined, size: 15),
                  label: const Text('View Route'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.royal,
                    side: const BorderSide(color: AppColors.royal),
                    backgroundColor: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    minimumSize: const Size(0, 38),
                    textStyle: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _BookingStepper(stage: stage),
        ],
      ),
    );
  }
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.bg,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color bg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        child: Column(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: bg,
                shape: BoxShape.circle,
                border: Border.all(color: color.withValues(alpha: 0.18)),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookingStepper extends StatelessWidget {
  const _BookingStepper({required this.stage});

  final AmbulanceBookingStage stage;

  int get _activeIndex {
    switch (stage) {
      case AmbulanceBookingStage.idle:
      case AmbulanceBookingStage.requested:
      case AmbulanceBookingStage.cancelled:
        return -1;
      case AmbulanceBookingStage.accepted:
        return 0;
      case AmbulanceBookingStage.onTheWay:
        return 1;
      case AmbulanceBookingStage.arrived:
      case AmbulanceBookingStage.completed:
        return 2;
    }
  }

  bool _isCompleted(int index) {
    if (stage == AmbulanceBookingStage.arrived || stage == AmbulanceBookingStage.completed) return true;
    if (stage == AmbulanceBookingStage.onTheWay) return index == 0;
    return false;
  }

  bool _isActive(int index) {
    if (stage == AmbulanceBookingStage.arrived) return false;
    return index == _activeIndex;
  }

  @override
  Widget build(BuildContext context) {
    const labels = ['Request\nAccepted', 'On the\nWay', 'Arrived'];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(labels.length * 2 - 1, (i) {
        if (i.isOdd) {
          final leftIndex = i ~/ 2;
          final fill = _isCompleted(leftIndex) || _isCompleted(leftIndex + 1) || _activeIndex > leftIndex;
          final color = fill ? const Color(0xFF22C55E) : const Color(0xFFE2E8F0);
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 13),
              child: Container(height: 3, color: color),
            ),
          );
        }
        final index = i ~/ 2;
        final completed = _isCompleted(index);
        final active = _isActive(index);
        final color = completed
            ? const Color(0xFF22C55E)
            : active
                ? AppColors.royal
                : const Color(0xFFCBD5E1);
        final bg = completed
            ? const Color(0xFF22C55E)
            : active
                ? AppColors.royal
                : Colors.white;
        return SizedBox(
          width: 74,
          child: Column(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: bg,
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 2),
                ),
                child: Icon(
                  completed ? Icons.check_rounded : Icons.circle,
                  size: completed ? 16 : 8,
                  color: completed || active ? Colors.white : const Color(0xFFCBD5E1),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                labels[index],
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: completed
                      ? const Color(0xFF16A34A)
                      : active
                          ? AppColors.royal
                          : AppColors.subtle,
                  fontSize: 9.5,
                  fontWeight: active || completed ? FontWeight.w700 : FontWeight.w500,
                  height: 1.25,
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

class _AmbulanceHeader extends StatelessWidget {
  const _AmbulanceHeader({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0B2A6B), Color(0xFF1D4ED8), Color(0xFFEF4444)],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.royal.withValues(alpha: 0.3),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            top: -40,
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
                      onTap: onBack,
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
                        _LiveDot(),
                        SizedBox(width: 5),
                        Text(
                          'LIVE 24x7',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Text(
                'Emergency\nambulance',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  height: 1.08,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.9,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Advanced life-support ambulances, dispatched in minutes.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              const Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _HeaderStat(icon: Icons.timer_rounded, label: 'Avg. 8 min'),
                  _HeaderStat(
                    icon: Icons.airport_shuttle_rounded,
                    label: '3 nearby',
                  ),
                  _HeaderStat(
                    icon: Icons.medical_services_rounded,
                    label: 'ALS equipped',
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  const _HeaderStat({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 12),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 8.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveDot extends StatelessWidget {
  const _LiveDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 6,
      height: 6,
      decoration: const BoxDecoration(
        color: Color(0xFF4ADE80),
        shape: BoxShape.circle,
      ),
    );
  }
}

class _LiveMapCard extends StatelessWidget {
  const _LiveMapCard({
    required this.pulse,
    required this.stage,
    required this.pickupAddress,
    required this.statusMessage,
    this.latitude,
    this.longitude,
    this.onShareLocation,
    this.sharing = false,
  });

  final AnimationController pulse;
  final AmbulanceBookingStage stage;
  final String pickupAddress;
  final String statusMessage;
  final double? latitude;
  final double? longitude;
  final VoidCallback? onShareLocation;
  final bool sharing;

  @override
  Widget build(BuildContext context) {
    final statusLabel = stage.label;
    final statusPill = stage.statusPill;
    final statusColor = switch (stage) {
      AmbulanceBookingStage.requested => const Color(0xFFF59E0B),
      AmbulanceBookingStage.accepted => AppColors.royal,
      AmbulanceBookingStage.onTheWay => AppColors.royal,
      AmbulanceBookingStage.arrived => AppColors.emerald,
      AmbulanceBookingStage.completed => AppColors.emerald,
      AmbulanceBookingStage.cancelled => AppColors.muted,
      AmbulanceBookingStage.idle => AppColors.royal,
    };
    final subtitle = statusMessage.isNotEmpty
        ? statusMessage
        : (pickupAddress.isNotEmpty
            ? pickupAddress
            : 'Request an ambulance to see live status here.');

    if (latitude != null && longitude != null) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: AppShadows.card,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _LiveDot(),
                      SizedBox(width: 5),
                      Text(
                        'LIVE STATUS',
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 7.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                AppChip(
                  label: statusPill,
                  color: statusColor,
                  icon: Icons.airport_shuttle_rounded,
                  dense: true,
                ),
              ],
            ),
            const SizedBox(height: 10),
            GoogleMapsEmbed(
              latitude: latitude!,
              longitude: longitude!,
              label: pickupAddress.isNotEmpty ? pickupAddress : statusMessage,
              height: 220,
              borderRadius: 18,
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.local_hospital_rounded,
                    color: AppColors.royal,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          statusLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: onShareLocation,
                    icon: sharing
                        ? const SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.share_rounded, size: 14),
                    label: Text(sharing ? 'Sharing...' : 'Share'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.royal,
                      side: const BorderSide(color: AppColors.royal),
                      backgroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      height: 196,
      decoration: BoxDecoration(
        color: const Color(0xFFEAF2FB),
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppShadows.card,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            const Positioned.fill(child: CustomPaint(painter: _MapPainter())),
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Row(
                  children: [
                    _LiveDot(),
                    SizedBox(width: 5),
                    Text(
                      'LIVE STATUS',
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 7.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 12,
              right: 12,
              child: AppChip(
                label: statusPill,
                color: statusColor,
                icon: Icons.airport_shuttle_rounded,
                dense: true,
              ),
            ),
            Align(
              alignment: const Alignment(0.18, -0.12),
              child: AnimatedBuilder(
                animation: pulse,
                builder: (context, child) {
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 42 + (pulse.value * 46),
                        height: 42 + (pulse.value * 46),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(
                            alpha: 0.18 * (1 - pulse.value),
                          ),
                          shape: BoxShape.circle,
                        ),
                      ),
                      child!,
                    ],
                  );
                },
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [statusColor, statusColor.withValues(alpha: 0.75)],
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: statusColor.withValues(alpha: 0.35),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.airport_shuttle_rounded,
                    color: Colors.white,
                    size: 19,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.local_hospital_rounded,
                      color: AppColors.royal,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            statusLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 8.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AppChip(
                      label: statusPill,
                      color: statusColor,
                      dense: true,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.label,
    required this.number,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String number;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.call_rounded, color: color, size: 18),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                number,
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard({required this.title, required this.description});

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppShadows.card,
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          iconColor: AppColors.royal,
          collapsedIconColor: AppColors.subtle,
          leading: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.softBlue,
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.health_and_safety_rounded,
              color: AppColors.royal,
              size: 17,
            ),
          ),
          title: Text(
            title,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                description,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 10.5,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  const _MapPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final background = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFEAF4FF), Color(0xFFF4F9FF)],
      ).createShader(rect);
    canvas.drawRect(rect, background);

    final blockPaint = Paint()..color = const Color(0xFFDCE9F8);
    final parkPaint = Paint()..color = const Color(0xFFD7F0E2);
    final roadPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round;
    final roadEdge = Paint()
      ..color = const Color(0xFFD8E5F4)
      ..strokeWidth = 20
      ..strokeCap = StrokeCap.round;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.06,
          size.height * 0.1,
          size.width * 0.24,
          size.height * 0.2,
        ),
        const Radius.circular(10),
      ),
      blockPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.62,
          size.height * 0.16,
          size.width * 0.3,
          size.height * 0.26,
        ),
        const Radius.circular(10),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.08,
          size.height * 0.62,
          size.width * 0.22,
          size.height * 0.22,
        ),
        const Radius.circular(10),
      ),
      blockPaint,
    );

    final road1 = Path()
      ..moveTo(-10, size.height * 0.72)
      ..quadraticBezierTo(
        size.width * 0.35,
        size.height * 0.56,
        size.width * 0.58,
        size.height * 0.42,
      )
      ..lineTo(size.width + 10, size.height * 0.28);
    final road2 = Path()
      ..moveTo(size.width * 0.28, -10)
      ..lineTo(size.width * 0.36, size.height + 10);
    final road3 = Path()
      ..moveTo(-10, size.height * 0.28)
      ..lineTo(size.width + 10, size.height * 0.52);

    for (final path in [road1, road2, road3]) {
      canvas.drawPath(path, roadEdge);
      canvas.drawPath(path, roadPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
