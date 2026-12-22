import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:emergency_app/core/app_state.dart';
import 'package:emergency_app/screens/forgot_password_screen.dart';
import 'package:emergency_app/screens/login_screen.dart';
import 'package:emergency_app/screens/main_shell.dart';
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

  Future<void> pumpLogin(WidgetTester tester, {double keyboardInset = 0}) async {
    await tester.pumpWidget(
      AppScope(
        state: AppState(),
        child: MaterialApp(
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                viewInsets: EdgeInsets.only(bottom: keyboardInset),
              ),
              child: const LoginScreen(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('renders premium card, branding, fields and all login actions', (
    tester,
  ) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    await pumpLogin(tester);

    expect(find.text('MediCare'), findsOneWidget);
    expect(find.text('Your Health, Our Priority'), findsOneWidget);
    expect(find.byType(AuthStethoscopeIllustration), findsOneWidget);
    expect(find.byType(AuthDecorations), findsOneWidget);
    expect(find.byType(AuthCard), findsOneWidget);
    expect(find.text('Welcome Back!'), findsOneWidget);
    expect(find.text('Sign in to continue your care journey'), findsOneWidget);
    expect(find.text('Email Address or Phone Number'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.byType(Checkbox), findsOneWidget);
    expect(find.text('Remember Me'), findsOneWidget);
    expect(find.text('Forgot Password?'), findsOneWidget);
    expect(find.text('Login →'), findsOneWidget);
    expect(find.text('Demo mode — authentication is simulated'), findsOneWidget);
    expect(find.text('or'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text("Don't have an account?"), findsOneWidget);
    expect(find.text('Sign Up'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('password visibility toggle switches obscureText', (tester) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    await pumpLogin(tester);

    final Finder password = find.descendant(
      of: find.byKey(const Key('login-password')),
      matching: find.byType(TextField),
    );
    expect(tester.widget<TextField>(password).obscureText, isTrue);

    await tester.tap(find.byKey(const Key('password-visibility-toggle')));
    await tester.pumpAndSettle();

    expect(tester.widget<TextField>(password).obscureText, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('remember me checkbox toggles', (tester) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    await pumpLogin(tester);

    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
  });

  testWidgets('empty submit shows inline validation errors', (tester) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    await pumpLogin(tester);
    await tester.tap(find.text('Login →'));
    await tester.pumpAndSettle();

    expect(
      find.text('Email address or phone number is required'),
      findsOneWidget,
    );
    expect(find.text('Password is required'), findsOneWidget);
    expect(find.byType(MainShell), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('invalid identifier shows an inline error', (tester) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    await pumpLogin(tester);
    await tester.enterText(
      find.byKey(const Key('login-email')),
      'not-an-email',
    );
    await tester.enterText(find.byKey(const Key('login-password')), 'secret123');
    await tester.tap(find.text('Login →'));
    await tester.pumpAndSettle();

    expect(
      find.text('Enter a valid email address or phone number'),
      findsOneWidget,
    );
    expect(find.byType(MainShell), findsNothing);
  });

  testWidgets('short password shows an inline error', (tester) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    await pumpLogin(tester);
    await tester.enterText(
      find.byKey(const Key('login-email')),
      'care@medicare.app',
    );
    await tester.enterText(find.byKey(const Key('login-password')), '123');
    await tester.tap(find.text('Login →'));
    await tester.pumpAndSettle();

    expect(find.text('Password must be at least 6 characters'), findsOneWidget);
    expect(find.byType(MainShell), findsNothing);
  });

  testWidgets('errors clear when the user edits the fields', (tester) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    await pumpLogin(tester);
    await tester.tap(find.text('Login →'));
    await tester.pumpAndSettle();

    expect(
      find.text('Email address or phone number is required'),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const Key('login-email')),
      'care@medicare.app',
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Email address or phone number is required'),
      findsNothing,
    );
  });

  testWidgets('valid email credentials show demo feedback and enter the app', (
    tester,
  ) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    await pumpLogin(tester);
    await tester.enterText(
      find.byKey(const Key('login-email')),
      'care@medicare.app',
    );
    await tester.enterText(find.byKey(const Key('login-password')), 'secret123');
    await tester.tap(find.text('Login →'));
    await tester.pumpAndSettle();

    expect(
      find.text('Demo login successful — opening your care dashboard'),
      findsOneWidget,
    );
    expect(find.byType(MainShell), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('valid phone credentials enter the app', (tester) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    await pumpLogin(tester);
    await tester.enterText(
      find.byKey(const Key('login-email')),
      '+91 98765 43210',
    );
    await tester.enterText(find.byKey(const Key('login-password')), 'secret123');
    await tester.tap(find.text('Login →'));
    await tester.pumpAndSettle();

    expect(find.byType(MainShell), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Forgot Password navigates to the reset screen', (tester) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    await pumpLogin(tester);
    await tester.tap(find.text('Forgot Password?'));
    await tester.pumpAndSettle();

    expect(find.byType(ForgotPasswordScreen), findsOneWidget);
    expect(find.text('Reset Your Password'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Google sign-in shows demo feedback', (tester) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    await pumpLogin(tester);
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();

    expect(
      find.text('Google authentication is not configured yet — demo mode'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sign Up link opens the registration screen', (tester) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    await pumpLogin(tester);
    await tester.ensureVisible(find.text('Sign Up'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();

    expect(find.byType(SignUpScreen), findsOneWidget);
    expect(find.text('Create Your Account'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('layout handles keyboard inset without overflow', (tester) async {
    await configureSurface(tester, size: phoneSmall);
    addTearDown(() => resetSurface(tester));

    await pumpLogin(tester, keyboardInset: 320);

    expect(find.text('Welcome Back!'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  for (final (size, scale) in surfaces) {
    final width = size.width.toInt();
    final height = size.height.toInt();

    testWidgets(
      'login lays out without overflow at ${width}x$height @ ${scale}x text',
      (tester) async {
        await configureSurface(tester, size: size, textScale: scale);
        addTearDown(() => resetSurface(tester));

        await pumpLogin(tester);

        expect(find.text('Welcome Back!'), findsOneWidget);
        expect(find.text('Login →'), findsOneWidget);
        expect(find.byType(TextField), findsNWidgets(2));
        expect(tester.takeException(), isNull);
      },
    );
  }
}
