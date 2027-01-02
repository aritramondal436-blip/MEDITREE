import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import '../core/app_theme.dart';

final Set<String> _registeredGoogleMapsViewTypes = <String>{};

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
  if (_registeredGoogleMapsViewTypes.add(viewType)) {
    ui_web.platformViewRegistry.registerViewFactory(
      viewType,
      (int viewId) {
        final iframe = web.HTMLIFrameElement()
          ..src = embedUrl
          ..style.border = '0'
          ..style.width = '100%'
          ..style.height = '100%'
          ..style.display = 'block'
          ..style.borderRadius = '${borderRadius.round()}px'
          ..allowFullscreen = true
          ..setAttribute('loading', 'lazy')
          ..setAttribute('referrerpolicy', 'no-referrer-when-downgrade');
        return iframe;
      },
    );
  }

  final coordsText =
      '${latitude.toStringAsFixed(5)}, ${longitude.toStringAsFixed(5)}';

  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Container(
          height: height,
          width: double.infinity,
          decoration: const BoxDecoration(
            color: AppColors.aquaMist,
          ),
          child: HtmlElementView(
            key: ValueKey<String>(viewType),
            viewType: viewType,
          ),
        ),
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          const Icon(
            Icons.location_on_outlined,
            size: 15,
            color: AppColors.royal,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              coordsText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton.icon(
            onPressed: onOpenInGoogleMaps,
            icon: const Icon(Icons.open_in_new_rounded, size: 14),
            label: const Text('Open in Google Maps'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.royal,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    ],
  );
}
