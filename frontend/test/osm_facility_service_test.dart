import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';

import 'package:emergency_app/services/osm_facility_service.dart';

void main() {
  const center = LatLng(22.5726, 88.3639);

  test('buildQuery requests nearby healthcare tags from Overpass', () {
    final query = OsmFacilityService().buildQuery(center, 4000);

    expect(query, contains('[out:json][timeout:25]'));
    expect(query, contains('around:4000,22.572600,88.363900'));
    expect(query, contains('amenity"="hospital'));
    expect(query, contains('amenity"="clinic'));
    expect(query, contains('amenity"="pharmacy'));
    expect(query, contains('healthcare"="laboratory'));
    expect(query, contains('out center 100;'));
  });

  test('parseResponse extracts supported facilities from OSM elements', () {
    final payload = jsonEncode({
      'elements': [
        {
          'type': 'node',
          'id': 1,
          'lat': 22.58,
          'lon': 88.37,
          'tags': {
            'name': 'City Hospital',
            'amenity': 'hospital',
            'addr:street': 'MG Road',
            'addr:city': 'Kolkata',
          },
        },
        {
          'type': 'way',
          'id': 2,
          'center': {'lat': 22.59, 'lon': 88.38},
          'tags': {'name': 'Care Clinic', 'healthcare': 'clinic'},
        },
        {
          'type': 'node',
          'id': 3,
          'lat': 22.6,
          'lon': 88.39,
          'tags': {'amenity': 'cafe', 'name': 'Cafe'},
        },
      ],
    });

    final facilities = OsmFacilityService().parseResponse(payload);

    expect(facilities, hasLength(2));
    expect(facilities.first.name, 'City Hospital');
    expect(facilities.first.vicinity, 'MG Road, Kolkata');
    expect(facilities.first.kind, OsmFacilityKind.hospital);
    expect(facilities.last.kind, OsmFacilityKind.clinic);
  });

  test('fetchNearby caches results until a forced refresh', () async {
    var requests = 0;
    final client = MockClient((request) async {
      requests++;
      return Response('{"elements":[]}', 200);
    });
    final service = OsmFacilityService(client: client);

    await service.fetchNearby(center);
    await service.fetchNearby(center);

    expect(requests, 1);

    await service.fetchNearby(center, forceRefresh: true);

    expect(requests, 2);
  });
}
