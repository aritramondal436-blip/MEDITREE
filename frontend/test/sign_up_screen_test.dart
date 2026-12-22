import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:emergency_app/core/app_state.dart';
import 'package:emergency_app/screens/login_screen.dart';
import 'package:emergency_app/screens/sign_up_screen.dart';
import 'package:emergency_app/widgets/auth/auth_card.dart';
import 'package:emergency_app/widgets/auth/auth_decorations.dart';
import 'package:emergency_app/widgets/auth/auth_stethoscope_illustration.dart';

void main() {
  const phoneSmall = Size(360, 640);
  const phoneLarge = Size(390, 844);

  const surfaces = <(Size, double)>[
    (Size(320, 568), 1.0),
    (Size(320, 568), 2.0),
    (phoneSmall, 1.0),
    (phoneSmall, 1.3),
    (phoneSmall, 2.0),
    (phoneLarge, 1.0),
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

  Future<void> pumpSignUp(
    WidgetTester tester, {
    double keyboardInset = 0,
  }) async {
    await tester.pumpWidget(
      AppScope(
        state: AppState(),
        child: MaterialApp(
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(viewInsets: EdgeInsets.only(bottom: keyboardInset)),
              child: const SignUpScreen(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpLoginThenSignUp(WidgetTester tester) async {
    await tester.pumpWidget(
      AppScope(
        state: AppState(),
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Sign Up'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();
  }

  Future<void> fillForm(
    WidgetTester tester, {
    String name = 'Aritra Sen',
    String email = 'care@medicare.app',
    String phone = '+91 98765 43210',
    String password = 'secret123',
    String confirm = 'secret123',
  }) async {
    await tester.enterText(find.byKey(const Key('signup-name')), name);
    await tester.enterText(find.byKey(const Key('signup-email')), email);
    await tester.enterText(find.byKey(const Key('signup-phone')), phone);
    await tester.enterText(find.byKey(const Key('signup-password')), password);
    await tester.enterText(
      find.byKey(const Key('signup-confirm-password')),
      confirm,
    );
  }

  testWidgets('renders branding, heading and all five fields', (tester) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    await pumpSignUp(tester);

    expect(find.byKey(const Key('signup-back')), findsOneWidget);
    expect(find.text('MediCare'), findsOneWidget);
    expect(find.text('Your Health, Our Priority'), findsOneWidget);
    expect(find.byType(AuthStethoscopeIllustration), findsOneWidget);
    expect(find.text('Create Your Account'), findsOneWidget);
    expect(find.text('Join MediCare for better health care'), findsOneWidget);
    expect(find.text('Full Name'), findsOneWidget);
    expect(find.text('Email Address'), findsOneWidget);
    expect(find.text('Phone Number'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Confirm Password'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(5));
    expect(find.byType(AuthDecorations), findsOneWidget);
    expect(find.byType(AuthCard), findsOneWidget);
    expect(find.text('Sign Up →'), findsOneWidget);
    expect(find.text('or'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Already have an account?'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('back button returns to the previous screen', (tester) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    await pumpLoginThenSignUp(tester);
    expect(find.byType(SignUpScreen), findsOneWidget);

    await tester.tap(find.byKey(const Key('signup-back')));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(SignUpScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty submit shows all inline validation errors', (
    tester,
  ) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    await pumpSignUp(tester);
    await tester.tap(find.text('Sign Up →'));
    await tester.pumpAndSettle();

    expect(find.text('Full name is required'), findsOneWidget);
    expect(find.text('Email address is required'), findsOneWidget);
    expect(find.text('Phone number is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
    expect(find.text('Please confirm your password'), findsOneWidget);
    expect(find.byType(SignUpScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('invalid email and phone are rejected', (tester) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    await pumpSignUp(tester);
    await fillForm(tester, email: 'not-an-email', phone: 'abc');
    await tester.tap(find.text('Sign Up →'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Enter a valid phone number'), findsOneWidget);
    expect(find.byType(SignUpScreen), findsOneWidget);
  });

  testWidgets('short password and mismatched confirmation are rejected', (
    tester,
  ) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    await pumpSignUp(tester);
    await fillForm(tester, password: '123', confirm: 'different123');
    await tester.tap(find.text('Sign Up →'));
    await tester.pumpAndSettle();

    expect(find.text('Password must be at least 6 characters'), findsOneWidget);
    expect(find.text('Passwords do not match'), findsOneWidget);
    expect(find.byType(SignUpScreen), findsOneWidget);
  });

  testWidgets('both password visibility toggles work', (tester) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    await pumpSignUp(tester);

    final Finder password = find.descendant(
      of: find.byKey(const Key('signup-password')),
      matching: find.byType(TextField),
    );
    final Finder confirm = find.descendant(
      of: find.byKey(const Key('signup-confirm-password')),
      matching: find.byType(TextField),
    );
    expect(tester.widget<TextField>(password).obscureText, isTrue);
    expect(tester.widget<TextField>(confirm).obscureText, isTrue);

    await tester.tap(
      find.byKey(const Key('signup-password-visibility-toggle')),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(password).obscureText, isFalse);

    await tester.tap(find.byKey(const Key('signup-confirm-visibility-toggle')));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(confirm).obscureText, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Google registration shows demo feedback', (tester) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    await pumpSignUp(tester);
    await tester.ensureVisible(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();

    expect(find.text('Google sign-up is coming soon'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Login link returns to the login screen', (tester) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    await pumpSignUp(tester);
    await tester.ensureVisible(find.text('Login'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(SignUpScreen), findsNothing);
  });

  testWidgets('valid registration returns to the login screen', (tester) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    await pumpSignUp(tester);
    await fillForm(tester);
    await tester.ensureVisible(find.text('Sign Up →'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign Up →'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(SignUpScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('layout handles keyboard inset without overflow', (tester) async {
    await configureSurface(tester, size: phoneSmall);
    addTearDown(() => resetSurface(tester));

    await pumpSignUp(tester, keyboardInset: 320);

    expect(find.text('Create Your Account'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(5));
    expect(tester.takeException(), isNull);
  });

  for (final (size, scale) in surfaces) {
    final width = size.width.toInt();
    final height = size.height.toInt();

    testWidgets(
      'sign up lays out without overflow at ${width}x$height @ ${scale}x text',
      (tester) async {
        await configureSurface(tester, size: size, textScale: scale);
        addTearDown(() => resetSurface(tester));

        await pumpSignUp(tester);

        expect(find.text('Create Your Account'), findsOneWidget);
        expect(find.byType(TextField), findsNWidgets(5));
        expect(find.text('Sign Up →'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
