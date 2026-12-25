import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_models.dart';
import '../../core/app_state.dart';
import '../../core/app_theme.dart';
import '../../widgets/gradient_button.dart';
import 'ambulance_requests_screen.dart';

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

  double? _latitude;
  double? _longitude;
  String? _locationUrl;
  bool _locating = false;
  bool _prefilled = false;
  bool _isSubmitting = false;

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
    _nameController.dispose();
    _phoneController.dispose();
    _pickupController.dispose();
    _destinationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _locateMe() async {
    setState(() => _locating = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showMessage(
          'Location services are off. Enter the pickup address manually.',
        );
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _showMessage(
          'Location permission is needed to share your GPS position.',
        );
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      if (!mounted) return;
      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
        final latitude = position.latitude.toStringAsFixed(7);
        final longitude = position.longitude.toStringAsFixed(7);
        _locationUrl =
            'https://www.openstreetmap.org/?mlat=$latitude&mlon=$longitude'
            '#map=16/$latitude/$longitude';
      });
      _showMessage('Current location added to this request.');
    } catch (_) {
      _showMessage(
        'Could not get your location. Enter the pickup address manually.',
      );
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _shareLocation() async {
    if (_locationUrl == null) {
      await _locateMe();
    }
    final url = _locationUrl;
    if (url == null) return;
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  void _showMessage(String message) {
    if (!mounted) return;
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

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ambulance requested'),
        content: Text(
          'Request ID: ${created.id}\n'
          'Pickup: ${created.pickupAddress}\n'
          'Destination: ${created.destinationAddress}',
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
              Navigator.of(context)
                  .push(premiumRoute(const AmbulanceRequestsScreen()));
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
                        : 'GPS: ${_latitude!.toStringAsFixed(5)}, ${_longitude!.toStringAsFixed(5)}',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _locating ? null : _locateMe,
                          icon: const Icon(Icons.my_location_rounded, size: 16),
                          label: Text(
                            _locating ? 'Locating...' : 'Use current location',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _locationUrl == null
                              ? null
                              : _shareLocation,
                          icon: const Icon(Icons.share_rounded, size: 16),
                          label: const Text('Share location'),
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
