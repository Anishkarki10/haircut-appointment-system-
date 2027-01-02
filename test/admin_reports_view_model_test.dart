import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:haircut_appointment_booking_system/model/admin_problem_report.dart';
import 'package:haircut_appointment_booking_system/model/customer_problem_report.dart';
import 'package:haircut_appointment_booking_system/viewmodel/admin_reports_view_model.dart';

import 'admin_dashboard_test.dart' show FakeAdminRepo;

AdminProblemReport problemReport(String id,
        {String customerId = 'c1',
        ProblemCategory category = ProblemCategory.booking,
        String description = 'Unable to book an appointment.',
        bool sorted = false}) =>
    AdminProblemReport(
      id: id,
      customerId: customerId,
      category: category,
      description: description,
      createdAt: DateTime.utc(2026, 12, 30, 4),
      resolvedAt: sorted ? DateTime.utc(2026, 12, 30, 6) : null,
    );

const sita = AdminReportCustomer(name: 'Sita Rai', phone: '98 4100 0000', email: 'sita@example.test');

void main() {
  test('US106: reads a report, and an unknown type becomes Other', () {
    final sent = DateTime.utc(2026, 12, 30, 4);
    final report = AdminProblemReport.fromMap('r1', {
      'customerId': 'c1',
      'category': 'technical',
      'description': 'The map is blank.',
      'createdAt': Timestamp.fromDate(sent),
    });
    expect(report.category, ProblemCategory.technical);
    expect(report.createdAt!.toUtc(), sent);
    expect(report.open, isTrue);
    expect(AdminProblemReport.fromMap('r2', {'category': 'new'}).category, ProblemCategory.other);
    expect(AdminProblemReport.fromMap('r3', {'resolvedAt': Timestamp.fromDate(sent)}).open, isFalse);
  });

  test('US106: open and sorted reports, by type and search', () async {
    final repo = FakeAdminRepo()
      ..customers = {'c1': sita}
      ..reports = [
        problemReport('a'),
        problemReport('b', customerId: 'gone', category: ProblemCategory.technical, description: 'The map is blank.'),
        problemReport('c', sorted: true),
      ];
    final vm = AdminReportsViewModel(adminRepo: repo);
    expect(await vm.load(), isTrue);
    List<String> ids() => [for (final r in vm.visible) r.id];
    expect(vm.openCount, 2);
    expect(ids(), ['a', 'b']);
    expect(vm.customerOf(repo.reports[0])!.name, 'Sita Rai');
    expect(vm.customerOf(repo.reports[1]), isNull);

    vm.setCategory(ProblemCategory.technical);
    expect(ids(), ['b']);
    vm.setCategory(null);
    for (final q in ['sita', '984100', 'SITA@example']) {
      vm.search(q);
      expect(ids(), ['a'], reason: q);
    }
    vm.search('map');
    expect(ids(), ['b']);
    vm.search('');
    vm.setShowSorted(true);
    expect(ids(), ['c']);
  });

  test('US106: sorting a report moves it, and opening it again moves it back', () async {
    final repo = FakeAdminRepo()..reports = [problemReport('a')];
    final vm = AdminReportsViewModel(adminRepo: repo);
    await vm.load();
    expect(await vm.setSorted(vm.reportById('a')!, true), isTrue);
    expect(repo.sorted, {'a': true});
    expect(vm.openCount, 0);
    expect(vm.reportById('a')!.open, isFalse);
    expect(await vm.setSorted(vm.reportById('a')!, false), isTrue);
    expect(vm.openCount, 1);
  });

  test('US106: a failed save leaves the report open', () async {
    final repo = FakeAdminRepo()..reports = [problemReport('a')];
    final vm = AdminReportsViewModel(adminRepo: repo);
    await vm.load();
    repo.fail = true;
    expect(await vm.setSorted(vm.reportById('a')!, true), isFalse);
    expect(vm.openCount, 1);
    expect(vm.isBusy('a'), isFalse);
    expect(vm.error, contains('permission-denied'));
    vm.clear();
    expect(vm.reports, isEmpty);
    expect(vm.loaded, isFalse);
  });
}
