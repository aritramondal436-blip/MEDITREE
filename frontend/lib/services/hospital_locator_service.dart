import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/hospital.dart';

class HospitalServiceException implements Exception {
  const HospitalServiceException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Fetches hospitals around a point from the public Overpass API.
class HospitalLocatorService {
  HospitalLocatorService({
    http.Client? client,
    this.radiusMeters = 5000,
    this.timeout = const Duration(seconds: 30),
  }) : _client = client ?? http.Client();

  static const endpoint = 'https://overpass-api.de/api/interpreter';
  static const userAgent = 'MediTree/1.0 (com.meditree.app)';
  static const _distance = Distance(
    roundResult: false,
    calculator: Haversine(),
  );

  final http.Client _client;
  final double radiusMeters;
  final Duration timeout;

  String buildQuery(LatLng origin) {
    final lat = origin.latitude.toStringAsFixed(6);
    final lon = origin.longitude.toStringAsFixed(6);
    final radius = radiusMeters.round();
    final around = 'around:$radius,$lat,$lon';
    return '[out:json][timeout:25];\n'
        '(\n'
        '  node["amenity"="hospital"]($around);\n'
        '  way["amenity"="hospital"]($around);\n'
        '  relation["amenity"="hospital"]($around);\n'
        ');\n'
        'out center;';
  }

  Future<List<Hospital>> fetchNearbyHospitals(LatLng origin) async {
    final http.Response response;
    try {
      response = await _client
          .post(
            Uri.parse(endpoint),
            headers: const {
              'Accept': 'application/json',
              'User-Agent': userAgent,
            },
            body: {'data': buildQuery(origin)},
          )
          .timeout(timeout);
    } on TimeoutException {
      throw const HospitalServiceException(
        'The hospital search timed out. Check your connection and try again.',
      );
    } catch (_) {
      throw const HospitalServiceException(
        'Could not reach the hospital service. Check your connection and try again.',
      );
    }

    if (response.statusCode != 200) {
      throw HospitalServiceException(
        'The hospital service is unavailable right now (${response.statusCode}). Please try again.',
        statusCode: response.statusCode,
      );
    }

    return parseHospitals(response.body, origin);
  }

  List<Hospital> parseHospitals(String body, LatLng origin) {
    final dynamic decoded;
    try {
      decoded = jsonDecode(body);
    } catch (_) {
      throw const HospitalServiceException(
        'Received an unexpected response from the hospital service.',
      );
    }

    if (decoded is! Map<String, dynamic> || decoded['elements'] is! List) {
      throw const HospitalServiceException(
        'Received an unexpected response from the hospital service.',
      );
    }

    final elements = decoded['elements'] as List;
    final seen = <String>{};
    final hospitals = <Hospital>[];

    for (var index = 0; index < elements.length; index++) {
      final element = elements[index];
      if (element is! Map) continue;

      final tags = element['tags'];
      if (tags is! Map) continue;
      final amenity = tags['amenity']?.toString().trim().toLowerCase();
      if (amenity != 'hospital') continue;

      final center = element['center'];
      final latitude =
          _readCoordinate(element['lat']) ??
          (center is Map ? _readCoordinate(center['lat']) : null);
      final longitude =
          _readCoordinate(element['lon']) ??
          (center is Map ? _readCoordinate(center['lon']) : null);
      if (latitude == null ||
          longitude == null ||
          latitude < -90 ||
          latitude > 90 ||
          longitude < -180 ||
          longitude > 180) {
        continue;
      }

      final type = element['type']?.toString() ?? 'node';
      final idPart = element['id']?.toString() ?? 'index-$index';
      final id = '$type-$idPart';
      if (!seen.add(id)) continue;

      final rawName = tags['name']?.toString().trim();
      final name = (rawName == null || rawName.isEmpty)
          ? 'Unnamed Hospital'
          : rawName;
      final position = LatLng(latitude, longitude);
      final distanceKm = _distance.as(LengthUnit.Kilometer, origin, position);

      hospitals.add(
        Hospital(
          id: id,
          name: name,
          position: position,
          distanceKm: distanceKm,
        ),
      );
    }

    hospitals.sort((a, b) {
      final byDistance = a.distanceKm.compareTo(b.distanceKm);
      if (byDistance != 0) return byDistance;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return hospitals;
  }

  static double? _readCoordinate(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}

enum LocationError {
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  unavailable,
}

sealed class LocationResult {
  const LocationResult();
}

class LocationSuccess extends LocationResult {
  const LocationSuccess(this.position);

  final LatLng position;
}

class LocationFailure extends LocationResult {
  const LocationFailure(this.error, this.message);

  final LocationError error;
  final String message;
}

/// Resolves the user's current coordinates using geolocator.
class LocationService {
  const LocationService();

  Future<LocationResult> locate() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        return const LocationFailure(
          LocationError.serviceDisabled,
          'Location services are turned off. Enable them to find hospitals near you.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        return const LocationFailure(
          LocationError.permissionDenied,
          'MediTree needs location access to show hospitals around you.',
        );
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationFailure(
          LocationError.permissionDeniedForever,
          'Location permission is blocked. Enable it in settings to find nearby hospitals.',
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return LocationSuccess(LatLng(position.latitude, position.longitude));
    } on TimeoutException {
      return const LocationFailure(
        LocationError.unavailable,
        'Finding your location took too long. Make sure GPS is on and try again.',
      );
    } on LocationServiceDisabledException {
      return const LocationFailure(
        LocationError.serviceDisabled,
        'Location services are turned off. Enable them to find hospitals near you.',
      );
    } on PermissionDeniedException {
      return const LocationFailure(
        LocationError.permissionDenied,
        'MediTree needs location access to show hospitals around you.',
      );
    } catch (_) {
      return const LocationFailure(
        LocationError.unavailable,
        'Could not get your current location. Please try again.',
      );
    }
  }

  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();
}

/// Opens the device maps app for a hospital, falling back to Google Maps.
Future<bool> openDirections(Hospital hospital) async {
  final lat = hospital.position.latitude;
  final lng = hospital.position.longitude;
  final googleUri = Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'destination': '$lat,$lng',
    'travelmode': 'driving',
  });

  if (kIsWeb) {
    return launchUrl(googleUri, mode: LaunchMode.externalApplication);
  }

  final label = Uri.encodeComponent(hospital.name);
  final geoUri = Uri.parse('geo:$lat,$lng?q=$lat,$lng($label)');
  try {
    final opened = await launchUrl(
      geoUri,
      mode: LaunchMode.externalApplication,
    );
    if (opened) return true;
  } catch (_) {
    // Fall through to the web fallback below.
  }
  return launchUrl(googleUri, mode: LaunchMode.externalApplication);
}
