import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:emergency_app/screens/login_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('login screen renders without role selector controls', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen(signIn: _noopSignIn)));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byKey(const Key('login-email')), findsOneWidget);
    expect(find.byKey(const Key('login-password')), findsOneWidget);
    expect(find.text('Login →'), findsOneWidget);
    expect(find.byKey(const Key('login-role-patient')), findsNothing);
    expect(find.byKey(const Key('login-role-provider')), findsNothing);
    expect(find.byKey(const Key('login-role-admin')), findsNothing);
    expect(find.byKey(const Key('login-provider-type')), findsNothing);
  });
}

Future<void> _noopSignIn({required String email, required String password}) async {}
