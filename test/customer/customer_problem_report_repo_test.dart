import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:haircut_appointment_booking_system/model/customer/customer_problem_report.dart';
import 'package:haircut_appointment_booking_system/repo/customer/customer_problem_report_repo.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late MockFirebaseAuth auth;
  late CustomerProblemReportRepo repo;

  const validReport = CustomerProblemReport(
    category: ProblemCategory.booking,
    description: 'Unable to book an appointment.',
  );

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

  test('saves a valid customer report', () async {
    final reportId = repo.createReportId('customer1');

    await repo.submitReport(
      customerId: 'customer1',
      reportId: reportId,
      report: validReport,
    );

    final saved = await repo.reports('customer1').doc(reportId).get();

    expect(saved.exists, isTrue);
    expect(saved['customerId'], 'customer1');
    expect(saved['category'], 'booking');
    expect(saved['description'], validReport.description);
    expect(saved['createdAt'], isNotNull);
  });

  test('retrying the same report does not create duplicates', () async {
    final reportId = repo.createReportId('customer1');

    for (int i = 0; i < 2; i++) {
      await repo.submitReport(
        customerId: 'customer1',
        reportId: reportId,
        report: validReport,
      );
    }

    final saved = await repo.reports('customer1').get();

    expect(saved.docs.length, 1);
  });

  test('cannot overwrite an existing report', () async {
    final reportId = repo.createReportId('customer1');

    await repo.submitReport(
      customerId: 'customer1',
      reportId: reportId,
      report: validReport,
    );

    await expectLater(
      repo.submitReport(
        customerId: 'customer1',
        reportId: reportId,
        report: const CustomerProblemReport(
          category: ProblemCategory.other,
          description: 'A different problem occurred.',
        ),
      ),
      throwsStateError,
    );

    final saved = await repo.reports('customer1').doc(reportId).get();

    expect(saved['description'], validReport.description);
  });

  test('rejects an invalid description', () async {
    await expectLater(
      repo.submitReport(
        customerId: 'customer1',
        reportId: repo.createReportId('customer1'),
        report: const CustomerProblemReport(
          category: ProblemCategory.booking,
          description: '',
        ),
      ),
      throwsArgumentError,
    );

    expect((await repo.reports('customer1').get()).docs, isEmpty);
  });

  test('cannot submit for another customer', () async {
    await expectLater(
      repo.submitReport(
        customerId: 'customer2',
        reportId: repo.createReportId('customer2'),
        report: validReport,
      ),
      throwsStateError,
    );

    expect((await repo.reports('customer2').get()).docs, isEmpty);
  });

  test('rejects submissions when signed out', () async {
    await auth.signOut();

    await expectLater(
      repo.submitReport(
        customerId: 'customer1',
        reportId: repo.createReportId('customer1'),
        report: validReport,
      ),
      throwsStateError,
    );
  });

  test('rejects unverified accounts', () async {
    final unverifiedAuth = MockFirebaseAuth(
      signedIn: true,
      mockUser: MockUser(
        uid: 'customer1',
        email: 'customer@example.com',
        isEmailVerified: false,
      ),
    );

    final unverifiedRepo = CustomerProblemReportRepo(
      firestore: firestore,
      auth: unverifiedAuth,
    );

    await expectLater(
      unverifiedRepo.submitReport(
        customerId: 'customer1',
        reportId: repo.createReportId('customer1'),
        report: validReport,
      ),
      throwsStateError,
    );
  });
}