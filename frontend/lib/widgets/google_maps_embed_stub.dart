import 'package:flutter/material.dart';

import '../core/app_theme.dart';

Widget buildGoogleMapsEmbedView({
  required String embedUrl,
  required String viewType,
  required double latitude,
  required double longitude,
  required double height,
  required double borderRadius,
  required VoidCallback onOpenInGoogleMaps,
  String? label,
}) {
  final coordsText =
      '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';
  final displayLabel = (label ?? '').trim();

  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.aquaMist,
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.royal.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.location_on_rounded,
                color: AppColors.royal,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayLabel.isNotEmpty
                        ? displayLabel
                        : 'Live GPS location',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    coordsText,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: onOpenInGoogleMaps,
            icon: const Icon(Icons.map_rounded, size: 16),
            label: const Text(
              'Open in Google Maps',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 11),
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
