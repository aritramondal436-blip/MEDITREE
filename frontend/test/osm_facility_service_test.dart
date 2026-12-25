import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';

import 'package:emergency_app/services/osm_facility_service.dart';

void main() {
  const center = LatLng(22.5726, 88.3639);

  test('buildQuery requests hospital tags from Overpass', () {
    final query = OsmFacilityService().buildQuery(
      center,
      4000,
      kinds: {OsmFacilityKind.hospital},
    );

    expect(query, contains('[out:json][timeout:25]'));
    expect(query, contains('around:4000,22.572600,88.363900'));
    expect(query, contains('amenity"="hospital'));
    expect(query, contains('healthcare"="hospital'));
    expect(query, isNot(contains('amenity"="pharmacy')));
    expect(query, contains('out center tags;'));
  });

  test('parseResponse extracts hospital details and sorts by distance', () {
    final payload = jsonEncode({
      'elements': [
        {
          'type': 'node',
          'id': 2,
          'lat': 22.60,
          'lon': 88.40,
          'tags': {
            'name': 'Far Hospital',
            'amenity': 'hospital',
            'addr:street': 'Far Road',
            'addr:city': 'Kolkata',
            'contact:phone': '+91 98765 43210',
          },
        },
        {
          'type': 'way',
          'id': 1,
          'center': {'lat': 22.5730, 'lon': 88.3640},
          'tags': {
            'name': 'Nearest Hospital',
            'healthcare': 'hospital',
            'addr:housenumber': '12',
            'addr:street': 'Main Road',
            'addr:suburb': 'Central',
            'addr:city': 'Kolkata',
            'phone': '033-1234-5678',
          },
        },
        {
          'type': 'node',
          'id': 3,
          'lat': 22.59,
          'lon': 88.39,
          'tags': {'amenity': 'cafe', 'name': 'Cafe'},
        },
      ],
    });

    final facilities = OsmFacilityService().parseResponse(payload, origin: center);

    expect(facilities, hasLength(2));
    expect(facilities.first.name, 'Nearest Hospital');
    expect(facilities.first.phone, '03312345678');
    expect(facilities.first.address, contains('Main Road'));
    expect(facilities.first.address, contains('Kolkata'));
    expect(facilities.first.distanceMeters, isNotNull);
    expect(facilities.first.distanceMeters!, lessThan(facilities.last.distanceMeters!));
    expect(facilities.last.name, 'Far Hospital');
    expect(facilities.last.phone, '+919876543210');
  });

  test('fetchNearby caches results until a forced refresh', () async {
    var requests = 0;
    final client = MockClient((request) async {
      requests++;
      return Response(
        '{"elements":[{"type":"node","id":1,"lat":22.58,"lon":88.37,"tags":{"name":"City Hospital","amenity":"hospital"}}]}',
        200,
      );
    });
    final service = OsmFacilityService(client: client);

    final first = await service.fetchNearby(
      center,
      kinds: {OsmFacilityKind.hospital},
    );
    final second = await service.fetchNearby(
      center,
      kinds: {OsmFacilityKind.hospital},
    );

    expect(first.single.name, 'City Hospital');
    expect(second.single.name, 'City Hospital');
    expect(requests, 1);

    await service.fetchNearby(
      center,
      forceRefresh: true,
      kinds: {OsmFacilityKind.hospital},
    );

    expect(requests, 2);
  });
}
