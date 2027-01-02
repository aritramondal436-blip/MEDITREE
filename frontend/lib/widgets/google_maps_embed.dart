import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'google_maps_embed_stub.dart'
    if (dart.library.js_interop) 'google_maps_embed_web.dart';

const double kDefaultMapLatitude = 22.5726;
const double kDefaultMapLongitude = 88.3639;

String googleMapsEmbedUrl(
  double latitude,
  double longitude, {
  int zoom = 16,
}) {
  return 'https://maps.google.com/maps?q=$latitude,$longitude&z=$zoom&output=embed';
}

String googleMapsSearchUrl(double latitude, double longitude) {
  return 'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude';
}

Future<void> openGoogleMapsLocation(
  BuildContext context,
  double latitude,
  double longitude,
) async {
  final uri = Uri.parse(googleMapsSearchUrl(latitude, longitude));
  try {
    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open Google Maps.')),
      );
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open Google Maps.')),
      );
    }
  }
}

class GoogleMapsEmbed extends StatelessWidget {
  const GoogleMapsEmbed({
    super.key,
    required this.latitude,
    required this.longitude,
    this.label,
    this.height = 220,
    this.borderRadius = 12,
    this.zoom = 16,
  });

  final double latitude;
  final double longitude;
  final String? label;
  final double height;
  final double borderRadius;
  final int zoom;

  @override
  Widget build(BuildContext context) {
    final viewType =
        'gmap-${latitude.toStringAsFixed(4)}-${longitude.toStringAsFixed(4)}';
    final embedUrl = googleMapsEmbedUrl(latitude, longitude, zoom: zoom);

    return buildGoogleMapsEmbedView(
      embedUrl: embedUrl,
      viewType: viewType,
      latitude: latitude,
      longitude: longitude,
      height: height,
      borderRadius: borderRadius,
      label: label,
      onOpenInGoogleMaps: () =>
          openGoogleMapsLocation(context, latitude, longitude),
    );
  }
}
