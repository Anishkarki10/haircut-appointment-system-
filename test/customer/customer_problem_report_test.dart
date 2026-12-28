import 'package:flutter_test/flutter_test.dart';

import 'package:haircut_appointment_booking_system/model/customer/customer_problem_report.dart';

void main() {
  CustomerProblemReport createReport(String description) {
    return CustomerProblemReport(
      category: ProblemCategory.booking,
      description: description,
    );
  }

  test('accepts a valid problem description', () {
    final report = createReport('Unable to book an appointment.');

    expect(report.validationError, isNull);
  });

  test('rejects an empty description', () {
    final report = createReport('');

    expect(report.validationError, isNotNull);
  });

  test('rejects a description containing only spaces', () {
    final report = createReport('          ');

    expect(report.validationError, isNotNull);
  });

  test('rejects descriptions shorter than 10 characters', () {
    final report = createReport('Problem');

    expect(report.validationError, isNotNull);
  });

  test('accepts a description of exactly 10 characters', () {
    final report = createReport('1234567890');

    expect(report.validationError, isNull);
  });

  test('accepts a description of exactly 1000 characters', () {
    final report = createReport(List.filled(1000, 'a').join());

    expect(report.validationError, isNull);
  });

  test('rejects descriptions longer than 1000 characters', () {
    final report = createReport(List.filled(1001, 'a').join());

    expect(report.validationError, isNotNull);
  });

  test('converts report into correctly formatted data', () {
    final report = createReport('  Booking is not working.  ');

    expect(report.toMap(), {
      'category': 'booking',
      'description': 'Booking is not working.',
    });
  });

  test('provides all four problem categories', () {
    expect(
      ProblemCategory.values.map((item) => item.name).toList(),
      ['booking', 'account', 'technical', 'other'],
    );
  });
}