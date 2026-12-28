import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';

import 'package:haircut_appointment_booking_system/model/customer/customer_problem_report.dart';
import 'package:haircut_appointment_booking_system/repo/customer/customer_problem_report_repo.dart';
import 'package:haircut_appointment_booking_system/screens/customer/customer_report_problem_screen.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late MockFirebaseAuth auth;
  late CustomerProblemReportRepo repo;

  setUp(() {
    firestore = FakeFirebaseFirestore();

    auth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(
        uid: 'customer1',
        email: 'customer@example.com',
        isEmailVerified: true,
      ),
    );

    repo = CustomerProblemReportRepo(
      firestore: firestore,
      auth: auth,
    );
  });

  // Open the report screen using mock Firebase.
  Future<void> openScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CustomerReportProblemScreen(
          customerId: 'customer1',
          repo: repo,
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  // Select a problem category and enter a description.
  Future<void> fillForm(WidgetTester tester) async {
    await tester.tap(
      find.byType(DropdownButtonFormField<ProblemCategory>),
    );

    await tester.pumpAndSettle();

    await tester.tap(find.text('Booking issue').last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField),
      'Unable to confirm my appointment.',
    );

    await tester.pumpAndSettle();
  }

  // Scroll to the submit button before pressing it.
  Future<void> pressSubmit(WidgetTester tester) async {
    final button = find.text('Submit report');

    await tester.ensureVisible(button);
    await tester.pumpAndSettle();

    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('displays the report form', (tester) async {
    await openScreen(tester);

    expect(find.text('Report a problem'), findsOneWidget);
    expect(find.text('Problem category'), findsOneWidget);
    expect(find.text('Description'), findsOneWidget);
    expect(find.text('Submit report'), findsOneWidget);
  });

  testWidgets('rejects an empty form', (tester) async {
    await openScreen(tester);
    await pressSubmit(tester);

    expect(
      find.text('Please select a problem category.'),
      findsOneWidget,
    );

    expect(
      find.text('Please describe the problem.'),
      findsOneWidget,
    );

    final saved = await repo.reports('customer1').get();

    expect(saved.docs, isEmpty);
  });

  testWidgets('submits a valid report successfully', (tester) async {
    await openScreen(tester);
    await fillForm(tester);
    await pressSubmit(tester);

    expect(find.text('Report submitted'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);

    final saved = await repo.reports('customer1').get();

    expect(saved.docs.length, 1);
    expect(saved.docs.single['category'], 'booking');
  });

  testWidgets('shows an error and keeps the form after failure',
          (tester) async {
        await auth.signOut();

        await openScreen(tester);
        await fillForm(tester);
        await pressSubmit(tester);

        expect(
          find.text('Unable to submit report'),
          findsOneWidget,
        );

        final description = tester.widget<TextFormField>(
          find.byType(TextFormField),
        );

        expect(
          description.controller?.text,
          'Unable to confirm my appointment.',
        );

        expect(find.text('Submit report'), findsOneWidget);
      });
}