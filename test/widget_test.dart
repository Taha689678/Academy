// Your test file (e.g., widget_test.dart)

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:academy_fixed/main.dart';
import 'package:academy_fixed/firebase_options.dart';
import 'package:academy_fixed/screens/login.dart';
void main() {
  setUpAll(() async {
    // ... Firebase initialization ...
  });

  testWidgets('App starts and shows Login/Home based on auth state', (WidgetTester tester) async {
    // CHANGE THIS LINE:
    await tester.pumpWidget(const AliAcademyApp()); // ✅ Use the correct class name

    // The rest of your test logic...
    // You'll need to update the expectation logic to handle the AuthStateHandler,
    // which initially shows a CircularProgressIndicator.

    // A better way to test your app's start screen:
    await tester.pump(); // Pump to start the app (shows the loading indicator)
    await tester.pump(const Duration(seconds: 2)); // Wait for the loading/auth check to complete

    // Now, check for the expected starting screen (LoginScreen in unauthenticated state)
    // assuming you haven't mocked Firebase to return an authenticated user.
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(LoginScreen), findsOneWidget);
    // If you mocked Firebase to be authenticated, you would expect HomeScreen.
  });
}