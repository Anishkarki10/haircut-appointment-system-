// Used by Admin · Problem reports.
// US106: one problem a customer reported, as the admin sees it.
import 'package:cloud_firestore/cloud_firestore.dart';

import 'customer_problem_report.dart';

class AdminProblemReport {
  const AdminProblemReport({
    required this.id,
    required this.customerId,
    required this.category,
    required this.description,
    this.createdAt,
    this.resolvedAt,
  });

  final String id;
  final String customerId;
  final ProblemCategory category;
  final String description;
  final DateTime? createdAt;
  final DateTime? resolvedAt; // null while it is still open

  bool get open => resolvedAt == null;

  AdminProblemReport withResolvedAt(DateTime? time) => AdminProblemReport(
        id: id,
        customerId: customerId,
        category: category,
        description: description,
        createdAt: createdAt,
        resolvedAt: time,
      );

  static DateTime? _date(Object? value) => value is Timestamp ? value.toDate() : null;

  factory AdminProblemReport.fromMap(String id, Map<String, dynamic> map) => AdminProblemReport(
        id: id,
        customerId: map['customerId'] as String? ?? '',
        category: ProblemCategory.values.asNameMap()[map['category']] ?? ProblemCategory.other,
        description: map['description'] as String? ?? '',
        createdAt: _date(map['createdAt']),
        resolvedAt: _date(map['resolvedAt']),
      );
}

// Who sent a report, so the admin can get back to them.
class AdminReportCustomer {
  const AdminReportCustomer({required this.name, this.phone = '', this.email = ''});

  final String name;
  final String phone;
  final String email;

  factory AdminReportCustomer.fromMap(Map<String, dynamic> map) => AdminReportCustomer(
        name: map['name'] as String? ?? '',
        phone: map['contact'] as String? ?? '',
        email: map['email'] as String? ?? '',
      );
}
