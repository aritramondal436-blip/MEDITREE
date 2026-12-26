import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_theme.dart';
import '../models/hospital.dart';
import '../services/hospital_locator_service.dart';
import '../utils/map_environment.dart'
    if (dart.library.io) '../utils/map_environment_io.dart';

typedef LocationLoader = Future<LocationResult> Function();
typedef DirectionsOpener = Future<bool> Function(Hospital hospital);

enum _LocatorViewState {
  loading,
  loaded,
  empty,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  error,
}

class NearbyHospitalsScreen extends StatefulWidget {
  const NearbyHospitalsScreen({
    super.key,
    this.hospitalService,
    this.locationService,
    this.locationLoader,
    this.directionsOpener,
  });

  final HospitalLocatorService? hospitalService;
  final LocationService? locationService;
  final LocationLoader? locationLoader;
  final DirectionsOpener? directionsOpener;

  @override
  State<NearbyHospitalsScreen> createState() => _NearbyHospitalsScreenState();
}

class _NearbyHospitalsScreenState extends State<NearbyHospitalsScreen> {
  static const _tilesUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const _attributionUrl = 'https://www.openstreetmap.org/copyright';

  final MapController _mapController = MapController();
  late final HospitalLocatorService _hospitalService;
  late final LocationService _locationService;

  bool _mapReady = false;
  _LocatorViewState _state = _LocatorViewState.loading;
  String _message = 'Finding your location...';
  LatLng? _userLocation;
  List<Hospital> _hospitals = const [];
  Hospital? _selected;

