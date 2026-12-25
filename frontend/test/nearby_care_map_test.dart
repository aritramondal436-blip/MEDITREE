import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';

import 'package:emergency_app/core/app_theme.dart';
import 'package:emergency_app/services/osm_facility_service.dart';
import 'package:emergency_app/widgets/nearby_care_map.dart';

Position _position(double lat, double lon) => Position(
      latitude: lat,
      longitude: lon,
      timestamp: DateTime(2026, 1, 1),
      accuracy: 5,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(
      body: SingleChildScrollView(child: child),
    ),
  );
}

void main() {
  testWidgets('loads nearby hospitals, shows nearest first and details', (tester) async {
    final client = MockClient((request) async {
      return Response('''{
        "elements":[
          {"type":"node","id":2,"lat":22.5900,"lon":88.3900,"tags":{"name":"Far Care Hospital","amenity":"hospital","addr:street":"Lake Road","addr:city":"Kolkata","phone":"+91 99999 00000"}},
          {"type":"node","id":1,"lat":22.5728,"lon":88.3640,"tags":{"name":"Nearest City Hospital","amenity":"hospital","addr:housenumber":"10","addr:street":"Park Street","addr:city":"Kolkata","contact:phone":"+91 88888 11111"}}
        ]
      }''', 200);
    });

    await tester.pumpWidget(
      _wrap(
        NearbyCareMapSection(
          facilityService: OsmFacilityService(client: client),
          positionProvider: () async => _position(22.5726, 88.3639),
          initiallyExpanded: true,
          showViewAllButton: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nearest City Hospital'), findsWidgets);
    expect(find.text('Far Care Hospital'), findsWidgets);
    expect(find.byKey(const Key('nearby-hospital-count')), findsOneWidget);
    expect(find.textContaining('2 hospitals found nearby'), findsOneWidget);
    expect(find.byKey(const Key('nearest-badge-node-1')), findsOneWidget);
    expect(find.byKey(const Key('selected-hospital-card')), findsOneWidget);
    expect(find.textContaining('Park Street'), findsWidgets);
    expect(find.text('+918888811111'), findsOneWidget);
    expect(find.byKey(const Key('navigate-hospital-button')), findsOneWidget);

    // Tap the far hospital and verify selection updates.
    await tester.tap(find.text('Far Care Hospital').first);
    await tester.pumpAndSettle();
    expect(find.text('+919999900000'), findsOneWidget);
  });

  testWidgets('shows empty state when no hospitals found', (tester) async {
    final client = MockClient((_) async => Response('{"elements":[]}', 200));

    await tester.pumpWidget(
      _wrap(
        NearbyCareMapSection(
          facilityService: OsmFacilityService(client: client),
          positionProvider: () async => _position(22.5726, 88.3639),
          showViewAllButton: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('nearby-places-message')), findsOneWidget);
    expect(find.textContaining('No hospitals found'), findsOneWidget);
  });

  testWidgets('shows permission denied message and enable action', (tester) async {
    final client = MockClient((_) async => Response('{"elements":[]}', 200));

    await tester.pumpWidget(
      _wrap(
        NearbyCareMapSection(
          facilityService: OsmFacilityService(client: client),
          positionProvider: () async => throw PermissionDeniedException('denied'),
          showViewAllButton: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Could not get your current location'), findsOneWidget);
    expect(find.byKey(const Key('enable-location-button')), findsOneWidget);
  });

  testWidgets('uses fallback location and queries Overpass when geolocation fails', (tester) async {
    final queries = <String>[];
    final client = MockClient((request) async {
      queries.add(Uri.splitQueryString(request.body)['data'] ?? '');
      return Response(
        '{"elements":[{"type":"node","id":1,"lat":22.5730,"lon":88.3640,"tags":{"name":"Fallback Hospital","amenity":"hospital"}}]}',
        200,
      );
    });

    await tester.pumpWidget(
      _wrap(
        NearbyCareMapSection(
          facilityService: OsmFacilityService(client: client),
          positionProvider: () async => throw Exception('TimeoutException'),
          allowFallback: true,
          showViewAllButton: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(queries, hasLength(1));
    expect(queries.single, contains('around:5000,22.572600,88.363900'));
    expect(find.textContaining('1 hospital found nearby'), findsOneWidget);
    expect(find.text('Fallback Hospital'), findsWidgets);
    expect(find.byKey(const Key('fallback-location-button')), findsOneWidget);
    expect(find.text('Search this area'), findsOneWidget);
  });

  testWidgets('Allow location access re-requests position and fetches places', (tester) async {
    var attempts = 0;
    final queries = <String>[];
    final client = MockClient((request) async {
      queries.add(Uri.splitQueryString(request.body)['data'] ?? '');
      return Response(
        '{"elements":[{"type":"node","id":1,"lat":22.5730,"lon":88.3640,"tags":{"name":"City Hospital","amenity":"hospital"}}]}',
        200,
      );
    });

    await tester.pumpWidget(
      _wrap(
        NearbyCareMapSection(
          facilityService: OsmFacilityService(client: client),
          positionProvider: () async {
            attempts++;
            if (attempts == 1) throw Exception('denied');
            return _position(22.5726, 88.3639);
          },
          showViewAllButton: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(attempts, 1);
    expect(queries, isEmpty);
    expect(find.byKey(const Key('enable-location-button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('enable-location-button')));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(queries, hasLength(1));
    expect(queries.single, contains('around:5000,22.572600,88.363900'));
    expect(find.textContaining('1 hospital found nearby'), findsOneWidget);
    expect(find.byKey(const Key('fallback-location-button')), findsNothing);
  });

  testWidgets('category chip updates Overpass query and list', (tester) async {
    final queries = <String>[];
    final client = MockClient((request) async {
      queries.add(Uri.splitQueryString(request.body)['data'] ?? '');
      return Response(
        '{"elements":[{"type":"node","id":1,"lat":22.5730,"lon":88.3640,"tags":{"name":"City Pharmacy","amenity":"pharmacy"}}]}',
        200,
      );
    });

    await tester.pumpWidget(
      _wrap(
        NearbyCareMapSection(
          facilityService: OsmFacilityService(client: client),
          positionProvider: () async => _position(22.5726, 88.3639),
          showViewAllButton: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(queries.single, contains('amenity"="hospital'));

    await tester.tap(find.text('Pharmacies'));
    await tester.pumpAndSettle();

    expect(queries, hasLength(2));
    expect(queries.last, contains('amenity"="pharmacy'));
    expect(queries.last, contains('amenity"="hospital'));
    expect(find.text('City Pharmacy'), findsWidgets);
    expect(find.textContaining('1 hospital found nearby'), findsOneWidget);
  });
}
