import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/app_models.dart';
import '../../core/app_state.dart';
import '../../core/app_theme.dart';
import '../../widgets/google_maps_embed.dart';
import '../../widgets/gradient_button.dart';
import 'ambulance_screen.dart';

class AmbulanceRequestScreen extends StatefulWidget {
  const AmbulanceRequestScreen({super.key});

  @override
  State<AmbulanceRequestScreen> createState() => _AmbulanceRequestScreenState();
}

class _AmbulanceRequestScreenState extends State<AmbulanceRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _pickupController = TextEditingController();
  final _destinationController = TextEditingController();
  final _notesController = TextEditingController();

  StreamSubscription<Position>? _positionStream;
  Position? _lastGeocodedPosition;
  String _lastAutoPickupAddress = '';
  double? _latitude;
  double? _longitude;
  String? _locationUrl;
  bool _locating = false;
  bool _sharing = false;
  bool _geocoding = false;
  bool _prefilled = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => unawaited(_initLocationTracking()),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_prefilled) return;
    final user = AppScope.of(context).user;
    _nameController.text = user.name;
    _phoneController.text = user.phone;
    _pickupController.text = user.address;
    _prefilled = true;
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    _nameController.dispose();
    _phoneController.dispose();
    _pickupController.dispose();
    _destinationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String _liveMapsUrl(double latitude, double longitude) {
    return 'https://www.google.com/maps?q=${latitude.toStringAsFixed(6)},${longitude.toStringAsFixed(6)}';
  }

  Future<bool> _ensureLocationPermission({required bool showErrors}) async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (showErrors && mounted) {
          _showMessage(
            'Location services are off. Enable location services or enter the pickup address manually.',
          );
        }
        return false;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (showErrors && mounted) {
          _showMessage(
            permission == LocationPermission.deniedForever
                ? 'Location permission is permanently denied. Enable it in device settings or enter the pickup address manually.'
                : 'Location permission was denied. Allow location access or enter the pickup address manually.',
          );
        }
        return false;
      }
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        if (showErrors && mounted) {
          _showMessage(
            'Location permission is unavailable. Enter the pickup address manually.',
          );
        }
        return false;
      }
      return true;
    } catch (_) {
      if (showErrors && mounted) {
        _showMessage(
          'Could not check location permission. Enter the pickup address manually.',
        );
      }
      return false;
    }
  }

  Future<void> _initLocationTracking() async {
    final allowed = await _ensureLocationPermission(showErrors: false);
    if (!allowed || !mounted) return;
    await _startPositionStream();
    if (_latitude == null || _longitude == null) {
      try {
        final position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
          ),
        ).timeout(const Duration(seconds: 12));
        if (!mounted) return;
        _applyPosition(position, forceUpdatePickup: false);
      } catch (_) {
        // Stream will continue listening for updates.
      }
    }
  }

  Future<void> _startPositionStream() async {
    if (_positionStream != null) return;
    _positionStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
      ),
    ).listen(
      (position) {
        if (!mounted) return;
        _applyPosition(position, forceUpdatePickup: false);
      },
      onError: (_) {
        // Keep manual entry and retry available if stream errors.
      },
    );
  }

  void _applyPosition(Position position, {required bool forceUpdatePickup}) {
    setState(() {
      _latitude = position.latitude;
      _longitude = position.longitude;
      _locationUrl = _liveMapsUrl(position.latitude, position.longitude);
    });
    unawaited(_updatePickupAddress(position, force: forceUpdatePickup));
  }

  Future<void> _updatePickupAddress(
    Position position, {
    required bool force,
  }) async {
    final currentText = _pickupController.text.trim();
    final canAutoReplace =
        force || currentText.isEmpty || currentText == _lastAutoPickupAddress;
    if (!canAutoReplace || _geocoding) return;

    final lastGeocoded = _lastGeocodedPosition;
    if (!force && lastGeocoded != null) {
      final moved = Geolocator.distanceBetween(
        lastGeocoded.latitude,
        lastGeocoded.longitude,
        position.latitude,
        position.longitude,
      );
      if (moved < 25) return;
    }

    _geocoding = true;
    final fallback =
        '${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)}';
    try {
      String? resolved;
      try {
        final placemarks = await placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        );
        if (placemarks.isNotEmpty) {
          final placemark = placemarks.first;
          final parts = <String>[
            placemark.street ?? '',
            placemark.subLocality ?? '',
            placemark.locality ?? '',
            placemark.administrativeArea ?? '',
          ]
              .map((part) => part.trim())
              .where((part) => part.isNotEmpty)
              .toSet();
          if (parts.isNotEmpty) {
            resolved = parts.join(', ');
          }
        }
      } catch (_) {
        resolved = null;
      }

      if (!mounted) return;
      final address = resolved ?? (force || currentText.isEmpty ? fallback : '');
      if (address.isEmpty) return;

      _lastGeocodedPosition = position;
      _lastAutoPickupAddress = address;
      _pickupController.text = address;
      setState(() {});
    } finally {
      _geocoding = false;
    }
  }

  Future<Position?> _fetchFreshPosition({
    required bool showSuccessMessage,
  }) async {
    final allowed = await _ensureLocationPermission(showErrors: true);
    if (!allowed || !mounted) return null;
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      ).timeout(const Duration(seconds: 15));
      if (!mounted) return null;
      _applyPosition(position, forceUpdatePickup: true);
      unawaited(_startPositionStream());
      if (showSuccessMessage) {
        _showMessage('Current location added to this request.');
      }
      return position;
    } catch (_) {
      if (mounted) {
        _showMessage(
          'Could not get your location. Enter the pickup address manually.',
        );
      }
      return null;
    }
  }

  Future<void> _locateMe() async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      await _fetchFreshPosition(showSuccessMessage: true);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _shareLocation() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      var latitude = _latitude;
      var longitude = _longitude;
      if (latitude == null || longitude == null) {
        final position = await _fetchFreshPosition(showSuccessMessage: false);
        if (!mounted || position == null) return;
        latitude = position.latitude;
        longitude = position.longitude;
      }

      final liveUrl = _liveMapsUrl(latitude, longitude);
      final message = 'Emergency! Here is my live location: $liveUrl';

      try {
        await SharePlus.instance.share(ShareParams(text: message));
      } catch (_) {
        await Clipboard.setData(ClipboardData(text: message));
        if (!mounted) return;
        _showMessage('Live location link copied! Paste in WhatsApp or SMS.');
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  void _showMessage(String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submitRequest() async {
    if (_isSubmitting || !(_formKey.currentState?.validate() ?? false)) return;
    final now = DateTime.now();
    final request = AmbulanceRequest(
      id: '',
      pickupAddress: _pickupController.text.trim(),
      destinationAddress: _destinationController.text.trim(),
      patientName: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
      notes: _notesController.text.trim(),
      createdAt: now,
      latitude: _latitude,
      longitude: _longitude,
      locationUrl: _locationUrl,
    );
    setState(() => _isSubmitting = true);
    final AmbulanceRequest created;
    try {
      created = await AppScope.of(context).requestAmbulance(request);
    } catch (error) {
      if (!mounted) return;
      _showMessage(error.toString().replaceFirst('Exception: ', ''));
      return;
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
    if (!mounted) return;

    final driver = created.driver;
    final etaText = created.etaMinutes != null
        ? 'ETA: ~ ${created.etaMinutes} min'
        : null;
    final statusText = created.statusMessage?.trim().isNotEmpty == true
        ? created.statusMessage!
        : created.status.label;
    final driverText = driver == null
        ? null
        : 'Driver: ${driver.name} (${driver.vehicleNumber})\n'
            'Phone: ${driver.phone}';
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ambulance requested'),
        content: Text(
          [
            'Request ID: ${created.id}',
            statusText,
            ?etaText,
            'Pickup: ${created.pickupAddress}',
            'Destination: ${created.destinationAddress}',
            ?driverText,
          ].join('\n'),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              Navigator.pop(context);
            },
            child: const Text('Done'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              Navigator.pop(context);
              Navigator.of(context).push(
                premiumRoute(const AmbulanceScreen()),
              );
            },
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Track request'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Request an ambulance')),
      body: Form(
        key: _formKey,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFDC2626), Color(0xFFEF4444)],
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.danger.withValues(alpha: 0.25),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: const Row(
                children: [
                  Icon(Icons.emergency_rounded, color: Colors.white, size: 26),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Nearest available ambulance will be dispatched immediately.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _InputField(
              controller: _nameController,
              label: 'Patient name',
              icon: Icons.person_outline_rounded,
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Please enter the patient name'
                  : null,
            ),
            const SizedBox(height: 12),
            _InputField(
              controller: _phoneController,
              label: 'Phone number',
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s-]')),
              ],
              validator: (value) {
                final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
                return digits.length < 10 ? 'Enter a valid phone number' : null;
              },
            ),
            const SizedBox(height: 12),
            _InputField(
              controller: _pickupController,
              label: 'Pickup address',
              icon: Icons.location_on_outlined,
              maxLines: 2,
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Please enter the pickup address'
                  : null,
            ),
            const SizedBox(height: 12),
            _InputField(
              controller: _destinationController,
              label: 'Destination address / hospital',
              icon: Icons.local_hospital_outlined,
              maxLines: 2,
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Please enter the destination address'
                  : null,
            ),
            const SizedBox(height: 12),
            _InputField(
              controller: _notesController,
              label: 'Emergency notes (optional)',
              icon: Icons.edit_note_rounded,
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: AppShadows.card,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Share your location',
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _latitude == null || _longitude == null
                        ? 'Add GPS coordinates so the dispatch team can find you faster.'
                        : 'GPS: ${_latitude!.toStringAsFixed(6)}, ${_longitude!.toStringAsFixed(6)}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 12),
                  GoogleMapsEmbed(
                    latitude: _latitude ?? kDefaultMapLatitude,
                    longitude: _longitude ?? kDefaultMapLongitude,
                    label: _pickupController.text.trim().isNotEmpty
                        ? _pickupController.text.trim()
                        : (_latitude == null || _longitude == null
                            ? 'Kolkata (default — waiting for GPS)'
                            : null),
                    height: 220,
                    borderRadius: 12,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _locating ? null : _locateMe,
                          icon: _locating
                              ? SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Theme.of(context).colorScheme.primary,
                                    ),
                                  ),
                                )
                              : const Icon(Icons.my_location_rounded, size: 16),
                          label: Text(
                            _locating ? 'Locating...' : 'Use current location',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _sharing ? null : _shareLocation,
                          icon: _sharing
                              ? SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Theme.of(context).colorScheme.primary,
                                    ),
                                  ),
                                )
                              : const Icon(Icons.share_rounded, size: 16),
                          label: Text(_sharing ? 'Sharing...' : 'Share location'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            GradientButton(
              label: _isSubmitting ? 'Sending request...' : 'Request ambulance now',
              icon: Icons.emergency_rounded,
              colors: const [Color(0xFFDC2626), Color(0xFFEF4444)],
              onPressed: _isSubmitting ? null : () => _submitRequest(),
            ),
          ],
        ),
      ),
    );
  }
}

class _InputField extends StatelessWidget {
  const _InputField({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType,
    this.inputFormatters = const [],
    this.maxLines = 1,
    this.validator,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboardType;
  final List<TextInputFormatter> inputFormatters;
  final int maxLines;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      maxLines: maxLines,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 18),
        alignLabelWithHint: maxLines > 1,
      ),
    );
  }
}
