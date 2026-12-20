import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../core/app_theme.dart';

class NearbyCareMapSection extends StatefulWidget {
  const NearbyCareMapSection({super.key, this.onViewAll});

  final VoidCallback? onViewAll;

  @override
  State<NearbyCareMapSection> createState() => _NearbyCareMapSectionState();
}

enum _FacilityKind { hospital, clinic, pharmacy, diagnostic, ambulance }

extension on _FacilityKind {
  String get label {
    switch (this) {
      case _FacilityKind.hospital:
        return 'Hospitals';
      case _FacilityKind.clinic:
        return 'Clinics';
      case _FacilityKind.pharmacy:
        return 'Pharmacies';
      case _FacilityKind.diagnostic:
        return 'Diagnostics';
      case _FacilityKind.ambulance:
        return 'Ambulance';
    }
  }

  IconData get icon {
    switch (this) {
      case _FacilityKind.hospital:
        return Icons.local_hospital_rounded;
      case _FacilityKind.clinic:
        return Icons.medical_services_rounded;
      case _FacilityKind.pharmacy:
        return Icons.medication_rounded;
      case _FacilityKind.diagnostic:
        return Icons.biotech_rounded;
      case _FacilityKind.ambulance:
        return Icons.airport_shuttle_rounded;
    }
  }

  Color get color {
    switch (this) {
      case _FacilityKind.hospital:
        return const Color(0xFF2563EB);
      case _FacilityKind.clinic:
        return const Color(0xFF4F46E5);
      case _FacilityKind.pharmacy:
        return const Color(0xFF14B8A6);
      case _FacilityKind.diagnostic:
        return const Color(0xFFF43F5E);
      case _FacilityKind.ambulance:
        return const Color(0xFFF59E0B);
    }
  }

  double get hue {
    switch (this) {
      case _FacilityKind.hospital:
        return BitmapDescriptor.hueAzure;
      case _FacilityKind.clinic:
        return BitmapDescriptor.hueViolet;
      case _FacilityKind.pharmacy:
        return BitmapDescriptor.hueGreen;
      case _FacilityKind.diagnostic:
        return BitmapDescriptor.hueRose;
      case _FacilityKind.ambulance:
        return BitmapDescriptor.hueOrange;
    }
  }

  String get placeType {
    switch (this) {
      case _FacilityKind.hospital:
        return 'hospital';
      case _FacilityKind.clinic:
        return 'doctor';
      case _FacilityKind.pharmacy:
        return 'pharmacy';
      case _FacilityKind.diagnostic:
        return 'hospital'; // keyword-refined
      case _FacilityKind.ambulance:
        return 'hospital'; // keyword-refined
    }
  }

  String get keyword {
    switch (this) {
      case _FacilityKind.hospital:
        return 'hospital';
      case _FacilityKind.clinic:
        return 'clinic medical';
      case _FacilityKind.pharmacy:
        return 'pharmacy';
      case _FacilityKind.diagnostic:
        return 'diagnostic lab pathology';
      case _FacilityKind.ambulance:
        return 'ambulance emergency';
    }
  }
}

class _Facility {
  _Facility({
    required this.id,
    required this.name,
    required this.vicinity,
    required this.position,
    required this.kind,
  });

  final String id;
  final String name;
  final String vicinity;
  final LatLng position;
  final _FacilityKind kind;
}

class _NearbyCareMapSectionState extends State<NearbyCareMapSection> {
  static const _defaultCenter = LatLng(22.5726, 88.3639); // Kolkata fallback

  final Completer<GoogleMapController> _controller = Completer();
  LatLng _center = _defaultCenter;
  bool _loadingLocation = true;
  bool _loadingPlaces = false;
  bool _locationDenied = false;
  String? _placesMessage;
  final Map<String, _Facility> _facilities = {};
  _Facility? _selected;
  final Set<_FacilityKind> _activeKinds = _FacilityKind.values.toSet();

  @override
  void initState() {
    super.initState();
    _initLocationAndPlaces();
  }

  Future<void> _initLocationAndPlaces() async {
    await _locateUser(request: true);
    await _fetchNearby();
  }

