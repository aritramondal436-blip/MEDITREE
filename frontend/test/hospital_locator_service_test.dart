import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';

import 'package:emergency_app/services/hospital_locator_service.dart';

void main() {
  const origin = LatLng(22.5726, 88.3639);

  test('buildQuery searches hospitals within 5 km for all element types', () {
    final query = HospitalLocatorService().buildQuery(origin);

    expect(query, contains('[out:json][timeout:25]'));
    expect(query, contains('around:5000,22.572600,88.363900'));
    expect(query, contains('node["amenity"="hospital"]'));
    expect(query, contains('way["amenity"="hospital"]'));
    expect(query, contains('relation["amenity"="hospital"]'));
    expect(query, endsWith('out center;'));
  });

  test('parseHospitals handles nodes, way/relation centers and fallbacks', () {
    final payload = jsonEncode({
      'elements': [
        {
          'type': 'node',
          'id': 3,
          'lat': 22.64,
          'lon': 88.44,
          'tags': {'amenity': 'hospital', 'name': 'Far Hospital'},
        },
        {
          'type': 'way',
          'id': 2,
          'center': {'lat': 22.5728, 'lon': 88.3640},
          'tags': {'amenity': 'hospital', 'name': 'Nearest Hospital'},
        },
        {
          'type': 'relation',
          'id': 1,
          'center': {'lat': 22.60, 'lon': 88.39},
          'tags': {'amenity': 'hospital'},
        },
        {
          'type': 'node',
          'id': 4,
          'lat': 22.58,
          'lon': 88.37,
          'tags': {'amenity': 'clinic', 'name': 'Not a Hospital'},
        },
        {
          'type': 'way',
          'id': 5,
          'tags': {'amenity': 'hospital', 'name': 'No Coordinates'},
        },
      ],
    });

    final hospitals = HospitalLocatorService().parseHospitals(payload, origin);

    expect(hospitals, hasLength(3));
    expect(hospitals.first.id, 'way-2');
    expect(hospitals.first.name, 'Nearest Hospital');
    expect(hospitals.first.distanceKm, lessThan(0.1));
    expect(hospitals[1].id, 'relation-1');
    expect(hospitals[1].name, 'Unnamed Hospital');
    expect(hospitals.last.id, 'node-3');
    expect(hospitals.last.distanceKm, greaterThan(hospitals[1].distanceKm));
  });

  test('parseHospitals uses Haversine distance in kilometres', () {
    final payload = jsonEncode({
      'elements': [
        {
          'type': 'node',
          'id': 1,
          'lat': 22.5826,
          'lon': 88.3639,
          'tags': {'amenity': 'hospital', 'name': 'One Tenth Degree North'},
        },
      ],
    });
    final hospitals = HospitalLocatorService().parseHospitals(payload, origin);
    // ~1.1 km for 0.01 degrees of latitude.
    expect(hospitals.single.distanceKm, closeTo(1.11, 0.05));
  });

  test(
    'fetchNearbyHospitals posts query and returns sorted hospitals',
    () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response(
          jsonEncode({
            'elements': [
              {
                'type': 'node',
                'id': 1,
                'lat': 22.62,
                'lon': 88.40,
                'tags': {'amenity': 'hospital', 'name': 'Far'},
              },
              {
                'type': 'node',
                'id': 2,
                'lat': 22.5730,
                'lon': 88.3640,
                'tags': {'amenity': 'hospital', 'name': 'Near'},
              },
            ],
          }),
          200,
        );
      });

      final hospitals = await HospitalLocatorService(client: client)
          .fetchNearbyHospitals(origin);

      expect(captured.method, 'POST');
      expect(captured.url.toString(), HospitalLocatorService.endpoint);
      expect(captured.body, contains('amenity'));
      expect(hospitals.map((h) => h.name), ['Near', 'Far']);
    },
  );

  test('fetchNearbyHospitals throws readable error on failure', () async {
    final client = MockClient((_) async => http.Response('busy', 503));

    await expectLater(
      HospitalLocatorService(client: client).fetchNearbyHospitals(origin),
      throwsA(
        isA<HospitalServiceException>().having(
          (e) => e.statusCode,
          'statusCode',
          503,
        ),
      ),
    );
  });

  test('parseHospitals rejects malformed payloads', () {
    expect(
      () => HospitalLocatorService().parseHospitals('not json', origin),
      throwsA(isA<HospitalServiceException>()),
    );
  });
}
