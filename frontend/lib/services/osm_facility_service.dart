import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

enum OsmFacilityKind { hospital, clinic, pharmacy, diagnostic }

extension OsmFacilityKindApi on OsmFacilityKind {
  String get label {
    switch (this) {
      case OsmFacilityKind.hospital:
        return 'Hospital';
      case OsmFacilityKind.clinic:
        return 'Clinic';
      case OsmFacilityKind.pharmacy:
        return 'Pharmacy';
      case OsmFacilityKind.diagnostic:
        return 'Diagnostic';
    }
  }
}

class OsmFacility {
  const OsmFacility({
    required this.id,
    required this.name,
    required this.vicinity,
    required this.position,
    required this.kind,
    this.address = '',
    this.phone,
    this.distanceMeters,
  });

  final String id;
  final String name;
  final String vicinity;
  final LatLng position;
  final OsmFacilityKind kind;
  final String address;
  final String? phone;
  final double? distanceMeters;

  OsmFacility copyWith({
    String? id,
    String? name,
    String? vicinity,
    LatLng? position,
    OsmFacilityKind? kind,
    String? address,
    String? phone,
    double? distanceMeters,
  }) {
    return OsmFacility(
      id: id ?? this.id,
      name: name ?? this.name,
      vicinity: vicinity ?? this.vicinity,
      position: position ?? this.position,
      kind: kind ?? this.kind,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      distanceMeters: distanceMeters ?? this.distanceMeters,
    );
  }

  String get displayAddress => address.isNotEmpty ? address : vicinity;

  String get distanceLabel {
    final meters = distanceMeters;
    if (meters == null) return '';
    if (meters < 1000) return '${meters.round()} m away';
    final km = meters / 1000;
    return '${km.toStringAsFixed(km < 10 ? 1 : 0)} km away';
  }
}

class OsmFacilityService {
  OsmFacilityService({http.Client? client}) : _client = client ?? http.Client();

  static const endpoint = 'https://overpass-api.de/api/interpreter';
  static const userAgent = 'MediCare/1.0 (com.healthcare.emergency_app)';
  static const cacheDuration = Duration(minutes: 2);

  final http.Client _client;
  final Map<String, List<OsmFacility>> _cache = {};
  final Map<String, DateTime> _cacheTimes = {};

  Future<List<OsmFacility>> fetchNearby(
    LatLng center, {
    double radiusMeters = 5000,
    bool forceRefresh = false,
    Set<OsmFacilityKind>? kinds,
  }) async {
    final requestedKinds = (kinds == null || kinds.isEmpty)
        ? OsmFacilityKind.values.toSet()
        : kinds;
    final key = _cacheKey(center, radiusMeters, requestedKinds);
    final cachedAt = _cacheTimes[key];
    if (!forceRefresh &&
        cachedAt != null &&
        DateTime.now().difference(cachedAt) < cacheDuration) {
      return _cache[key] ?? const <OsmFacility>[];
    }

    final headers = <String, String>{
      'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8',
      'Accept': 'application/json',
      'User-Agent': userAgent,
    };

    final query = buildQuery(center, radiusMeters, kinds: requestedKinds);
    debugPrint(
      'OsmFacilityService: querying Overpass center=${center.latitude},${center.longitude} radius=$radiusMeters kinds=${requestedKinds.map((k) => k.name).join(',')}',
    );

    final http.Response response;
    try {
      response = await _client
          .post(
            Uri.parse(endpoint),
            headers: headers,
            body: {'data': query},
          )
          .timeout(const Duration(seconds: 25));
    } catch (e, st) {
      debugPrint('OsmFacilityService: Overpass request error: $e\n$st');
      rethrow;
    }

    if (response.statusCode != 200) {
      debugPrint(
        'OsmFacilityService: Overpass non-200 ${response.statusCode}: ${response.body.length > 300 ? response.body.substring(0, 300) : response.body}',
      );
      throw Exception('Overpass request failed (${response.statusCode})');
    }

    final facilities = parseResponse(response.body, origin: center)
        .where((facility) => requestedKinds.contains(facility.kind))
        .toList()
      ..sort(_compareByDistance);

    _cache[key] = facilities;
    _cacheTimes[key] = DateTime.now();
    return facilities;
  }