  @override
  void initState() {
    super.initState();
    _hospitalService = widget.hospitalService ?? HospitalLocatorService();
    _locationService = widget.locationService ?? const LocationService();
    _load();
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _state = _LocatorViewState.loading;
        _message = 'Finding your location...';
        _hospitals = const [];
        _selected = null;
      });
    }

    final location =
        await (widget.locationLoader?.call() ?? _locationService.locate());
    if (!mounted) return;

    if (location is LocationFailure) {
      setState(() {
        _state = switch (location.error) {
          LocationError.serviceDisabled => _LocatorViewState.serviceDisabled,
          LocationError.permissionDenied => _LocatorViewState.permissionDenied,
          LocationError.permissionDeniedForever =>
            _LocatorViewState.permissionDeniedForever,
          LocationError.unavailable => _LocatorViewState.error,
        };
        _message = location.message;
      });
      return;
    }

    final userPosition = (location as LocationSuccess).position;
    setState(() {
      _userLocation = userPosition;
      _message = 'Searching for hospitals within 5 km...';
    });
    _moveMap(userPosition, 14);

    try {
      final hospitals = await _hospitalService.fetchNearbyHospitals(
        userPosition,
      );
      if (!mounted) return;
      setState(() {
        _hospitals = hospitals;
        _selected = null;
        _state = hospitals.isEmpty
            ? _LocatorViewState.empty
            : _LocatorViewState.loaded;
        _message = hospitals.isEmpty
            ? 'No hospitals found within 5 km of your location.'
            : '';
      });
      _moveMap(userPosition, 14);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _state = _LocatorViewState.error;
        _message = error is HospitalServiceException
            ? error.message
            : 'Could not load nearby hospitals. Please try again.';
      });
    }
  }

  void _moveMap(LatLng point, double zoom) {
    if (!_mapReady || !mounted) return;
    _mapController.move(point, zoom);
  }

  void _selectHospital(Hospital hospital) {
    setState(() => _selected = hospital);
    _moveMap(hospital.position, 15.5);
  }

  Future<void> _openSettings({required bool locationSettings}) async {
    try {
      if (locationSettings) {
        await _locationService.openLocationSettings();
      } else {
        await _locationService.openAppSettings();
      }
    } catch (_) {
      // The platform may not expose a settings screen; the retry button remains.
    }
  }

  Future<void> _openDirections() async {
    final hospital = _selected;
    if (hospital == null) return;
    final opener = widget.directionsOpener ?? openDirections;
    var opened = false;
    try {
      opened = await opener(hospital);
    } catch (_) {
      opened = false;
    }
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open a maps app for directions.'),
        ),
      );
    }
  }

  Future<void> _openAttribution() async {
    try {
      await launchUrl(
        Uri.parse(_attributionUrl),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      // Attribution link is optional.
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasResults =
        _state == _LocatorViewState.loaded || _state == _LocatorViewState.empty;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
<<<<<<< HEAD
        title: const Text('Nearby Care'),
      ),
      body: const SafeArea(
        child: SingleChildScrollView(
          physics: BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(20, 10, 20, 24),
          child: NearbyCareMapSection(),
=======
        title: const Text('Nearby Hospitals'),
        actions: [
          if (hasResults)
            IconButton(
              key: const Key('hospital-locator-refresh'),
              tooltip: 'Refresh hospitals',
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: switch (_state) {
          _LocatorViewState.loading => _LoadingView(message: _message),
          _LocatorViewState.serviceDisabled => _StatusView(
            icon: Icons.location_off_rounded,
            title: 'Location services are off',
            message: _message,
            primaryLabel: 'Try again',
            primaryKey: const Key('hospital-locator-retry'),
            onPrimary: _load,
            secondaryLabel: 'Open location settings',
            secondaryKey: const Key('hospital-locator-settings'),
            onSecondary: () => _openSettings(locationSettings: true),
          ),
          _LocatorViewState.permissionDenied => _StatusView(
            icon: Icons.my_location_rounded,
            title: 'Location permission needed',
            message: _message,
            primaryLabel: 'Try again',
            primaryKey: const Key('hospital-locator-retry'),
            onPrimary: _load,
            secondaryLabel: 'Open settings',
            secondaryKey: const Key('hospital-locator-settings'),
            onSecondary: () => _openSettings(locationSettings: false),
          ),
          _LocatorViewState.permissionDeniedForever => _StatusView(
            icon: Icons.lock_rounded,
            title: 'Location permission blocked',
            message: _message,
            primaryLabel: 'Open settings',
            primaryKey: const Key('hospital-locator-settings'),
            onPrimary: () => _openSettings(locationSettings: false),
            secondaryLabel: 'Try again',
            secondaryKey: const Key('hospital-locator-retry'),
            onSecondary: _load,
          ),
          _LocatorViewState.error => _StatusView(
            icon: Icons.cloud_off_rounded,
            title: 'Could not load hospitals',
            message: _message,
            primaryLabel: 'Retry',
            primaryKey: const Key('hospital-locator-retry'),
            onPrimary: _load,
          ),
          _LocatorViewState.loaded ||
          _LocatorViewState.empty => _buildMapView(),
        },
      ),
    );
  }

  Widget _buildMapView() {
    final userLocation = _userLocation!;
    final isEmpty = _state == _LocatorViewState.empty;

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: userLocation,
            initialZoom: 14,
            minZoom: 3,
            maxZoom: 19,
            onMapReady: () {
              _mapReady = true;
              _moveMap(userLocation, 14);
            },
            onTap: (_, _) {
              if (_selected != null) setState(() => _selected = null);
            },
          ),
          children: [
            TileLayer(
              urlTemplate: isFlutterTest
                  ? 'https://example.com/{z}/{x}/{y}.png'
                  : _tilesUrl,
              userAgentPackageName: 'com.meditree.app',
              maxNativeZoom: 19,
              tileDisplay: const TileDisplay.instantaneous(),
              tileProvider: isFlutterTest ? _TestTileProvider() : null,
            ),
            MarkerLayer(markers: _markers(userLocation)),
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: GestureDetector(
                  onTap: _openAttribution,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xE6FFFFFF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      '© OpenStreetMap',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        DraggableScrollableSheet(
          initialChildSize: 0.44,
          minChildSize: 0.20,
          maxChildSize: 0.9,
          snap: true,
          builder: (context, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                boxShadow: AppShadows.card,
              ),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.local_hospital_rounded,
                          color: AppColors.danger,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Hospitals near you',
                            style: TextStyle(
                              color: AppColors.ink,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Container(
                          key: const Key('nearby-hospital-count'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.softBlue,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            isEmpty ? '0 found' : '${_hospitals.length} found',
                            style: const TextStyle(
                              color: AppColors.royal,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_selected != null)
                    _SelectedHospitalCard(
                      hospital: _selected!,
                      onDirections: _openDirections,
                    ),
                  Expanded(
                    child: isEmpty
                        ? _EmptyHospitals(message: _message, onRefresh: _load)
                        : ListView.separated(
                            controller: scrollController,
                            padding: const EdgeInsets.fromLTRB(14, 4, 14, 20),
                            itemCount: _hospitals.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final hospital = _hospitals[index];
                              return _HospitalTile(
                                hospital: hospital,
                                selected: hospital.id == _selected?.id,
                                onTap: () => _selectHospital(hospital),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  List<Marker> _markers(LatLng userLocation) {
    return [
      Marker(
        point: userLocation,
        width: 46,
        height: 46,
        child: Container(
          key: const Key('user-location-marker'),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0x332563EB),
            shape: BoxShape.circle,
          ),
          child: Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: const Color(0xFF2563EB),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: AppShadows.card,
            ),
          ),
        ),
      ),
      for (final hospital in _hospitals)
        Marker(
          point: hospital.position,
          width: hospital.id == _selected?.id ? 46 : 38,
          height: hospital.id == _selected?.id ? 46 : 38,
          child: GestureDetector(
            key: Key('hospital-marker-${hospital.id}'),
            behavior: HitTestBehavior.opaque,
            onTap: () => _selectHospital(hospital),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              decoration: BoxDecoration(
                color: hospital.id == _selected?.id
                    ? const Color(0xFFB91C1C)
                    : AppColors.danger,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2.5),
                boxShadow: AppShadows.card,
              ),
              child: Icon(
                Icons.local_hospital_rounded,
                color: Colors.white,
                size: hospital.id == _selected?.id ? 22 : 18,
              ),
            ),
          ),
        ),
    ];
  }
}

class _HospitalTile extends StatelessWidget {
  const _HospitalTile({
    required this.hospital,
    required this.selected,
    required this.onTap,
  });

  final Hospital hospital;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: Key('hospital-list-item-${hospital.id}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: selected ? AppColors.softBlue : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.royal : AppColors.border,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: selected ? AppColors.royal : const Color(0xFFFFE8E8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.local_hospital_rounded,
                  size: 19,
                  color: selected ? Colors.white : AppColors.danger,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hospital.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      hospital.distanceLabel,
                      key: Key('hospital-distance-${hospital.id}'),
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.chevron_right_rounded,
                color: selected ? AppColors.royal : AppColors.subtle,
                size: 20,
              ),
            ],
          ),
>>>>>>> e424c8f04dc37acc725996b1d109884db0fa5bc7
        ),
      ),
    );
  }
}

