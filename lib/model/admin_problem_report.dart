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
