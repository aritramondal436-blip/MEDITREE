import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';

import 'package:emergency_app/core/app_theme.dart';
import 'package:emergency_app/models/hospital.dart';
import 'package:emergency_app/screens/nearby_hospitals_screen.dart';
import 'package:emergency_app/services/hospital_locator_service.dart';

Widget _wrap(Widget child) {
  return MaterialApp(theme: AppTheme.light, home: child);
}

String _payload() => jsonEncode({
  'elements': [
    {
      'type': 'node',
      'id': 2,
      'lat': 22.62,
      'lon': 88.40,
      'tags': {'amenity': 'hospital', 'name': 'Far Hospital'},
    },
    {
      'type': 'node',
      'id': 1,
      'lat': 22.5728,
      'lon': 88.3640,
      'tags': {'amenity': 'hospital', 'name': 'Near Hospital'},
    },
  ],
});

void main() {
  testWidgets('loads sorted hospitals, selects one and opens directions', (
    tester,
  ) async {
    final client = MockClient((_) async => http.Response(_payload(), 200));
    Hospital? openedFor;

    await tester.pumpWidget(
      _wrap(
        NearbyHospitalsScreen(
          hospitalService: HospitalLocatorService(client: client),
          locationLoader: () async =>
              const LocationSuccess(LatLng(22.5726, 88.3639)),
          directionsOpener: (hospital) async {
            openedFor = hospital;
            return true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('nearby-hospital-count')), findsOneWidget);
    expect(find.text('2 found'), findsOneWidget);
    expect(find.byKey(const Key('user-location-marker')), findsOneWidget);
    expect(find.byKey(const Key('hospital-marker-node-1')), findsOneWidget);
    expect(find.text('Near Hospital'), findsOneWidget);
    expect(find.text('Far Hospital'), findsOneWidget);
    expect(find.text('0.02 km'), findsOneWidget);
    expect(find.byKey(const Key('hospital-directions-button')), findsNothing);

    await tester.ensureVisible(
      find.byKey(const Key('hospital-list-item-node-2')),
    );
    await tester.tap(find.byKey(const Key('hospital-list-item-node-2')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('selected-hospital-card')), findsOneWidget);
    expect(find.byKey(const Key('hospital-directions-button')), findsOneWidget);
    expect(find.byKey(const Key('hospital-marker-node-2')), findsOneWidget);

    await tester.tap(find.byKey(const Key('hospital-directions-button')));
    await tester.pumpAndSettle();

    expect(openedFor?.id, 'node-2');
    expect(openedFor?.name, 'Far Hospital');
  });

  testWidgets('shows retry UI when location permission is denied', (
    tester,
  ) async {
    final client = MockClient((_) async => http.Response(_payload(), 200));
    var calls = 0;

    await tester.pumpWidget(
      _wrap(
        NearbyHospitalsScreen(
          hospitalService: HospitalLocatorService(client: client),
          locationLoader: () async {
            calls++;
            if (calls == 1) {
              return const LocationFailure(
                LocationError.permissionDenied,
                'Location permission is needed.',
              );
            }
            return const LocationSuccess(LatLng(22.5726, 88.3639));
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Location permission needed'), findsOneWidget);
    expect(find.byKey(const Key('hospital-locator-retry')), findsOneWidget);
    expect(find.byKey(const Key('hospital-locator-settings')), findsOneWidget);

    await tester.tap(find.byKey(const Key('hospital-locator-retry')));
    await tester.pumpAndSettle();

    expect(calls, 2);
    expect(find.text('Near Hospital'), findsOneWidget);
  });

  testWidgets('shows location-disabled state with settings and retry', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        NearbyHospitalsScreen(
          locationLoader: () async => const LocationFailure(
            LocationError.serviceDisabled,
            'Location services are turned off.',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Location services are off'), findsOneWidget);
    expect(find.byKey(const Key('hospital-locator-retry')), findsOneWidget);
    expect(find.byKey(const Key('hospital-locator-settings')), findsOneWidget);
  });

  testWidgets('shows Overpass error and recovers on retry', (tester) async {
    var calls = 0;
    final client = MockClient((_) async {
      calls++;
      if (calls == 1) return http.Response('busy', 503);
      return http.Response(_payload(), 200);
    });

    await tester.pumpWidget(
      _wrap(
        NearbyHospitalsScreen(
          hospitalService: HospitalLocatorService(client: client),
          locationLoader: () async =>
              const LocationSuccess(LatLng(22.5726, 88.3639)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not load hospitals'), findsOneWidget);
    await tester.tap(find.byKey(const Key('hospital-locator-retry')));
    await tester.pumpAndSettle();

    expect(find.text('Near Hospital'), findsOneWidget);
    expect(find.text('2 found'), findsOneWidget);
  });

  testWidgets('shows empty state when no hospitals are returned', (
    tester,
  ) async {
    final client = MockClient(
      (_) async => http.Response('{"elements":[]}', 200),
    );

    await tester.pumpWidget(
      _wrap(
        NearbyHospitalsScreen(
          hospitalService: HospitalLocatorService(client: client),
          locationLoader: () async =>
              const LocationSuccess(LatLng(22.5726, 88.3639)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('nearby-hospitals-empty')), findsOneWidget);
    expect(find.textContaining('No hospitals found'), findsOneWidget);
    expect(find.byKey(const Key('user-location-marker')), findsOneWidget);
  });
}