class _SelectedHospitalCard extends StatelessWidget {
  const _SelectedHospitalCard({
    required this.hospital,
    required this.onDirections,
  });

  final Hospital hospital;
  final VoidCallback onDirections;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('selected-hospital-card'),
      margin: const EdgeInsets.fromLTRB(14, 2, 14, 8),
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF1F1), Color(0xFFFFFFFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFFD5D5)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hospital.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${hospital.distanceLabel} away',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          FilledButton.icon(
            key: const Key('hospital-directions-button'),
            onPressed: onDirections,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.directions_rounded, size: 17),
            label: const Text(
              'Directions',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyHospitals extends StatelessWidget {
  const _EmptyHospitals({required this.message, required this.onRefresh});

  final String message;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
      child: Center(
        child: Column(
          key: const Key('nearby-hospitals-empty'),
          children: [
            const Icon(
              Icons.local_hospital_outlined,
              color: AppColors.subtle,
              size: 34,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('hospital-locator-empty-retry'),
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh_rounded, size: 17),
              label: const Text('Search again'),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        key: const Key('hospital-locator-loading'),
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 30,
            height: 30,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: AppColors.royal,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusView extends StatelessWidget {
  const _StatusView({
    required this.icon,
    required this.title,
    required this.message,
    required this.primaryLabel,
    required this.primaryKey,
    required this.onPrimary,
    this.secondaryLabel,
    this.secondaryKey,
    this.onSecondary,
  });

  final IconData icon;
  final String title;
  final String message;
  final String primaryLabel;
  final Key primaryKey;
  final VoidCallback onPrimary;
  final String? secondaryLabel;
  final Key? secondaryKey;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            key: const Key('hospital-locator-status'),
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: AppColors.border),
              boxShadow: AppShadows.card,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 70,
                  height: 70,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFE8E8),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: AppColors.danger, size: 34),
                ),
                const SizedBox(height: 18),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: primaryKey,
                    onPressed: onPrimary,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.royal,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(
                      primaryLabel,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                if (secondaryLabel != null && onSecondary != null) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      key: secondaryKey,
                      onPressed: onSecondary,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.royal,
                        side: const BorderSide(color: AppColors.border),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        secondaryLabel!,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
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
