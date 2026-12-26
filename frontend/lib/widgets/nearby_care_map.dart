import 'dart:async' show TimeoutException;

import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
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
    this.initiallyExpanded = false,
    this.showViewAllButton = true,
    this.allowFallback = kIsWeb,
    this.title = 'Nearby hospitals',
    this.subtitle = 'Real-time hospitals around your location',
  });

  final VoidCallback? onViewAll;
  final OsmFacilityService? facilityService;
  final Future<Position> Function()? positionProvider;
  final bool initiallyExpanded;
  final bool showViewAllButton;
  final bool allowFallback;
  final String title;
  final String subtitle;

  @override
  State<NearbyCareMapSection> createState() => _NearbyCareMapSectionState();
}

extension _OsmFacilityKindUi on OsmFacilityKind {
  String get singularLabel {
    switch (this) {
      case OsmFacilityKind.hospital:
        return 'hospital';
      case OsmFacilityKind.clinic:
        return 'clinic';
      case OsmFacilityKind.pharmacy:
        return 'pharmacy';
      case OsmFacilityKind.diagnostic:
        return 'diagnostic';
    }
  }

  String get pluralLabel {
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

enum _LocationState { loading, ready, serviceDisabled, denied, deniedForever, unavailable }

class _NearbyCareMapSectionState extends State<NearbyCareMapSection> {
  static const _tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const _attributionUrl = 'https://www.openstreetmap.org/copyright';
  static const _defaultRadiusMeters = 5000.0;
  static const _fallbackCenter = LatLng(22.5726, 88.3639);

  final MapController _mapController = MapController();
  late final OsmFacilityService _service;

  LatLng? _userLocation;
  LatLng? _searchCenter;
  bool _usingFallback = false;
  bool _mapReady = false;
  bool _loadingLocation = true;
  bool _loadingPlaces = false;
  _LocationState _locationState = _LocationState.loading;
  String? _placesMessage;
  String? _locationMessage;
  final List<OsmFacility> _facilities = [];
  OsmFacility? _selected;
  final Set<OsmFacilityKind> _activeKinds = {OsmFacilityKind.hospital};
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _service = widget.facilityService ?? OsmFacilityService();
    _expanded = widget.initiallyExpanded;
    _initLocationAndPlaces();
  }

  Future<void> _initLocationAndPlaces() async {
    await _locateUser();
    if (!mounted) return;
    if (_userLocation != null) {
      await _fetchNearby();
      return;
    }
    if (widget.allowFallback) {
      // Desktop browsers often deny/timeout geolocation; fall back so the map
      // still shows hospitals instead of getting stuck at "0 found nearby".
      await _useFallbackLocation(center: _fallbackCenter, clearMessage: false);
    }
  }

  Future<void> _locateUser() async {
    if (!mounted) return;
    setState(() {
      _loadingLocation = true;
      _locationMessage = null;
      if (_userLocation == null) _locationState = _LocationState.loading;
    });

    try {
      final provider = widget.positionProvider;
      if (isFlutterTest && provider == null) {
        if (!mounted) return;
        setState(() {
          _loadingLocation = false;
          _locationState = _LocationState.unavailable;
          _locationMessage = 'Enable location to find hospitals near you.';
        });
        return;
      }

      if (provider != null) {
        final position = await provider();
        _setUserLocation(LatLng(position.latitude, position.longitude));
        return;
      }

      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      debugPrint('NearbyCareMapSection: location service enabled: $serviceEnabled');
      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() {
          _loadingLocation = false;
          _locationState = _LocationState.serviceDisabled;
          _locationMessage =
              'Location services are off. Turn them on, then tap "Enable location services".';
        });
        return;
      }

      var permission = await Geolocator.checkPermission();
      debugPrint('NearbyCareMapSection: permission before request: $permission');
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        debugPrint('NearbyCareMapSection: permission after request: $permission');
      }
      if (permission == LocationPermission.denied) {
        if (!mounted) return;
        setState(() {
          _loadingLocation = false;
          _locationState = _LocationState.denied;
          _locationMessage =
              'Location permission was denied. Click "Allow location access" and allow it when prompted.';
        });
        return;
      }
      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() {
          _loadingLocation = false;
          _locationState = _LocationState.deniedForever;
          _locationMessage = kIsWeb
              ? 'Location is blocked by the browser. Click the lock/site icon in the address bar, allow Location, then reload. You can also use "Search this area" below.'
              : 'Location permission is permanently denied. Open app settings to allow location access.';
        });
        return;
      }

      try {
        final lastKnown = await Geolocator.getLastKnownPosition();
        if (lastKnown != null && mounted) {
          _setUserLocation(
            LatLng(lastKnown.latitude, lastKnown.longitude),
            moveMap: true,
            markLoadingDone: false,
          );
        }
      } catch (e, st) {
        debugPrint('NearbyCareMapSection: getLastKnownPosition failed: $e\n$st');
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 12),
        ),
      );
      debugPrint(
        'NearbyCareMapSection: position ${position.latitude}, ${position.longitude}',
      );
      _setUserLocation(LatLng(position.latitude, position.longitude));
    } on TimeoutException catch (e, st) {
      debugPrint('NearbyCareMapSection: getCurrentPosition timed out: $e\n$st');
      if (!mounted) return;
      if (_userLocation != null) {
        setState(() {
          _loadingLocation = false;
          _locationState = _LocationState.ready;
        });
      } else {
        setState(() {
          _loadingLocation = false;
          _locationState = _LocationState.unavailable;
          _locationMessage = kIsWeb
              ? 'Browser location timed out. Click "Allow location access" to retry, or use "Search this area" to browse hospitals on the map.'
              : 'Getting your location timed out. Please try again, or move to an area with better GPS signal.';
        });
      }
    } catch (e, st) {
      debugPrint('NearbyCareMapSection: getCurrentPosition failed: $e\n$st');
      if (!mounted) return;
      if (_userLocation != null) {
        setState(() {
          _loadingLocation = false;
          _locationState = _LocationState.ready;
        });
      } else {
        setState(() {
          _loadingLocation = false;
          _locationState = _LocationState.unavailable;
          _locationMessage = kIsWeb
              ? 'Could not get browser location ($e). Click "Allow location access" to retry, or use "Search this area" to browse hospitals.'
              : 'Could not get your current location. Please try again.';
        });
      }
    }
  }

  void _setUserLocation(
    LatLng location, {
    bool moveMap = true,
    bool markLoadingDone = true,
  }) {
    if (!mounted) return;
    setState(() {
      _userLocation = location;
      _searchCenter = location;
      _usingFallback = false;
      _locationState = _LocationState.ready;
      _locationMessage = null;
      if (markLoadingDone) _loadingLocation = false;
    });
    if (moveMap) _moveMapTo(location);
  }

  void _moveMapTo(LatLng point) {
    if (!_mapReady) return;
    _mapController.move(point, 14.2);
  }

  void _onMapPositionChanged(MapCamera camera, bool hasGesture) {
    if (!hasGesture || !_usingFallback || _userLocation != null) return;
    _searchCenter = camera.center;
  }

  Future<void> _fetchNearby({bool forceRefresh = false}) async {
    final center = _userLocation ?? _searchCenter;
    if (center == null || !mounted) return;
    setState(() {
      _loadingPlaces = true;
      _placesMessage = null;
    });

    try {
      final results = await _service.fetchNearby(
        center,
        radiusMeters: _defaultRadiusMeters,
        forceRefresh: forceRefresh,
        kinds: _activeKinds,
      );
      if (!mounted) return;
      final sorted = List<OsmFacility>.from(results)..sort(_compareFacilities);
      setState(() {
        _facilities
          ..clear()
          ..addAll(sorted);
        _loadingPlaces = false;
        _selected = sorted.isEmpty ? null : sorted.first;
        if (sorted.isEmpty) {
          _placesMessage = 'No ${_activeKindsLabel().toLowerCase()} found within 5 km of ${_usingFallback ? 'this area' : 'your location'}.';
        }
      });
      if (sorted.isNotEmpty && _mapReady) {
        _moveMapTo(sorted.first.position);
      }
    } catch (e) {
      debugPrint('NearbyCareMapSection: Overpass fetchNearby failed: $e');
      if (!mounted) return;
      setState(() {
        _loadingPlaces = false;
        _placesMessage = 'Could not load nearby hospitals. Check your connection and try again.';
      });
    }
  }

  int _compareFacilities(OsmFacility a, OsmFacility b) {
    final da = a.distanceMeters ?? double.infinity;
    final db = b.distanceMeters ?? double.infinity;
    final byDistance = da.compareTo(db);
    if (byDistance != 0) return byDistance;
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  }

  String _activeKindsLabel() {
    if (_activeKinds.length == 1) return _activeKinds.first.pluralLabel;
    return 'places';
  }

  String get _activeKindSingularLabel {
    if (_activeKinds.length == 1) return _activeKinds.first.singularLabel;
    return 'place';
  }

  List<OsmFacility> get _visibleFacilities {
    final list = _facilities.where((f) => _activeKinds.contains(f.kind)).toList();
    list.sort(_compareFacilities);
    return list;
  }

  OsmFacility? get _nearest => _visibleFacilities.isEmpty ? null : _visibleFacilities.first;

  LatLng get _mapCenter =>
      _userLocation ?? _searchCenter ?? _selected?.position ?? const LatLng(20.5937, 78.9629);

  List<Marker> get _markers {
    final nearest = _nearest;
    final facilityMarkers = _visibleFacilities.map((facility) {
      final isNearest = nearest?.id == facility.id;
      final isSelected = _selected?.id == facility.id;
      final highlighted = isNearest || isSelected;
      return Marker(
        point: facility.position,
        width: highlighted ? 46 : 36,
        height: highlighted ? 46 : 36,
        child: GestureDetector(
          key: Key('facility-marker-${facility.id}'),
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _selected = facility),
          child: _MarkerIcon(
            color: isNearest ? AppColors.freshGreen : facility.kind.color,
            icon: facility.kind.icon,
            selected: isSelected,
            nearest: isNearest,
          ),
        ),
      );
    });

    return [
      if (_userLocation != null)
        Marker(
          point: _userLocation!,
          width: 22,
          height: 22,
          child: Container(
            key: const Key('user-location-marker'),
            decoration: BoxDecoration(
              color: const Color(0xFF2563EB),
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
    final origin = _userLocation;
    final destination = '${facility.position.latitude},${facility.position.longitude}';
    final googleUri = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      if (origin != null) 'origin': '${origin.latitude},${origin.longitude}',
      'destination': destination,
      'travelmode': 'driving',
    });
    final geo = Uri.parse(
      'geo:${facility.position.latitude},${facility.position.longitude}?q=${Uri.encodeComponent(facility.name)}',
    );
    final osm = Uri.https('www.openstreetmap.org', '/directions', {
      'engine': 'fossgis_osrm_car',
      'route': origin == null
          ? destination
          : '${origin.latitude},${origin.longitude};$destination',
    });

    if (await canLaunchUrl(googleUri)) {
      await launchUrl(googleUri, mode: LaunchMode.externalApplication);
      return;
    }
    if (await canLaunchUrl(osm)) {
      await launchUrl(osm, mode: LaunchMode.externalApplication);
      return;
    }
    if (await canLaunchUrl(geo)) {
      await launchUrl(geo, mode: LaunchMode.externalApplication);
      return;
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open maps for directions.')),
      );
    }
  }

  Future<void> _callFacility(OsmFacility facility) async {
    final phone = facility.phone;
    if (phone == null) return;
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not start a phone call.')),
      );
    }
  }

  Future<void> _openAttribution() async {
    final uri = Uri.parse(_attributionUrl);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open OpenStreetMap attribution.')),
      );
    }
  }

  Future<void> _recenter() async {
    await _locateUser();
    if (!mounted) return;
    final target = _userLocation ?? _searchCenter;
    if (target != null) {
      _moveMapTo(target);
      await _fetchNearby(forceRefresh: true);
    } else if (widget.allowFallback) {
      await _useFallbackLocation(center: _fallbackCenter, clearMessage: false);
    }
  }

  Future<void> _enableLocation() async {
    debugPrint('NearbyCareMapSection: enableLocation tapped, state=$_locationState');
    switch (_locationState) {
      case _LocationState.serviceDisabled:
        try {
          await Geolocator.openLocationSettings();
        } catch (e, st) {
          debugPrint('NearbyCareMapSection: openLocationSettings failed: $e\n$st');
        }
        await _recenter();
        return;
      case _LocationState.deniedForever:
        if (kIsWeb) {
          // Browsers cannot reopen the permission prompt; guide the user and
          // keep the fallback/search flow available.
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Allow Location for this site in the browser address bar, then reload.',
                ),
              ),
            );
          }
          return;
        }
        try {
          await Geolocator.openAppSettings();
        } catch (e, st) {
          debugPrint('NearbyCareMapSection: openAppSettings failed: $e\n$st');
        }
        await _recenter();
        return;
      case _LocationState.denied:
      case _LocationState.unavailable:
      case _LocationState.loading:
      case _LocationState.ready:
        await _recenter();
        return;
    }
  }

  Future<void> _useFallbackLocation({LatLng? center, bool clearMessage = true}) async {
    if (!mounted) return;
    LatLng? mapCenter;
    if (_mapReady) {
      try {
        mapCenter = _mapController.camera.center;
      } catch (e, st) {
        debugPrint('NearbyCareMapSection: read map center failed: $e\n$st');
      }
    }
    final target = center ?? mapCenter ?? _fallbackCenter;
    debugPrint('NearbyCareMapSection: using fallback/search center $target');
    setState(() {
      _usingFallback = true;
      _searchCenter = target;
      _locationState = _LocationState.unavailable;
      if (clearMessage) _locationMessage = null;
      _loadingLocation = false;
    });
    _moveMapTo(target);
    await _fetchNearby(forceRefresh: true);
  }

  void _toggleKind(OsmFacilityKind kind) {
    setState(() {
      if (_activeKinds.contains(kind) && _activeKinds.length > 1) {
        _activeKinds.remove(kind);
      } else {
        _activeKinds.add(kind);
      }
    });
    if (_userLocation != null || _searchCenter != null) {
      _fetchNearby(forceRefresh: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visibleFacilities;
    final nearest = _nearest;
    final noun = visible.length == 1
        ? _activeKindSingularLabel
        : (_activeKinds.length == 1 ? _activeKinds.first.pluralLabel.toLowerCase() : 'places');
    final countLabel = _loadingPlaces
        ? 'Searching nearby...'
        : '${visible.length} $noun found nearby';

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
                  child: const Icon(Icons.map_rounded, color: AppColors.royal, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.subtitle,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _loadingLocation ? null : _recenter,
                  tooltip: 'My location',
                  icon: _loadingLocation
                      ? const SizedBox(
                          key: Key('nearby-map-location-loading'),
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location_rounded, color: AppColors.royal),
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
                      onTap: () => _toggleKind(kind),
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
                        initialCenter: _mapCenter,
                        initialZoom: _userLocation == null ? 4.8 : 13.8,
                        minZoom: 3,
                        maxZoom: 19,
                        onMapReady: () {
                          _mapReady = true;
                          final target = _userLocation ?? nearest?.position;
                          if (target != null) _mapController.move(target, 14.2);
                        },
                        onPositionChanged: _onMapPositionChanged,
                        onTap: (_, _) => setState(() => _selected = nearest),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate: isFlutterTest
                              ? 'https://example.com/{z}/{x}/{y}.png'
                              : _tileUrl,
                          userAgentPackageName: 'com.healthcare.emergency_app',
                          maxNativeZoom: 19,
                          tileDisplay: const TileDisplay.instantaneous(),
                          tileProvider: isFlutterTest ? _TestTileProvider() : null,
                        ),
                        MarkerLayer(markers: _markers),
                        Align(
                          alignment: Alignment.bottomRight,
                          child: GestureDetector(
                            onTap: _openAttribution,
                            child: Container(
                              margin: const EdgeInsets.all(6),
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xE6FFFFFF),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                '© OpenStreetMap',
                                style: TextStyle(color: AppColors.muted, fontSize: 9, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Positioned(
                      left: 10,
                      top: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
                              decoration: BoxDecoration(
                                color: _loadingPlaces ? AppColors.warning : AppColors.success,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              countLabel,
                              key: const Key('nearby-hospital-count'),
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
                    if (_userLocation == null && !_loadingLocation)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: Container(
                            color: Colors.white.withValues(alpha: 0.18),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (_locationMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: _LocationMessageCard(
                message: _locationMessage!,
                icon: _locationState == _LocationState.serviceDisabled
                    ? Icons.location_disabled_rounded
                    : Icons.location_off_rounded,
                actionLabel: _locationActionLabel(),
                onAction: _locationActionLabel() == null ? null : _enableLocation,
              ),
            ),
          if (_placesMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Text(
                _placesMessage!,
                key: const Key('nearby-places-message'),
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 11,
                  height: 1.35,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          if (_userLocation == null && !_loadingLocation)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: Row(
                children: [
                  if (_locationActionLabel() != null) ...[
                    Expanded(
                      child: FilledButton.icon(
                        key: const Key('enable-location-button'),
                        onPressed: _loadingLocation ? null : _enableLocation,
                        icon: const Icon(Icons.my_location_rounded, size: 16),
                        label: Text(_locationActionLabel()!),
                      ),
                    ),
                    if (widget.allowFallback) const SizedBox(width: 8),
                  ],
                  if (widget.allowFallback)
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('fallback-location-button'),
                        onPressed: _loadingPlaces ? null : () => _useFallbackLocation(),
                        icon: const Icon(Icons.search_rounded, size: 16),
                        label: Text(
                          _usingFallback ? 'Search this area' : 'Use fallback location',
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.royal,
                          side: const BorderSide(color: AppColors.border),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
            child: Column(
              children: [
                if (visible.isNotEmpty) ...[
                  _NearbyHospitalsList(
                    facilities: _expanded ? visible : visible.take(3).toList(),
                    nearest: nearest,
                    selected: _selected,
                    onSelect: (facility) {
                      setState(() => _selected = facility);
                      _moveMapTo(facility.position);
                    },
                  ),
                  const SizedBox(height: 10),
                ],
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: _selected == null
                      ? _MapFooter(
                          key: const ValueKey('footer'),
                          onViewAll: widget.showViewAllButton ? widget.onViewAll : null,
                          onRefresh: () => _fetchNearby(forceRefresh: true),
                          loading: _loadingPlaces,
                        )
                      : _SelectedFacilityCard(
                          key: ValueKey(_selected!.id),
                          facility: _selected!,
                          isNearest: nearest?.id == _selected!.id,
                          onDirections: () => _openDirections(_selected!),
                          onCall: _selected!.phone == null ? null : () => _callFacility(_selected!),
                          onClose: () => setState(() => _selected = nearest),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String? _locationActionLabel() {
    switch (_locationState) {
      case _LocationState.loading:
      case _LocationState.ready:
        return null;
      case _LocationState.serviceDisabled:
        return 'Enable location services';
      case _LocationState.denied:
      case _LocationState.unavailable:
        return 'Allow location access';
      case _LocationState.deniedForever:
        return kIsWeb ? null : 'Open location settings';
    }
  }
}

class _LocationMessageCard extends StatelessWidget {
  const _LocationMessageCard({
    required this.message,
    required this.icon,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.softBlue,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.royal, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 11,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: onAction,
                    child: Text(
                      actionLabel!,
                      style: const TextStyle(
                        color: AppColors.royal,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NearbyHospitalsList extends StatelessWidget {
  const _NearbyHospitalsList({
    required this.facilities,
    required this.nearest,
    required this.selected,
    required this.onSelect,
  });

  final List<OsmFacility> facilities;
  final OsmFacility? nearest;
  final OsmFacility? selected;
  final ValueChanged<OsmFacility> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < facilities.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          _HospitalListTile(
            facility: facilities[i],
            nearest: nearest?.id == facilities[i].id,
            selected: selected?.id == facilities[i].id,
            onTap: () => onSelect(facilities[i]),
          ),
        ],
      ],
    );
  }
}

class _HospitalListTile extends StatelessWidget {
  const _HospitalListTile({
    required this.facility,
    required this.nearest,
    required this.selected,
    required this.onTap,
  });

  final OsmFacility facility;
  final bool nearest;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = nearest ? AppColors.freshGreen : AppColors.royal;
    return Material(
      color: selected ? AppColors.softBlue : AppColors.background,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? accent.withValues(alpha: 0.35) : AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(facility.kind.icon, color: accent, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            facility.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (nearest)
                          Container(
                            key: Key('nearest-badge-${facility.id}'),
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.freshGreen.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'Nearest',
                              style: TextStyle(
                                color: AppColors.deepTeal,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      facility.displayAddress,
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
              Text(
                facility.distanceLabel.isEmpty ? '—' : facility.distanceLabel,
                style: const TextStyle(
                  color: AppColors.royal,
                  fontSize: 10,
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

class _TestTileProvider extends TileProvider {
  @override
  ImageProvider<Object> getImage(TileCoordinates coordinates, TileLayer options) {
    return MemoryImage(TileProvider.transparentImage);
  }
}

class _MarkerIcon extends StatelessWidget {
  const _MarkerIcon({
    required this.color,
    required this.icon,
    required this.selected,
    required this.nearest,
  });

  final Color color;
  final IconData icon;
  final bool selected;
  final bool nearest;

  @override
  Widget build(BuildContext context) {
    final bg = selected || nearest ? color : Colors.white;
    final fg = selected || nearest ? Colors.white : color;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(color: color, width: nearest ? 3 : 2),
        boxShadow: AppShadows.card,
      ),
      child: Icon(icon, size: nearest ? 20 : 16, color: fg),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.kind, required this.selected, required this.onTap});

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
          border: Border.all(color: selected ? color.withValues(alpha: 0.4) : AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(kind.icon, size: 13, color: selected ? color : AppColors.muted),
            const SizedBox(width: 5),
            Text(
              kind.pluralLabel,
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
    required this.loading,
  });

  final VoidCallback? onViewAll;
  final VoidCallback onRefresh;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: loading ? null : onRefresh,
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text(
              'Refresh',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.royal,
              side: const BorderSide(color: AppColors.border),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        if (onViewAll != null) ...[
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
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SelectedFacilityCard extends StatelessWidget {
  const _SelectedFacilityCard({
    super.key,
    required this.facility,
    required this.isNearest,
    required this.onDirections,
    required this.onClose,
    this.onCall,
  });

  final OsmFacility facility;
  final bool isNearest;
  final VoidCallback onDirections;
  final VoidCallback onClose;
  final VoidCallback? onCall;

  @override
  Widget build(BuildContext context) {
    final accent = isNearest ? AppColors.freshGreen : facility.kind.color;
    return Container(
      key: const Key('selected-hospital-card'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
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
                  color: accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(facility.kind.icon, color: accent, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            facility.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (isNearest)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.freshGreen.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'Nearest',
                              style: TextStyle(
                                color: AppColors.deepTeal,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      facility.displayAddress,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 10.5,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.muted),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _InfoPill(
                icon: Icons.route_rounded,
                label: facility.distanceLabel.isEmpty ? 'Distance unavailable' : facility.distanceLabel,
              ),
              _InfoPill(
                icon: Icons.call_rounded,
                label: facility.phone ?? 'Phone not available',
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  key: const Key('navigate-hospital-button'),
                  onPressed: onDirections,
                  icon: const Icon(Icons.directions_rounded, size: 16),
                  label: const Text(
                    'Get Directions',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              if (onCall != null) ...[
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: onCall,
                  icon: const Icon(Icons.call_rounded, size: 16),
                  label: const Text('Call'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.royal,
                    side: const BorderSide(color: AppColors.border),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.royal),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.mutedNavy,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
