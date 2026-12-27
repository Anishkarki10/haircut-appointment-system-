import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:haircut_appointment_booking_system/screens/authentication/welcome_walkthrough_screen.dart';
import 'package:haircut_appointment_booking_system/utils/shared/app_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  // Open the walkthrough without connecting to Firebase.
  Future<void> openWalkthrough(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: WelcomeWalkthroughScreen(
          nextScreen: Scaffold(
            body: Center(
              child: Text('Destination screen'),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  testWidgets('displays the first welcome page', (tester) async {
    await openWalkthrough(tester);

    expect(find.text('Discover barber shops'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
  });

  testWidgets('next button opens the second page', (tester) async {
    await openWalkthrough(tester);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Book your appointment'), findsOneWidget);
  });

  testWidgets('back button returns to previous page', (tester) async {
    await openWalkthrough(tester);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();

    expect(find.text('Discover barber shops'), findsOneWidget);
  });

  testWidgets('skip saves status and opens destination', (tester) async {
    await openWalkthrough(tester);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(find.text('Destination screen'), findsOneWidget);
    expect(find.byType(WelcomeWalkthroughScreen), findsNothing);
    expect(await AppPreferences.hasCompletedWalkthrough(), isTrue);
  });

  testWidgets('get started finishes walkthrough', (tester) async {
    await openWalkthrough(tester);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Manage your visits'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
    expect(await AppPreferences.hasCompletedWalkthrough(), isFalse);

    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(find.text('Destination screen'), findsOneWidget);
    expect(await AppPreferences.hasCompletedWalkthrough(), isTrue);
  });
}