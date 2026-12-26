import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:emergency_app/core/app_theme.dart';
import 'package:emergency_app/widgets/nearby_care_map.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: child,
      ),
    ),
  );
}

Finder _inkWellForKey(Key key) {
  return find.descendant(of: find.byKey(key), matching: find.byType(InkWell));
}

void main() {
  testWidgets('renders nearby care categories and partner hospitals', (tester) async {
    await tester.pumpWidget(_wrap(const NearbyCareMapSection()));
    await tester.pumpAndSettle();

    expect(find.text('Find Nearby Care'), findsOneWidget);
    expect(find.text('Open trusted care around you in Google Maps'), findsOneWidget);
    expect(find.byKey(const Key('nearby-care-hospitals')), findsOneWidget);
    expect(find.byKey(const Key('nearby-care-clinics')), findsOneWidget);
    expect(find.byKey(const Key('nearby-care-pharmacies')), findsOneWidget);
    expect(find.byKey(const Key('nearby-care-diagnostics')), findsOneWidget);
    expect(find.text('Nearby Hospitals'), findsOneWidget);
    expect(find.text('Nearby Clinics'), findsOneWidget);
    expect(find.text('Nearby Pharmacies'), findsOneWidget);
    expect(find.text('Nearby Diagnostics'), findsOneWidget);

    expect(find.text('Partner Hospitals'), findsOneWidget);
    expect(find.text('Tata Medical Center'), findsOneWidget);
    expect(find.text(
      '14, MAR(E-W), DH Block (Newtown), Action Area I, New Town, Kolkata 700160',
    ), findsOneWidget);
    expect(find.text('033 6605 7000'), findsOneWidget);

    expect(find.text('Ohio Hospital & Medical Centre'), findsOneWidget);
    expect(find.text(
      'Service Road, Plot No. DG-6, Street Number 358, New Town, Kolkata 700156',
    ), findsOneWidget);
    expect(find.text('033 6602 6602'), findsOneWidget);

    expect(find.text('Sankara Nethralaya Newtown'), findsOneWidget);
    expect(find.text(
      'Premises No: 25-3333, Plot No. DJ16, DJ Block (Newtown), Action Area 1D, New Town, Kolkata 700107',
    ), findsOneWidget);
    expect(find.text('033 6657 6000'), findsOneWidget);

    expect(find.text('Open in Google Maps'), findsNWidgets(3));
    expect(find.text('Address not available'), findsNothing);
    expect(find.text('Phone not available'), findsNothing);
  });

  testWidgets('category cards, map actions, and phone actions are tappable', (tester) async {
    await tester.pumpWidget(_wrap(const NearbyCareMapSection()));
    await tester.pumpAndSettle();

    expect(tester.widget<InkWell>(_inkWellForKey(const Key('nearby-care-hospitals'))).onTap, isNotNull);
    expect(tester.widget<InkWell>(_inkWellForKey(const Key('nearby-care-clinics'))).onTap, isNotNull);
    expect(tester.widget<InkWell>(_inkWellForKey(const Key('nearby-care-pharmacies'))).onTap, isNotNull);
    expect(tester.widget<InkWell>(_inkWellForKey(const Key('nearby-care-diagnostics'))).onTap, isNotNull);

    expect(tester.widget<FilledButton>(find.byKey(const Key('open-maps-Tata Medical Center'))).onPressed, isNotNull);
    expect(tester.widget<FilledButton>(find.byKey(const Key('open-maps-Ohio Hospital & Medical Centre'))).onPressed, isNotNull);
    expect(tester.widget<FilledButton>(find.byKey(const Key('open-maps-Sankara Nethralaya Newtown'))).onPressed, isNotNull);

    expect(tester.widget<InkWell>(_inkWellForKey(const Key('partner-phone-Tata Medical Center'))).onTap, isNotNull);
    expect(tester.widget<InkWell>(_inkWellForKey(const Key('partner-phone-Ohio Hospital & Medical Centre'))).onTap, isNotNull);
    expect(tester.widget<InkWell>(_inkWellForKey(const Key('partner-phone-Sankara Nethralaya Newtown'))).onTap, isNotNull);
  });
}
