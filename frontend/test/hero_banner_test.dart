import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:emergency_app/core/app_theme.dart';
import 'package:emergency_app/widgets/hero_banner.dart';

Widget _heroHost({required VoidCallback onBookNow}) {
  return MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: HeroBanner(onBookNow: onBookNow),
      ),
    ),
  );
}

void main() {
  testWidgets('hero card stays compact across phone widths', (tester) async {
    for (final width in [320.0, 360.0, 390.0, 430.0]) {
      tester.view.physicalSize = Size(width, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_heroHost(onBookNow: () {}));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Your Health,\nOur Priority'), findsOneWidget);
      expect(
        find.text('Book services, tests and get care easily.'),
        findsOneWidget,
      );
      expect(find.text('Book Now'), findsOneWidget);

      final height = tester.getSize(find.byType(HeroBanner)).height;
      expect(height, inInclusiveRange(190, 220));
    }
  });

  testWidgets('Book Now keeps its callback and compact padding', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var taps = 0;
    await tester.pumpWidget(_heroHost(onBookNow: () => taps++));
    await tester.pumpAndSettle();

    final button = find.byKey(const Key('hero-book-now'));
    final ink = tester.widget<Ink>(
      find.descendant(of: button, matching: find.byType(Ink)),
    );
    expect(
      ink.padding,
      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
    );

    await tester.tap(button);
    await tester.pump();
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('hero does not overflow on narrow screens and large text', (
    tester,
  ) async {
    for (final (size, scale) in [
      (const Size(320, 568), 1.0),
      (const Size(320, 568), 1.3),
      (const Size(320, 568), 2.0),
      (const Size(360, 640), 2.0),
    ]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(_heroHost(onBookNow: () {}));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(HeroBanner), findsOneWidget);
    }
  });
}
