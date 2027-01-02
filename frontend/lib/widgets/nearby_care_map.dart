import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_theme.dart';

Future<void> openGoogleMaps(String query, {BuildContext? context}) async {
  final url = Uri.parse(
    'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}',
  );
  await _launchMapsUri(url, context: context);
}

Future<void> openGoogleMapsCoordinates(
  double latitude,
  double longitude, {
  BuildContext? context,
}) async {
  final url = Uri.parse(
    'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude',
  );
  await _launchMapsUri(url, context: context);
}

Future<void> _launchMapsUri(Uri url, {BuildContext? context}) async {
  try {
    final launched = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!launched && context != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open Google Maps.')),
      );
    }
  } catch (_) {
    if (context != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open Google Maps.')),
      );
    }
  }
}

class NearbyCareMapSection extends StatelessWidget {
  const NearbyCareMapSection({
    super.key,
    this.onViewAll,
    this.title = 'Nearby Care',
    this.subtitle = 'Find care near your current location',
  });

  final VoidCallback? onViewAll;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.softBlue,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.local_hospital_rounded,
                  color: AppColors.royal,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      key: const Key('nearby-care-title'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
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
              if (onViewAll != null)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 88),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: onViewAll,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.emerald,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        minimumSize: const Size(0, 0),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'View All',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(width: 2),
                          Icon(Icons.arrow_forward_ios_rounded, size: 11),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'Find Nearby Care',
            key: Key('find-nearby-care-heading'),
            style: TextStyle(
              color: AppColors.ink,
              fontSize: 14,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Tap a category to open Google Maps near you',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          const _CareCategoryGrid(categories: _CareCategories.items),
          const SizedBox(height: 20),
          const Text(
            'Our Location',
            key: Key('our-location-heading'),
            style: TextStyle(
              color: AppColors.ink,
              fontSize: 14,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 10),
          const _LiveLocationCard(),
        ],
      ),
    );
  }
}

class _CareCategory {
  const _CareCategory({
    required this.key,
    required this.label,
    required this.query,
    required this.icon,
    required this.color,
  });

  final String key;
  final String label;
  final String query;
  final IconData icon;
  final Color color;
}

abstract final class _CareCategories {
  static const items = <_CareCategory>[
    _CareCategory(
      key: 'hospitals',
      label: 'Hospitals',
      query: 'hospitals near me',
      icon: Icons.local_hospital_rounded,
      color: Color(0xFF2563EB),
    ),
    _CareCategory(
      key: 'clinics',
      label: 'Clinics',
      query: 'clinics near me',
      icon: Icons.medical_services_rounded,
      color: Color(0xFF4F46E5),
    ),
    _CareCategory(
      key: 'pharmacies',
      label: 'Pharmacies',
      query: 'pharmacies near me',
      icon: Icons.medication_rounded,
      color: Color(0xFF14B8A6),
    ),
    _CareCategory(
      key: 'diagnostics',
      label: 'Diagnostics',
      query: 'diagnostic centers near me',
      icon: Icons.biotech_rounded,
      color: Color(0xFFFF8A00),
    ),
  ];
}

class _CareCategoryGrid extends StatelessWidget {
  const _CareCategoryGrid({required this.categories});

  final List<_CareCategory> categories;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 12.0;
        final columns = constraints.maxWidth >= 560 ? 4 : 2;
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final category in categories)
              SizedBox(
                width: width,
                child: _CareCategoryCard(category: category),
              ),
          ],
        );
      },
    );
  }
}

class _CareCategoryCard extends StatelessWidget {
  const _CareCategoryCard({required this.category});

