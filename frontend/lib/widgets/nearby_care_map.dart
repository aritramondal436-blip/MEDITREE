import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_theme.dart';
import '../services/osm_facility_service.dart';
import '../utils/map_environment.dart'
    if (dart.library.io) '../utils/map_environment_io.dart';

class NearbyCareMapSection extends StatefulWidget {
  const NearbyCareMapSection({
    super.key,
    this.onViewAll,
    this.facilityService,
    this.positionProvider,
  });

  final VoidCallback? onViewAll;
  final OsmFacilityService? facilityService;
  final Future<Position> Function()? positionProvider;

  @override
  State<NearbyCareMapSection> createState() => _NearbyCareMapSectionState();
}

extension on OsmFacilityKind {
  String get label {
    switch (this) {
      case OsmFacilityKind.hospital:
        return 'Hospitals';
      case OsmFacilityKind.clinic:
        return 'Clinics';
      case OsmFacilityKind.pharmacy:
        return 'Pharmacies';
      case OsmFacilityKind.diagnostic:
        return 'Diagnostics';
    }
  }

  IconData get icon {
    switch (this) {
      case OsmFacilityKind.hospital:
        return Icons.local_hospital_rounded;
      case OsmFacilityKind.clinic:
        return Icons.medical_services_rounded;
      case OsmFacilityKind.pharmacy:
        return Icons.medication_rounded;
      case OsmFacilityKind.diagnostic:
        return Icons.biotech_rounded;
    }
  }

  Color get color {
    switch (this) {
      case OsmFacilityKind.hospital:
        return const Color(0xFF2563EB);
      case OsmFacilityKind.clinic:
        return const Color(0xFF4F46E5);
      case OsmFacilityKind.pharmacy:
        return const Color(0xFF14B8A6);
      case OsmFacilityKind.diagnostic:
        return const Color(0xFFF43F5E);
    }
  }
}

class _NearbyCareMapSectionState extends State<NearbyCareMapSection> {
  static const _defaultCenter = LatLng(22.5726, 88.3639);
  static const _tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const _attributionUrl = 'https://www.openstreetmap.org/copyright';

  final MapController _mapController = MapController();
  late final OsmFacilityService _service;

  LatLng _center = _defaultCenter;
  bool _mapReady = false;
  bool _hasUserLocation = false;
  bool _loadingLocation = true;
  bool _loadingPlaces = false;
  bool _locationDenied = false;
  String? _placesMessage;
  final Map<String, OsmFacility> _facilities = {};
  OsmFacility? _selected;
  final Set<OsmFacilityKind> _activeKinds = OsmFacilityKind.values.toSet();

  @override
  void initState() {
    super.initState();
    _service = widget.facilityService ?? OsmFacilityService();
    _initLocationAndPlaces();
  }

  Future<void> _initLocationAndPlaces() async {
    await _locateUser(request: true);
    await _fetchNearby();
  }