  Future<void> _locateUser({bool request = false}) async {
    setState(() {
      _loadingLocation = true;
      _locationDenied = false;
    });
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _loadingLocation = false;
          _placesMessage = 'Location services are off. Showing default area.';
        });
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied && request) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(() {
          _loadingLocation = false;
          _locationDenied = true;
          _placesMessage = permission == LocationPermission.deniedForever
              ? 'Location permission permanently denied. Enable it in settings.'
              : 'Location permission denied. Showing default area.';
        });
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      final me = LatLng(pos.latitude, pos.longitude);
      setState(() {
        _center = me;
        _loadingLocation = false;
      });
      if (_controller.isCompleted) {
        final c = await _controller.future;
        await c.animateCamera(CameraUpdate.newLatLngZoom(me, 14.2));
      }
    } catch (_) {
      setState(() {
        _loadingLocation = false;
        _placesMessage = 'Could not get current location. Showing default area.';
      });
    }
  }

  String get _effectiveApiKey {
    const fromDefine = String.fromEnvironment('MAPS_API_KEY');
    return fromDefine;
  }

  Future<void> _fetchNearby() async {
    final key = _effectiveApiKey;
    if (key.isEmpty) {
      setState(() {
        _placesMessage =
            'Add MAPS_API_KEY (dart-define or MAPS_SETUP.md) to load real nearby facilities.';
      });
      _loadSampleMarkers();
      return;
    }
    setState(() {
      _loadingPlaces = true;
      _placesMessage = null;
    });
    try {
      final found = <String, _Facility>{};
      for (final kind in _FacilityKind.values) {
        final uri = Uri.https(
          'maps.googleapis.com',
          '/maps/api/place/nearbysearch/json',
          {
            'location': '${_center.latitude},${_center.longitude}',
            'radius': '4000',
            'type': kind.placeType,
            'keyword': kind.keyword,
            'key': key,
          },
        );
        final res = await http.get(uri).timeout(const Duration(seconds: 10));
        if (res.statusCode != 200) continue;
        final data = json.decode(res.body) as Map<String, dynamic>;
        final status = data['status'] as String? ?? '';
        if (status != 'OK' && status != 'ZERO_RESULTS') {
          _placesMessage = 'Places: $status. Check API key/restrictions.';
          continue;
        }
        final results = (data['results'] as List? ?? []).take(6);
        for (final r in results) {
          final m = r as Map<String, dynamic>;
          final geom = (m['geometry'] as Map?)?['location'] as Map?;
          if (geom == null) continue;
          final id = (m['place_id'] ?? m['name'] ?? '').toString();
          if (id.isEmpty || found.containsKey(id)) continue;
          found[id] = _Facility(
            id: id,
            name: (m['name'] ?? 'Healthcare facility').toString(),
            vicinity: (m['vicinity'] ?? m['formatted_address'] ?? 'Nearby').toString(),
            position: LatLng(
              (geom['lat'] as num).toDouble(),
              (geom['lng'] as num).toDouble(),
            ),
            kind: kind,
          );
        }
      }
      setState(() {
        _facilities
          ..clear()
          ..addAll(found);
        _loadingPlaces = false;
        if (found.isEmpty && _placesMessage == null) {
          _placesMessage = 'No facilities found nearby. Try moving the map or check API setup.';
        }
      });
    } catch (e) {
      setState(() {
        _loadingPlaces = false;
        _placesMessage = 'Could not load nearby facilities. Check connection/API key.';
      });
      if (_facilities.isEmpty) _loadSampleMarkers();
    }
  }

  void _loadSampleMarkers() {
    // Fallback preview markers around current center so the map is useful without a key.
    final base = _center;
    final samples = <_Facility>[
      _Facility(id: 's1', name: 'CityCare Hospital', vicinity: 'Near you', position: LatLng(base.latitude + 0.010, base.longitude + 0.012), kind: _FacilityKind.hospital),
      _Facility(id: 's2', name: 'MediPlus Clinic', vicinity: 'Near you', position: LatLng(base.latitude - 0.008, base.longitude + 0.010), kind: _FacilityKind.clinic),
      _Facility(id: 's3', name: 'HealthFirst Pharmacy', vicinity: 'Near you', position: LatLng(base.latitude + 0.006, base.longitude - 0.013), kind: _FacilityKind.pharmacy),
      _Facility(id: 's4', name: 'Nova Diagnostic Lab', vicinity: 'Near you', position: LatLng(base.latitude - 0.012, base.longitude - 0.006), kind: _FacilityKind.diagnostic),
      _Facility(id: 's5', name: 'Rapid Ambulance Point', vicinity: 'Near you', position: LatLng(base.latitude + 0.014, base.longitude - 0.003), kind: _FacilityKind.ambulance),
    ];
    setState(() {
      _facilities
        ..clear()
        ..addEntries(samples.map((e) => MapEntry(e.id, e)));
    });
  }

  Set<Marker> get _markers {
    return _facilities.values
        .where((f) => _activeKinds.contains(f.kind))
        .map(
          (f) => Marker(
            markerId: MarkerId(f.id),
            position: f.position,
            icon: BitmapDescriptor.defaultMarkerWithHue(f.kind.hue),
            infoWindow: InfoWindow(title: f.name, snippet: f.vicinity),
            onTap: () => setState(() => _selected = f),
          ),
        )
        .toSet();
  }

  Future<void> _openDirections(_Facility f) async {
    final dest = '${f.position.latitude},${f.position.longitude}';
    final google = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$dest&travelmode=driving');
    final geo = Uri.parse('geo:$dest?q=$dest(${Uri.encodeComponent(f.name)})');
    if (await canLaunchUrl(google)) {
      await launchUrl(google, mode: LaunchMode.externalApplication);
    } else if (await canLaunchUrl(geo)) {
      await launchUrl(geo, mode: LaunchMode.externalApplication);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open maps for directions.')),
      );
    }
  }

  Future<void> _recenter() async {
    await _locateUser(request: true);
    if (_controller.isCompleted) {
      final c = await _controller.future;
      await c.animateCamera(CameraUpdate.newLatLngZoom(_center, 14.2));
    }
    await _fetchNearby();
  }

  @override
  Widget build(BuildContext context) {
    final visibleCount = _facilities.values.where((f) => _activeKinds.contains(f.kind)).length;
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
                        'Hospitals, clinics, pharmacies & more around you',
                        style: TextStyle(color: AppColors.muted, fontSize: 10.5, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _recenter,
                  tooltip: 'My location',
                  icon: _loadingLocation
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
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
                for (final kind in _FacilityKind.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _FilterChip(
                      kind: kind,
                      selected: _activeKinds.contains(kind),
                      onTap: () {
                        setState(() {
                          if (_activeKinds.contains(kind) && _activeKinds.length > 1) {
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
                    GoogleMap(
                      initialCameraPosition: CameraPosition(target: _center, zoom: 13.6),
                      onMapCreated: (c) {
                        if (!_controller.isCompleted) _controller.complete(c);
                      },
                      myLocationEnabled: !_locationDenied,
                      myLocationButtonEnabled: false,
                      zoomControlsEnabled: false,
                      mapToolbarEnabled: false,
                      markers: _markers,
                      onTap: (_) => setState(() => _selected = null),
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
                            Container(width: 7, height: 7, decoration: const BoxDecoration(color: AppColors.success, shape: BoxShape.circle)),
                            const SizedBox(width: 6),
                            Text(
                              '$visibleCount places nearby',
                              style: const TextStyle(color: AppColors.ink, fontSize: 10, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_loadingPlaces)
                      const Positioned(
                        right: 10,
                        top: 10,
                        child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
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
                style: const TextStyle(color: AppColors.muted, fontSize: 10, height: 1.35),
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
                  label: const Text('Open location settings', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6)),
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
                      onRefresh: _fetchNearby,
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

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.kind, required this.selected, required this.onTap});
  final _FacilityKind kind;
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
              kind.label,
              style: TextStyle(color: selected ? color : AppColors.muted, fontSize: 10, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapFooter extends StatelessWidget {
  const _MapFooter({super.key, required this.onViewAll, required this.onRefresh});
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
            label: const Text('Refresh', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.royal,
              side: const BorderSide(color: AppColors.border),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FilledButton.icon(
            onPressed: onViewAll,
            icon: const Icon(Icons.arrow_outward_rounded, size: 16),
            label: const Text('View nearby', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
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

  final _Facility facility;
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
            child: Icon(facility.kind.icon, color: facility.kind.color, size: 20),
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
                  style: const TextStyle(color: AppColors.ink, fontSize: 12.5, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  facility.vicinity,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.muted, fontSize: 10, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.tonalIcon(
            onPressed: onDirections,
            icon: const Icon(Icons.directions_rounded, size: 16),
            label: const Text('Directions', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          IconButton(onPressed: onClose, icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.muted)),
        ],
      ),
    );
  }
}
