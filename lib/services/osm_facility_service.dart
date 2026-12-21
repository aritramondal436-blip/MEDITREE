import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

enum OsmFacilityKind { hospital, clinic, pharmacy, diagnostic }

class OsmFacility {
  const OsmFacility({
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
  final OsmFacilityKind kind;
}

class OsmFacilityService {
  OsmFacilityService({http.Client? client}) : _client = client ?? http.Client();

  static const endpoint = 'https://overpass-api.de/api/interpreter';
  static const userAgent = 'MediCare/1.0 (com.healthcare.emergency_app)';
  static const cacheDuration = Duration(minutes: 5);

  final http.Client _client;
  final Map<String, List<OsmFacility>> _cache = {};
  final Map<String, DateTime> _cacheTimes = {};

  Future<List<OsmFacility>> fetchNearby(
    LatLng center, {
    double radiusMeters = 4000,
    bool forceRefresh = false,
  }) async {
    final key = _cacheKey(center, radiusMeters);
    final cachedAt = _cacheTimes[key];
    if (!forceRefresh &&
        cachedAt != null &&
        DateTime.now().difference(cachedAt) < cacheDuration) {
      return _cache[key] ?? const <OsmFacility>[];
    }

    final headers = <String, String>{
      'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8',
      'Accept': 'application/json',
    };
    if (!kIsWeb) {
      headers['User-Agent'] = userAgent;
    }

    final response = await _client
        .post(
          Uri.parse(endpoint),
          headers: headers,
          body: {'data': buildQuery(center, radiusMeters)},
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw Exception('Overpass request failed (${response.statusCode})');
    }

    final facilities = parseResponse(response.body);
    _cache[key] = facilities;
    _cacheTimes[key] = DateTime.now();
    return facilities;
  }

  String buildQuery(LatLng center, double radiusMeters) {
    final lat = center.latitude.toStringAsFixed(6);
    final lon = center.longitude.toStringAsFixed(6);
    final radius = radiusMeters.round();
    return '[out:json][timeout:25];\n'
        '(\n'
        '  nwr["amenity"="hospital"](around:$radius,$lat,$lon);\n'
        '  nwr["healthcare"="hospital"](around:$radius,$lat,$lon);\n'
        '  nwr["amenity"="clinic"](around:$radius,$lat,$lon);\n'
        '  nwr["healthcare"="clinic"](around:$radius,$lat,$lon);\n'
        '  nwr["healthcare"="centre"](around:$radius,$lat,$lon);\n'
        '  nwr["amenity"="pharmacy"](around:$radius,$lat,$lon);\n'
        '  nwr["amenity"="laboratory"](around:$radius,$lat,$lon);\n'
        '  nwr["healthcare"="laboratory"](around:$radius,$lat,$lon);\n'
        '  nwr["healthcare"="diagnostic"](around:$radius,$lat,$lon);\n'
        ');\n'
        'out center 100;';
  }

  List<OsmFacility> parseResponse(String body) {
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

      facilities.add(
        OsmFacility(
          id: id,
          name: _nameFromTags(tags),
          vicinity: _vicinityFromTags(tags),
          position: LatLng(latitude, longitude),
          kind: kind,
        ),
      );
    }
    return facilities;
  }

  String _cacheKey(LatLng center, double radiusMeters) {
    return '${center.latitude.toStringAsFixed(3)}:'
        '${center.longitude.toStringAsFixed(3)}:${radiusMeters.round()}';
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

  String _nameFromTags(Map tags) {
    final name = tags['name']?.toString().trim();
    if (name != null && name.isNotEmpty) return name;
    final brand = tags['brand']?.toString().trim();
    if (brand != null && brand.isNotEmpty) return brand;
    return 'Healthcare facility';
  }

  String _vicinityFromTags(Map tags) {
    final parts = <String>[
      tags['addr:housenumber']?.toString().trim() ?? '',
      tags['addr:street']?.toString().trim() ?? '',
      tags['addr:suburb']?.toString().trim() ?? '',
      tags['addr:city']?.toString().trim() ?? '',
    ].where((part) => part.isNotEmpty).toList();
    if (parts.isNotEmpty) return parts.join(', ');

    final description = tags['description']?.toString().trim();
    if (description != null && description.isNotEmpty) return description;
    return 'Nearby';
  }
}