  Future<void> _locateUser({bool request = false}) async {
    if (!mounted) return;
    setState(() {
      _loadingLocation = true;
      _locationDenied = false;
    });

    try {
      final provider = widget.positionProvider;
      if (isFlutterTest && provider == null) {
        if (!mounted) return;
        setState(() {
          _loadingLocation = false;
          _placesMessage = 'Showing Kolkata by default.';
        });
        return;
      }
      if (provider != null) {
        final position = await provider();
        if (!mounted) return;
        final me = LatLng(position.latitude, position.longitude);
        setState(() {
          _center = me;
          _hasUserLocation = true;
          _loadingLocation = false;
        });
        _moveMapTo(me);
        return;
      }

      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() {
          _loadingLocation = false;
          _placesMessage =
              'Location services are off. Showing Kolkata by default.';
        });
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied && request) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() {
          _loadingLocation = false;
          _locationDenied = true;
          _placesMessage = permission == LocationPermission.deniedForever
              ? 'Location permission permanently denied. Enable it in settings.'
              : 'Location permission denied. Showing Kolkata by default.';
        });
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      if (!mounted) return;
      final me = LatLng(position.latitude, position.longitude);
      setState(() {
        _center = me;
        _hasUserLocation = true;
        _loadingLocation = false;
      });
      _moveMapTo(me);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingLocation = false;
        _placesMessage =
            'Could not get current location. Showing Kolkata by default.';
      });
    }
  }

  void _moveMapTo(LatLng point) {
    if (!_mapReady) return;
    _mapController.move(point, 14.2);
  }

  Future<void> _fetchNearby({bool forceRefresh = false}) async {
    if (!mounted) return;
    setState(() {
      _loadingPlaces = true;
      _placesMessage = null;
    });

    try {
      final results = await _service.fetchNearby(
        _center,
        forceRefresh: forceRefresh,
      );
      if (!mounted) return;
      final found = <String, OsmFacility>{
        for (final facility in results) facility.id: facility,
      };
      setState(() {
        _facilities
          ..clear()
          ..addAll(found);
        _loadingPlaces = false;
        if (found.isEmpty) {
          _placesMessage = 'No OpenStreetMap facilities found nearby. Showing sample markers.';
          _addSampleFacilities();
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingPlaces = false;
        _placesMessage =
            'Could not load OpenStreetMap facilities. Showing sample markers.';
        _addSampleFacilities();
      });
    }
  }

  void _addSampleFacilities() {
    final base = _center;
    final samples = <OsmFacility>[
      OsmFacility(
        id: 'sample-hospital',
        name: 'CityCare Hospital',
        vicinity: 'Near you',
        position: LatLng(base.latitude + 0.010, base.longitude + 0.012),
        kind: OsmFacilityKind.hospital,
      ),
      OsmFacility(
        id: 'sample-clinic',
        name: 'MediPlus Clinic',
        vicinity: 'Near you',
        position: LatLng(base.latitude - 0.008, base.longitude + 0.010),
        kind: OsmFacilityKind.clinic,
      ),
      OsmFacility(
        id: 'sample-pharmacy',
        name: 'HealthFirst Pharmacy',
        vicinity: 'Near you',
        position: LatLng(base.latitude + 0.006, base.longitude - 0.013),
        kind: OsmFacilityKind.pharmacy,
      ),
      OsmFacility(
        id: 'sample-diagnostic',
        name: 'Nova Diagnostic Lab',
        vicinity: 'Near you',
        position: LatLng(base.latitude - 0.012, base.longitude - 0.006),
        kind: OsmFacilityKind.diagnostic,
      ),
    ];
    _facilities
      ..clear()
      ..addEntries(samples.map((facility) => MapEntry(facility.id, facility)));
  }

  List<Marker> get _markers {
    final facilityMarkers = _facilities.values
        .where((facility) => _activeKinds.contains(facility.kind))
        .map(
          (facility) => Marker(
            point: facility.position,
            width: _selected?.id == facility.id ? 40 : 34,
            height: _selected?.id == facility.id ? 40 : 34,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _selected = facility),
              child: _MarkerIcon(
                color: facility.kind.color,
                icon: facility.kind.icon,
                selected: _selected?.id == facility.id,
              ),
            ),
          ),
        );

    return [
      if (_hasUserLocation)
        Marker(
          point: _center,
          width: 20,
          height: 20,
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.royal,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: AppShadows.card,
            ),
          ),
        ),
      ...facilityMarkers,
    ];
  }

  Future<void> _openDirections(OsmFacility facility) async {
    final route =
        '${_center.latitude},${_center.longitude};'
        '${facility.position.latitude},${facility.position.longitude}';
    final osm = Uri.https('www.openstreetmap.org', '/directions', {
      'engine': 'fossgis_osrm_car',
      'route': route,
    });
    final geo = Uri.parse(
      'geo:${facility.position.latitude},${facility.position.longitude}'
      '?q=${Uri.encodeComponent(facility.name)}',
    );
    if (await canLaunchUrl(osm)) {
      await launchUrl(osm, mode: LaunchMode.externalApplication);
    } else if (await canLaunchUrl(geo)) {
      await launchUrl(geo, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open maps for directions.')),
      );
    }
  }

  Future<void> _openAttribution() async {
    final uri = Uri.parse(_attributionUrl);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open OpenStreetMap attribution.'),
        ),
      );
    }
  }

  Future<void> _recenter() async {
    await _locateUser(request: true);
    await _fetchNearby();
  }

  @override
  Widget build(BuildContext context) {
    final visibleCount = _facilities.values
        .where((f) => _activeKinds.contains(f.kind))
        .length;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 10, 10),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.softBlue,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.map_rounded,
                    color: AppColors.royal,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Nearby healthcare',
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'OpenStreetMap facilities around you',
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _recenter,
                  tooltip: 'My location',
                  icon: _loadingLocation
                      ? const SizedBox(
                          key: Key('nearby-map-location-loading'),
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(
                          Icons.my_location_rounded,
                          color: AppColors.royal,
                        ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 38,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              children: [
                for (final kind in OsmFacilityKind.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _FilterChip(
                      kind: kind,
                      selected: _activeKinds.contains(kind),
                      onTap: () {
                        setState(() {
                          if (_activeKinds.contains(kind) &&
                              _activeKinds.length > 1) {
                            _activeKinds.remove(kind);
                          } else {
                            _activeKinds.add(kind);
                          }
                        });
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                height: 240,
                child: Stack(
                  children: [
                    FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: _center,
                        initialZoom: 13.6,
                        minZoom: 3,
                        maxZoom: 19,
                        onMapReady: () => _mapReady = true,
                        onTap: (_, _) => setState(() => _selected = null),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate: isFlutterTest
                              ? 'https://example.com/{z}/{x}/{y}.png'
                              : _tileUrl,
                          userAgentPackageName: 'com.healthcare.emergency_app',
                          maxNativeZoom: 19,
                          tileDisplay: const TileDisplay.instantaneous(),
                          tileProvider: isFlutterTest
                              ? _TestTileProvider()
                              : null,
                        ),
                        MarkerLayer(markers: _markers),
                        SimpleAttributionLayer.singleLink(
                          text: '© OpenStreetMap contributors',
                          onTap: _openAttribution,
                          backgroundColor: const Color(0xE6FFFFFF),
                          foregroundColor: AppColors.muted,
                        ),
                      ],
                    ),
                    Positioned(
                      left: 10,
                      top: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.95),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: AppShadows.card,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: AppColors.success,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '$visibleCount places nearby',
                              style: const TextStyle(
                                color: AppColors.ink,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_loadingPlaces)
                      const Positioned(
                        key: Key('nearby-map-places-loading'),
                        right: 10,
                        top: 10,
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (_placesMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Text(
                _placesMessage!,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 10,
                  height: 1.35,
                ),
              ),
            ),
          if (_locationDenied)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: Geolocator.openAppSettings,
                  icon: const Icon(Icons.settings_rounded, size: 15),
                  label: const Text(
                    'Open location settings',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: _selected == null
                  ? _MapFooter(
                      key: const ValueKey('footer'),
                      onViewAll: widget.onViewAll,
                      onRefresh: () => _fetchNearby(forceRefresh: true),
                    )
                  : _SelectedFacilityCard(
                      key: ValueKey(_selected!.id),
                      facility: _selected!,
                      onDirections: () => _openDirections(_selected!),
                      onClose: () => setState(() => _selected = null),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TestTileProvider extends TileProvider {
  @override
  ImageProvider<Object> getImage(
    TileCoordinates coordinates,
    TileLayer options,
  ) {
    return MemoryImage(TileProvider.transparentImage);
  }
}

class _MarkerIcon extends StatelessWidget {
  const _MarkerIcon({
    required this.color,
    required this.icon,
    required this.selected,
  });

  final Color color;
  final IconData icon;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: selected ? color : Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 2),
        boxShadow: AppShadows.card,
      ),
      child: Icon(
        icon,
        size: selected ? 18 : 15,
        color: selected ? Colors.white : color,
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.kind,
    required this.selected,
    required this.onTap,
  });

  final OsmFacilityKind kind;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = kind.color;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.1) : AppColors.background,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? color.withValues(alpha: 0.4) : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              kind.icon,
              size: 13,
              color: selected ? color : AppColors.muted,
            ),
            const SizedBox(width: 5),
            Text(
              kind.label,
              style: TextStyle(
                color: selected ? color : AppColors.muted,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapFooter extends StatelessWidget {
  const _MapFooter({
    super.key,
    required this.onViewAll,
    required this.onRefresh,
  });

  final VoidCallback? onViewAll;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text(
              'Refresh',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.royal,
              side: const BorderSide(color: AppColors.border),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FilledButton.icon(
            onPressed: onViewAll,
            icon: const Icon(Icons.arrow_outward_rounded, size: 16),
            label: const Text(
              'View nearby',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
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
    );
  }
}

class _SelectedFacilityCard extends StatelessWidget {
  const _SelectedFacilityCard({
    super.key,
    required this.facility,
    required this.onDirections,
    required this.onClose,
  });

  final OsmFacility facility;
  final VoidCallback onDirections;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: facility.kind.color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              facility.kind.icon,
              color: facility.kind.color,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  facility.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  facility.vicinity,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.tonalIcon(
            onPressed: onDirections,
            icon: const Icon(Icons.directions_rounded, size: 16),
            label: const Text(
              'Directions',
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700),
            ),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          IconButton(
            onPressed: onClose,
            icon: const Icon(
              Icons.close_rounded,
              size: 18,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}