  final _CareCategory category;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.aquaMist,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        key: Key('nearby-care-card-${category.key}'),
        onTap: () => openGoogleMaps(category.query, context: context),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: category.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(category.icon, color: category.color, size: 21),
              ),
              const SizedBox(height: 12),
              Text(
                category.label,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Open in Maps',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_outward_rounded,
                    size: 15,
                    color: category.color,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LiveLocationCard extends StatefulWidget {
  const _LiveLocationCard();

  @override
  State<_LiveLocationCard> createState() => _LiveLocationCardState();
}

class _LiveLocationCardState extends State<_LiveLocationCard> {
  bool _isLoading = false;
  Position? _position;
  String? _address;
  String? _errorMessage;
  bool _canOpenAppSettings = false;

  @override
  void initState() {
    super.initState();
    unawaited(_fetchLocation());
  }

  Future<Position?> _fetchLocation() async {
    if (_isLoading) return _position;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _canOpenAppSettings = false;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _setError(
          'Location services are turned off. Please enable GPS to detect your live location.',
          canOpenSettings: true,
        );
        return null;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        _setError(
          'Location permission is permanently denied. Enable it in app settings to see your live location.',
          canOpenSettings: true,
        );
        return null;
      }
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        _setError(
          'Location permission was denied. Allow location access to detect your live location.',
        );
        return null;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      final address = await _resolveAddress(position);
      if (!mounted) return position;

      setState(() {
        _position = position;
        _address = address;
        _isLoading = false;
      });
      return position;
    } on LocationServiceDisabledException {
      _setError(
        'Location services are turned off. Please enable GPS to detect your live location.',
        canOpenSettings: true,
      );
      return null;
    } on PermissionDeniedException {
      _setError(
        'Location permission was denied. Allow location access to detect your live location.',
      );
      return null;
    } catch (_) {
      _setError('Could not detect your live location. Please try again.');
      return null;
    }
  }

  void _setError(String message, {bool canOpenSettings = false}) {
    if (!mounted) return;
    setState(() {
      _errorMessage = message;
      _canOpenAppSettings = canOpenSettings;
      _isLoading = false;
    });
  }

  Future<String> _resolveAddress(Position position) async {
    final fallback = '${position.latitude}, ${position.longitude}';
    try {
      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      if (placemarks.isEmpty) return fallback;

      final placemark = placemarks.first;
      final parts = <String>[
        placemark.street ?? '',
        placemark.subLocality ?? '',
        placemark.locality ?? '',
        placemark.administrativeArea ?? '',
      ].map((part) => part.trim()).where((part) => part.isNotEmpty).toSet();

      if (parts.isEmpty) return fallback;
      return parts.join(', ');
    } catch (_) {
      return fallback;
    }
  }

  Future<void> _openInGoogleMaps() async {
    var position = _position;
    if (position == null) {
      if (_isLoading) {
        _showSnackBar('Detecting live location... Please try again shortly.');
        return;
      }
      _showSnackBar('Detecting live location...');
      position = await _fetchLocation();
      if (!mounted || position == null) return;
    }

    await openGoogleMapsCoordinates(
      position.latitude,
      position.longitude,
      context: context,
    );
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openSettings() async {
    try {
      await Geolocator.openAppSettings();
    } catch (_) {
      // Ignore if settings cannot be opened.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('live-location-card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.aquaMist,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.royal.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.location_on_rounded,
                  color: AppColors.royal,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Live Location',
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        IconButton(
                          key: const Key('refresh-live-location-button'),
                          onPressed: _isLoading ? null : _fetchLocation,
                          tooltip: 'Refresh location',
                          padding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints(
                            minWidth: 28,
                            minHeight: 28,
                          ),
                          iconSize: 18,
                          color: AppColors.royal,
                          icon: const Icon(Icons.refresh_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    _buildLocationContent(),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const Key('open-live-location-maps-button'),
              onPressed: _openInGoogleMaps,
              icon: const Icon(Icons.map_rounded, size: 16),
              label: const Text(
                'Open in Google Maps',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationContent() {
    if (_isLoading) {
      return const Row(
        children: [
          Icon(Icons.my_location_rounded, size: 15, color: AppColors.royal),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Detecting live location...',
              key: Key('live-location-text'),
              style: TextStyle(
                color: AppColors.ink,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                height: 1.35,
              ),
            ),
          ),
        ],
      );
    }

    final errorMessage = _errorMessage;
    if (errorMessage != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            errorMessage,
            key: const Key('live-location-text'),
            style: const TextStyle(
              color: AppColors.danger,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              OutlinedButton.icon(
                key: const Key('retry-live-location-button'),
                onPressed: _fetchLocation,
                icon: const Icon(Icons.refresh_rounded, size: 15),
                label: const Text('Retry', style: TextStyle(fontSize: 12)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.royal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
              if (_canOpenAppSettings)
                TextButton(
                  key: const Key('open-location-settings-button'),
                  onPressed: _openSettings,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.royal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Open Settings',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
            ],
          ),
        ],
      );
    }

    return Text(
      _address ?? '',
      key: const Key('live-location-text'),
      style: const TextStyle(
        color: AppColors.ink,
        fontSize: 13,
        fontWeight: FontWeight.w800,
        height: 1.35,
      ),
    );
  }
}
