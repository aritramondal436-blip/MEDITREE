import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:emergency_app/core/app_state.dart';
import 'package:emergency_app/core/auth_preferences.dart';
import 'package:emergency_app/screens/forgot_password_screen.dart';
import 'package:emergency_app/screens/login_screen.dart';
import 'package:emergency_app/screens/main_shell.dart';
import 'package:emergency_app/screens/sign_up_screen.dart';
import 'package:emergency_app/widgets/auth/auth_card.dart';
import 'package:emergency_app/widgets/auth/auth_decorations.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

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

  Future<void> pumpLogin(
    WidgetTester tester, {
    double keyboardInset = 0,
    Future<void> Function({
      required String email,
      required String password,
    })? signIn,
  }) async {
    await tester.pumpWidget(
      AppScope(
        state: AppState(),
        child: MaterialApp(
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                viewInsets: EdgeInsets.only(bottom: keyboardInset),
              ),
              child: LoginScreen(signIn: signIn),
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

    expect(find.text('MediTree'), findsOneWidget);
    expect(find.text('Your Health, Our Priority'), findsOneWidget);
    expect(find.byType(AuthDecorations), findsOneWidget);
    expect(find.byType(AuthCard), findsOneWidget);
    expect(find.text('Welcome Back!'), findsOneWidget);
    expect(find.text('Sign in to continue your care journey'), findsOneWidget);
    expect(find.text('Email Address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.byType(Checkbox), findsOneWidget);
    expect(find.text('Remember me'), findsOneWidget);
    expect(find.text('Forgot Password?'), findsOneWidget);
    expect(find.text('Login →'), findsOneWidget);
    expect(find.text('Use the email address you registered with.'), findsOneWidget);
    expect(find.byKey(const Key('google-sign-in-button')), findsOneWidget);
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
      find.text('Email address is required'),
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
      find.text('Enter a valid email address'),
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
      'care@meditree.app',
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
      find.text('Email address is required'),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const Key('login-email')),
      'care@meditree.app',
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Email address is required'),
      findsNothing,
    );
  });

  testWidgets('remembered sign in persists the email and shows success', (
    tester,
  ) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    final credentials = <(String, String)>[];
    await pumpLogin(
      tester,
      signIn: ({required String email, required String password}) async {
        credentials.add((email, password));
      },
    );
    await tester.enterText(
      find.byKey(const Key('login-email')),
      'care@meditree.app',
    );
    await tester.enterText(find.byKey(const Key('login-password')), 'secret123');
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Login →'));
    await tester.pumpAndSettle();

    expect(credentials, [('care@meditree.app', 'secret123')]);
    expect(await AuthPreferences.rememberMe(), isTrue);
    expect(await AuthPreferences.savedEmail(), 'care@meditree.app');
    expect(find.text('Signed in successfully.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sign in without remember me clears the saved email', (
    tester,
  ) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    SharedPreferences.setMockInitialValues({
      'remember_me': true,
      'saved_email': 'old@meditree.app',
    });
    await pumpLogin(
      tester,
      signIn: ({required String email, required String password}) async {},
    );
    expect(
      tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const Key('login-email')),
          matching: find.byType(TextField),
        ),
      ).controller!.text,
      'old@meditree.app',
    );
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);

    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('login-password')), 'secret123');
    await tester.tap(find.text('Login →'));
    await tester.pumpAndSettle();

    expect(await AuthPreferences.rememberMe(), isFalse);
    expect(await AuthPreferences.savedEmail(), isNull);
    expect(find.text('Signed in successfully.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed sign in shows error without persisting preferences', (
    tester,
  ) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    await pumpLogin(
      tester,
      signIn: ({required String email, required String password}) async {
        throw FirebaseAuthException(code: 'invalid-credential');
      },
    );
    await tester.enterText(
      find.byKey(const Key('login-email')),
      'care@meditree.app',
    );
    await tester.enterText(find.byKey(const Key('login-password')), 'secret123');
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Login →'));
    await tester.pumpAndSettle();

    expect(find.text('Incorrect email or password.'), findsOneWidget);
    expect(await AuthPreferences.rememberMe(), isFalse);
    expect(await AuthPreferences.savedEmail(), isNull);
    expect(find.byType(MainShell), findsNothing);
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

  testWidgets('Google sign-in button is present and tappable', (tester) async {
    await configureSurface(tester, size: phoneLarge);
    addTearDown(() => resetSurface(tester));

    var tapped = false;
    await pumpLogin(
      tester,
      signIn: ({required String email, required String password}) async {},
    );
    await tester.pumpWidget(
      AppScope(
        state: AppState(),
        child: MaterialApp(
          home: LoginScreen(
            signIn: ({required String email, required String password}) async {},
            googleSignIn: () async {
              tapped = true;
              return null;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final button = find.byKey(const Key('google-sign-in-button'));
    expect(button, findsOneWidget);
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(tapped, isTrue);
    expect(find.byType(LoginScreen), findsOneWidget);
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
