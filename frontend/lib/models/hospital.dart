import 'package:latlong2/latlong.dart';

/// A hospital returned by the Overpass API, already measured from the user.
class Hospital {
  const Hospital({
    required this.id,
    required this.name,
    required this.position,
    required this.distanceKm,
  });

  final String id;
  final String name;
  final LatLng position;
  final double distanceKm;

  String get distanceLabel {
    final decimals = distanceKm < 10 ? 2 : 1;
    return '${distanceKm.toStringAsFixed(decimals)} km';
  }
}
