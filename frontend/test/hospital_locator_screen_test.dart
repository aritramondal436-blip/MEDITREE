import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:emergency_app/core/app_theme.dart';
import 'package:emergency_app/screens/nearby_hospitals_screen.dart';
import 'package:emergency_app/widgets/nearby_care_map.dart';

Widget _wrap(Widget child) {
  return MaterialApp(theme: AppTheme.light, home: child);
}

void main() {
  testWidgets('renders nearby hospitals screen with map section', (tester) async {
    await tester.pumpWidget(_wrap(const NearbyHospitalsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Nearby Hospitals'), findsOneWidget);
    expect(find.byType(NearbyCareMapSection), findsOneWidget);
    expect(find.byKey(const Key('nearby-care-title')), findsOneWidget);
    expect(find.text('Open Google Maps to find care near you'), findsOneWidget);
    expect(find.byKey(const Key('find-nearby-care-heading')), findsOneWidget);
    expect(find.byKey(const Key('live-location-card')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