  String buildQuery(
    LatLng center,
    double radiusMeters, {
    Set<OsmFacilityKind>? kinds,
  }) {
    final lat = center.latitude.toStringAsFixed(6);
    final lon = center.longitude.toStringAsFixed(6);
    final radius = radiusMeters.round();
    final requestedKinds = (kinds == null || kinds.isEmpty)
        ? OsmFacilityKind.values.toSet()
        : kinds;
    final filters = <String>[];
    if (requestedKinds.contains(OsmFacilityKind.hospital)) {
      filters.addAll([
        'nwr["amenity"="hospital"](around:$radius,$lat,$lon);',
        'nwr["healthcare"="hospital"](around:$radius,$lat,$lon);',
      ]);
    }
    if (requestedKinds.contains(OsmFacilityKind.clinic)) {
      filters.addAll([
        'nwr["amenity"="clinic"](around:$radius,$lat,$lon);',
        'nwr["healthcare"="clinic"](around:$radius,$lat,$lon);',
        'nwr["healthcare"="centre"](around:$radius,$lat,$lon);',
      ]);
    }
    if (requestedKinds.contains(OsmFacilityKind.pharmacy)) {
      filters.add('nwr["amenity"="pharmacy"](around:$radius,$lat,$lon);');
    }
    if (requestedKinds.contains(OsmFacilityKind.diagnostic)) {
      filters.addAll([
        'nwr["amenity"="laboratory"](around:$radius,$lat,$lon);',
        'nwr["healthcare"="laboratory"](around:$radius,$lat,$lon);',
        'nwr["healthcare"="diagnostic"](around:$radius,$lat,$lon);',
      ]);
    }

    return '[out:json][timeout:25];\n'
        '(\n'
        '${filters.map((f) => '  $f').join('\n')}\n'
        ');\n'
        'out center tags;';
  }

  List<OsmFacility> parseResponse(String body, {LatLng? origin}) {
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) return const <OsmFacility>[];
    final elements = decoded['elements'];
    if (elements is! List) return const <OsmFacility>[];

    final seen = <String>{};
    final facilities = <OsmFacility>[];
    for (final element in elements) {
      if (element is! Map<String, dynamic>) continue;
      final tags = element['tags'];
      if (tags is! Map) continue;

      final kind = _kindFromTags(tags);
      if (kind == null) continue;

      final latitude =
          _coordinate(element['lat']) ??
          _coordinate((element['center'] as Map?)?['lat']);
      final longitude =
          _coordinate(element['lon']) ??
          _coordinate((element['center'] as Map?)?['lon']);
      if (latitude == null || longitude == null) continue;

      final id = '${element['type'] ?? 'node'}-${element['id'] ?? ''}';
      if (!seen.add(id)) continue;

      final position = LatLng(latitude, longitude);
      final distanceMeters = origin == null
          ? null
          : distanceBetween(origin, position);

      facilities.add(
        OsmFacility(
          id: id,
          name: _nameFromTags(tags, kind),
          vicinity: _vicinityFromTags(tags),
          address: _addressFromTags(tags),
          phone: _phoneFromTags(tags),
          position: position,
          kind: kind,
          distanceMeters: distanceMeters,
        ),
      );
    }

