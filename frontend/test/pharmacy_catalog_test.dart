import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:emergency_app/core/app_data.dart';
import 'package:emergency_app/core/app_state.dart';
import 'package:emergency_app/core/app_theme.dart';
import 'package:emergency_app/models/marketplace_models.dart';
import 'package:emergency_app/screens/services/service_catalog_screen.dart';
import 'package:emergency_app/services/marketplace_repository.dart';
import 'package:emergency_app/state/marketplace_controller.dart';

class _FakePharmacyRepository extends MarketplaceRepository {
  _FakePharmacyRepository(this.listings);

  List<ServiceListing> listings;
  int fetchCount = 0;

  @override
  Future<MeProfile> fetchMe() async => const MeProfile(
        uid: 'u1',
        email: 'u1@example.com',
        name: 'Test Patient',
        phone: '9999999999',
        role: UserRole.patient,
      );

  @override
  Future<List<ServiceListing>> getMarketplaceListings({String? type}) async {
    fetchCount++;
    return listings;
  }
}

void main() {
  Future<void> pumpPharmacy(
    WidgetTester tester, {
    required _FakePharmacyRepository repository,
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = MarketplaceController(repository: repository);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      AppScope(
        state: AppState(),
        child: MarketplaceScope(
          controller: controller,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const ServiceCatalogScreen(config: pharmacyCatalog),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('renders rich live listing cards without demo catalog section', (
    tester,
  ) async {
    final repo = _FakePharmacyRepository([
      const ServiceListing(
        id: 'med-1',
        providerId: 'prov-1',
        providerType: ProviderType.pharmacy,
        title: 'Dolo 650 Live',
        description: 'Fast fever and pain relief - strip of 15',
        price: '200',
        active: true,
        metadata: {
          'rating': 4.8,
          'requiresPrescription': false,
          'category': 'Fever',
        },
      ),
      const ServiceListing(
        id: 'med-2',
        providerId: 'prov-1',
        providerType: ProviderType.pharmacy,
        title: 'Vitamin C Chewable',
        description: '',
        price: 'Rs. 149.5',
        active: false,
      ),
    ]);

    await pumpPharmacy(tester, repository: repo, size: const Size(320, 568));

    expect(find.text('Live marketplace listings'), findsOneWidget);
    expect(find.text('Sample local catalog (demo)'), findsNothing);
    // Demo item must not appear.
    expect(find.text('Paracetamol 650 mg'), findsNothing);

    // First listing: rating shown, formatted price, explicit Rx flag, active status.
    expect(find.text('Dolo 650 Live'), findsOneWidget);
    expect(find.text('₹200'), findsOneWidget);
    expect(find.text('4.8'), findsOneWidget);
    expect(find.text('Available / In stock'), findsOneWidget);
    expect(find.text('No prescription required'), findsOneWidget);
    expect(find.text('In stock'), findsOneWidget);
    expect(find.text('View / Order'), findsNWidgets(2));

    // Second listing: fallback copy, no fake rating, unavailable status.
    await tester.scrollUntilVisible(
      find.text('Vitamin C Chewable'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(find.text('Vitamin C Chewable'), findsOneWidget);
    expect(find.text('₹149.50'), findsOneWidget);
    expect(
      find.text('Consult a physician or pharmacist before use.'),
      findsOneWidget,
    );
    expect(find.text('Currently unavailable'), findsOneWidget);
    expect(find.text('Prescription check at checkout'), findsOneWidget);
    expect(find.text('Unavailable'), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsOneWidget);

    // Scroll back up to the filter pills, then filter live listings by Fever.
    await tester.drag(find.byType(ListView).first, const Offset(0, 400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fever').first);
    await tester.pumpAndSettle();
    expect(find.text('Dolo 650 Live'), findsOneWidget);
    expect(find.text('Vitamin C Chewable'), findsNothing);

    // Tapping View / Order opens the existing live order dialog.
    await tester.tap(find.text('View / Order').first);
    await tester.pumpAndSettle();
    expect(find.text('Place order'), findsOneWidget);
    expect(find.text('Attach Prescription (optional)'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('shows clean empty state with Retry button when no live medicines', (
    tester,
  ) async {
    final repo = _FakePharmacyRepository([]);
    await pumpPharmacy(tester, repository: repo);

    expect(find.text('No live medicines available right now'), findsOneWidget);
    expect(find.text('Sample local catalog (demo)'), findsNothing);
    expect(find.text('Paracetamol 650 mg'), findsNothing);
    expect(repo.fetchCount, 1);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(repo.fetchCount, 2);
    expect(tester.takeException(), isNull);
  });
}
