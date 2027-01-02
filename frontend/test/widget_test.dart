import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:emergency_app/core/app_state.dart';
import 'package:emergency_app/core/app_theme.dart';
import 'package:emergency_app/screens/main_shell.dart';
import 'package:emergency_app/widgets/app_bottom_nav.dart';
import 'package:emergency_app/widgets/benefits_strip.dart';
import 'package:emergency_app/widgets/home_header.dart';

void main() {
  const phoneSmall = Size(360, 640);
  const phoneLarge = Size(390, 844);

  const surfaces = <(Size, double)>[
    (Size(320, 568), 1.0),
    (Size(320, 568), 1.3),
    (Size(320, 568), 2.0),
    (phoneSmall, 1.0),
    (phoneSmall, 1.3),
    (phoneSmall, 2.0),
    (phoneLarge, 1.0),
    (phoneLarge, 1.3),
    (phoneLarge, 2.0),
    (Size(844, 390), 1.0),
    (Size(844, 390), 1.3),
  ];

  Future<void> configureSurface(
    WidgetTester tester, {
    required Size size,
    double textScale = 1.0,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
  }

  void resetSurface(WidgetTester tester) {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  }

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      AppScope(
        state: AppState(),
        child: MaterialApp(
          theme: AppTheme.light,
          debugShowCheckedModeBanner: false,
          home: const MainShell(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> disposeApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  }

  for (final (size, scale) in surfaces) {
    final width = size.width.toInt();
    final height = size.height.toInt();
    testWidgets(
      'home lays out without overflow at ${width}x$height @ ${scale}x text',
      (tester) async {
        await configureSurface(tester, size: size, textScale: scale);
        addTearDown(() => resetSurface(tester));

        await pumpApp(tester);

        expect(tester.takeException(), isNull);
        expect(find.text('Welcome Back,'), findsOneWidget);
        expect(find.text('Your Health,\nOur Priority'), findsOneWidget);
        expect(find.text('Our Services'), findsOneWidget);
        expect(find.text('Quick Booking'), findsOneWidget);
        expect(find.text('Verified Doctors'), findsOneWidget);
        expect(find.text('Secure Reports'), findsOneWidget);
        expect(find.text('24x7 Support'), findsOneWidget);

        await disposeApp(tester);
      },
    );
  }

  testWidgets('content clears the bottom nav when scrolled to the end', (
    tester,
  ) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    await pumpApp(tester);

    final navRect = tester.getRect(find.byType(AppBottomNav));
    await tester.scrollUntilVisible(
      find.byType(BenefitsStrip),
      280,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    final trustRect = tester.getRect(find.byType(BenefitsStrip));
    expect(trustRect.bottom, lessThanOrEqualTo(navRect.top + 0.5));
    expect(tester.takeException(), isNull);

    await disposeApp(tester);
  });

  testWidgets('center + overlaps the bottom bar', (tester) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    await pumpApp(tester);

    final navRect = tester.getRect(find.byType(AppBottomNav));
    final fabRect = tester.getRect(find.byKey(const Key('quick-booking-fab')));

    expect(fabRect.top, lessThan(navRect.top));
    expect(fabRect.bottom, greaterThan(navRect.top));
    expect(fabRect.width, greaterThanOrEqualTo(50));
    expect(fabRect.height, greaterThanOrEqualTo(50));
    expect(tester.takeException(), isNull);

    await disposeApp(tester);
  });

  testWidgets('hero shows primary CTA and page scroll still works', (
    tester,
  ) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    await pumpApp(tester);

    expect(find.text('Your Health,\nOur Priority'), findsOneWidget);
    expect(find.byKey(const Key('hero-book-now')), findsOneWidget);
    expect(find.byType(PageView), findsNothing);

    final scrollable = tester.state<ScrollableState>(
      find.byType(Scrollable).first,
    );
    final before = scrollable.position.pixels;
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(scrollable.position.pixels, greaterThan(before));
    expect(tester.takeException(), isNull);

    await disposeApp(tester);
  });

  testWidgets('Book Now and the center + open quick booking', (tester) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    await pumpApp(tester);

    await tester.tap(find.byKey(const Key('hero-book-now')));
    await tester.pumpAndSettle();
    expect(find.text('Quick booking'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('Quick booking'), findsNothing);

    await tester.tap(find.byKey(const Key('quick-booking-fab')));
    await tester.pumpAndSettle();
    expect(find.text('Quick booking'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await disposeApp(tester);
  });

  testWidgets('Book Test opens the medical tests catalog', (tester) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    await pumpApp(tester);

    await tester.tap(find.widgetWithText(TextButton, 'View All').first);
    await tester.pumpAndSettle();

    final cta = find.text('Medical Tests');
    await tester.ensureVisible(cta);
    await tester.pumpAndSettle();

    await tester.tap(cta);
    await tester.pumpAndSettle();

    expect(find.text('Trusted diagnostics, made easy'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await disposeApp(tester);
  });

  testWidgets('tabs navigate and the highlight follows the screen', (
    tester,
  ) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    await pumpApp(tester);

    Icon navIcon(IconData icon) => tester.widget<Icon>(
      find.descendant(
        of: find.byType(AppBottomNav),
        matching: find.byIcon(icon),
      ),
    );

    expect(navIcon(Icons.home_rounded).color, AppColors.emerald);

    await tester.tap(find.text('Appointments'));
    await tester.pumpAndSettle();
    expect(find.text('My Appointments'), findsOneWidget);
    expect(navIcon(Icons.calendar_month_rounded).color, AppColors.emerald);
    expect(navIcon(Icons.home_outlined).color, const Color(0xFF8A97A6));

    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();
    expect(find.text('Medical Reports'), findsOneWidget);
    expect(navIcon(Icons.description_rounded).color, AppColors.emerald);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('My Profile'), findsOneWidget);
    expect(navIcon(Icons.person_rounded).color, AppColors.emerald);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Doctors'));
    await tester.pumpAndSettle();
    expect(find.text('Care from verified specialists'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await disposeApp(tester);
  });

  testWidgets('header truncates a long user name at narrow width', (
    tester,
  ) async {
    await configureSurface(tester, size: const Size(320, 568));
    addTearDown(() => resetSurface(tester));

    const longName = 'Alexandria Catherine Montgomery';
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: HomeHeader(
              name: longName,
              unreadCount: 3,
              onMenu: () {},
              onNotifications: () {},
            ),
          ),
        ),
      ),
    );

    final nameText = tester.widget<Text>(find.text(longName));
    expect(nameText.maxLines, 1);
    expect(nameText.overflow, TextOverflow.ellipsis);
    expect(tester.takeException(), isNull);

    await disposeApp(tester);
  });

  testWidgets('24x7 AI support side button opens the support screen', (
    tester,
  ) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    await pumpApp(tester);

    final supportButton = find.byKey(const Key('ai-support-fab'));
    expect(supportButton, findsOneWidget);

    await tester.tap(supportButton);
    await tester.pumpAndSettle();
    expect(find.text('24x7 Emergency Bot'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await disposeApp(tester);
  });
}