    facilities.sort(_compareByDistance);
    return facilities;
  }

  static int _compareByDistance(OsmFacility a, OsmFacility b) {
    final da = a.distanceMeters ?? double.infinity;
    final db = b.distanceMeters ?? double.infinity;
    final byDistance = da.compareTo(db);
    if (byDistance != 0) return byDistance;
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  }

  static double distanceBetween(LatLng a, LatLng b) {
    const earthRadiusMeters = 6371000.0;
    final lat1 = _toRadians(a.latitude);
    final lat2 = _toRadians(b.latitude);
    final dLat = _toRadians(b.latitude - a.latitude);
    final dLon = _toRadians(b.longitude - a.longitude);
    final haversine =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
            math.cos(lat1) *
                math.cos(lat2) *
                math.sin(dLon / 2) *
                math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(haversine), math.sqrt(1 - haversine));
    return earthRadiusMeters * c;
  }

  static double _toRadians(double degrees) => degrees * (math.pi / 180);

  String _cacheKey(
    LatLng center,
    double radiusMeters,
    Set<OsmFacilityKind> kinds,
  ) {
    final kindKey = kinds.map((k) => k.name).toList()..sort();
    return '${center.latitude.toStringAsFixed(4)}:'
        '${center.longitude.toStringAsFixed(4)}:'
        '${radiusMeters.round()}:${kindKey.join(",")}';
  }

  double? _coordinate(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  OsmFacilityKind? _kindFromTags(Map tags) {
    final amenity = tags['amenity']?.toString().toLowerCase();
    final healthcare = tags['healthcare']?.toString().toLowerCase();
    final speciality = tags['healthcare:speciality']?.toString().toLowerCase();

    if (amenity == 'hospital' || healthcare == 'hospital') {
      return OsmFacilityKind.hospital;
    }
    if (amenity == 'clinic' ||
        healthcare == 'clinic' ||
        healthcare == 'centre' ||
        healthcare == 'center') {
      return OsmFacilityKind.clinic;
    }
    if (amenity == 'pharmacy') return OsmFacilityKind.pharmacy;
    if (amenity == 'laboratory' ||
        healthcare == 'laboratory' ||
        healthcare == 'diagnostic' ||
        speciality == 'laboratory' ||
        speciality == 'diagnostic') {
      return OsmFacilityKind.diagnostic;
    }
    return null;
  }

  String _nameFromTags(Map tags, OsmFacilityKind kind) {
    final name = tags['name']?.toString().trim();
    if (name != null && name.isNotEmpty) return name;
    final brand = tags['brand']?.toString().trim();
    if (brand != null && brand.isNotEmpty) return brand;
    final operator = tags['operator']?.toString().trim();
    if (operator != null && operator.isNotEmpty) return operator;
    return kind.label;
  }

  String _addressFromTags(Map tags) {
    final house = tags['addr:housenumber']?.toString().trim() ?? '';
    final street = tags['addr:street']?.toString().trim() ?? '';
    final locality = [
      tags['addr:neighbourhood']?.toString().trim() ?? '',
      tags['addr:suburb']?.toString().trim() ?? '',
      tags['addr:hamlet']?.toString().trim() ?? '',
    ].firstWhere((p) => p.isNotEmpty, orElse: () => '');
    final city = [
      tags['addr:city']?.toString().trim() ?? '',
      tags['addr:town']?.toString().trim() ?? '',
      tags['addr:village']?.toString().trim() ?? '',
      tags['addr:district']?.toString().trim() ?? '',
    ].firstWhere((p) => p.isNotEmpty, orElse: () => '');
    final state = tags['addr:state']?.toString().trim() ?? '';
    final postcode = tags['addr:postcode']?.toString().trim() ?? '';

    final streetLine = [house, street].where((p) => p.isNotEmpty).join(' ');
    final parts = <String>[
      streetLine,
      locality,
      city,
      state,
      postcode,
    ].where((p) => p.isNotEmpty).toList();
    if (parts.isNotEmpty) return parts.join(', ');

    final full = tags['addr:full']?.toString().trim();
    if (full != null && full.isNotEmpty) return full;
    return '';
  }

  String _vicinityFromTags(Map tags) {
    final address = _addressFromTags(tags);
    if (address.isNotEmpty) {
      final parts = address.split(',').map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
      if (parts.length <= 2) return address;
      return parts.take(3).join(', ');
    }
    final description = tags['description']?.toString().trim();
    if (description != null && description.isNotEmpty) return description;
    return 'Address not available';
  }

  String? _phoneFromTags(Map tags) {
    const keys = [
      'phone',
      'contact:phone',
      'telephone',
      'contact:telephone',
      'contact:mobile',
      'mobile',
    ];
    for (final key in keys) {
      final raw = tags[key]?.toString().trim();
      if (raw == null || raw.isEmpty) continue;
      final normalized = _normalizePhone(raw);
      if (normalized != null) return normalized;
    }
    return null;
  }

  String? _normalizePhone(String raw) {
    final parts = raw
        .split(RegExp(r'[;,]'))
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty);
    final first = parts.isEmpty ? raw.trim() : parts.first;
    final cleaned = first.replaceAll(RegExp(r'[^\d+]'), '');
    if (cleaned.replaceAll('+', '').length < 6) return null;
    return cleaned;
  }
}
