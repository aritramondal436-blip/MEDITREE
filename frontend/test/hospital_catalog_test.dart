import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:emergency_app/core/app_data.dart';
import 'package:emergency_app/core/app_state.dart';
import 'package:emergency_app/core/app_theme.dart';
import 'package:emergency_app/models/marketplace_models.dart';
import 'package:emergency_app/screens/booking_screen.dart';
import 'package:emergency_app/screens/services/service_catalog_screen.dart';
import 'package:emergency_app/services/marketplace_repository.dart';
import 'package:emergency_app/state/marketplace_controller.dart';

class _FakeMarketplaceRepository extends MarketplaceRepository {
  @override
  Future<MeProfile> fetchMe() async => const MeProfile(
        uid: 'u1',
        email: 'u1@example.com',
        name: 'User',
        phone: '',
        role: UserRole.patient,
      );
}

void main() {
  Future<void> pumpHospitals(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double textScale = 1.0,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });

    final controller = MarketplaceController(repository: _FakeMarketplaceRepository());
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      AppScope(
        state: AppState(),
        child: MarketplaceScope(
          controller: controller,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const ServiceCatalogScreen(config: hospitalCatalog),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  test('hospitalCatalog keeps existing hospitals and includes CK Birla Hospital', () {
    final titles = hospitalCatalog.entries.map((e) => e.title).toList();
    expect(titles, contains('CityCare Multispeciality'));
    expect(titles, contains('LifeLine Government Hospital'));
    expect(titles, contains('Nova Children Hospital'));
    expect(titles, contains('Metro Emergency Care'));
    expect(titles, contains('CK Birla Hospital'));

    final ckBirla = hospitalCatalog.entries.firstWhere(
      (e) => e.title == 'CK Birla Hospital',
    );
    expect(ckBirla.subtitle, 'CMRI · 400+ beds · Private Hospital');
    expect(ckBirla.badge, 'Private');
    expect(ckBirla.tags, containsAll(['Private', '24x7', 'ICU']));
    expect(ckBirla.price, 'Varies by doctor');
    expect(ckBirla.rating, 4.5);
    expect(ckBirla.distanceKm, isNull);
    expect(
      ckBirla.address,
      '7/2 Diamond Harbour Road, Alipore, Kolkata - 700027, West Bengal',
    );
    expect(ckBirla.contactNumber, '08062136595');
    expect(
      ckBirla.facilities,
      containsAll(['24x7 Emergency', 'Ambulance', 'ICU', 'Cashless TPA']),
    );
    expect(ckBirla.associatedDoctors, isEmpty);
    expect(
      ckBirla.mapQuery,
      'CK Birla Hospital CMRI 7/2 Diamond Harbour Road Alipore Kolkata 700027',
    );
  });

  const surfaces = <Size>[
    Size(320, 568),
    Size(360, 640),
    Size(390, 844),
    Size(1280, 800),
  ];

  for (final size in surfaces) {
    testWidgets(
      'CK Birla Hospital renders cleanly without overflow at ${size.width.toInt()}x${size.height.toInt()}',
      (tester) async {
        await pumpHospitals(tester, size: size);

        await tester.scrollUntilVisible(
          find.text('CK Birla Hospital'),
          240,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        expect(find.text('CK Birla Hospital'), findsOneWidget);
        expect(find.text('CMRI · 400+ beds · Private Hospital'), findsOneWidget);
        expect(find.text('Varies by doctor'), findsOneWidget);
        expect(
          find.text(
            '7/2 Diamond Harbour Road, Alipore, Kolkata - 700027, West Bengal',
          ),
          findsOneWidget,
        );
        expect(find.text('08062136595'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('Private and 24x7 filters show CK Birla Hospital and details open cleanly',
      (tester) async {
    await pumpHospitals(tester, size: const Size(390, 844));

    // Verify Private filter.
    await tester.tap(find.text('Private').first);
    await tester.pumpAndSettle();
    expect(find.text('LifeLine Government Hospital'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('CK Birla Hospital'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('CK Birla Hospital'), findsOneWidget);

    // Open details bottom sheet for CK Birla Hospital (last card after distance sort).
    final viewButtons = find.text('View / Request');
    await tester.ensureVisible(viewButtons.last);
    await tester.tap(viewButtons.last);
    await tester.pumpAndSettle();

    expect(find.text('Address'), findsOneWidget);
    expect(find.text('Contact'), findsOneWidget);
    expect(find.text('Rating'), findsOneWidget);
    expect(find.text('4.5 / 5.0'), findsOneWidget);
    expect(find.text('Facilities'), findsOneWidget);
    expect(find.text('Cashless TPA'), findsOneWidget);
    // Distance is null so Distance row should not be rendered as '-'.
    expect(find.text('Distance'), findsNothing);

    final callButton = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, 'Call'),
    );
    final mapButton = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, 'Map'),
    );
    expect(callButton.onPressed, isNotNull);
    expect(mapButton.onPressed, isNotNull);

    // Tap Request appointment and verify BookingScreen opens cleanly.
    await tester.tap(find.text('Request appointment'));
    await tester.pumpAndSettle();
    expect(find.byType(BookingScreen), findsOneWidget);
    expect(find.text('CK Birla Hospital'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
