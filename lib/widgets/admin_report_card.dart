// Used by Admin · Problem reports.
// US106: one report in the list: its type, who sent it and what they wrote.
import 'package:flutter/material.dart';

import '../constants/admin_colors.dart';
import '../model/admin_problem_report.dart';
import '../model/customer_problem_report.dart';
import '../utils/admin_dates.dart';

class AdminReportCard extends StatelessWidget {
  const AdminReportCard({super.key, required this.report, this.customer, this.onTap});

  final AdminProblemReport report;
  final AdminReportCustomer? customer; // null when the account was deleted
  final VoidCallback? onTap;

  static IconData iconOf(ProblemCategory category) => switch (category) {
        ProblemCategory.booking => Icons.event_note_outlined,
        ProblemCategory.account => Icons.manage_accounts_outlined,
        ProblemCategory.technical => Icons.bug_report_outlined,
        ProblemCategory.other => Icons.help_outline,
      };

  static String nameOf(AdminReportCustomer? customer) {
    if (customer == null) return 'Deleted account';
    return customer.name.trim().isEmpty ? 'Customer' : customer.name;
  }

  @override
  Widget build(BuildContext context) {
    final small = TextStyle(fontSize: 12, color: AdminColors.secondary);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AdminColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AdminColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(iconOf(report.category), size: 16, color: AdminColors.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(report.category.label,
                          style: TextStyle(
                              fontSize: 12.5, fontWeight: FontWeight.w700, color: AdminColors.primary)),
                    ),
                    if (!report.open) ...[
                      Icon(Icons.check_circle_outline, size: 15, color: AdminColors.green),
                      const SizedBox(width: 4),
                      Text('Sorted',
                          style: TextStyle(
                              fontSize: 11, fontWeight: FontWeight.w600, color: AdminColors.green)),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Text(nameOf(customer),
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700, color: AdminColors.text)),
                const SizedBox(height: 3),
                Text(report.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: AdminColors.text)),
                if (report.createdAt != null) ...[
                  const SizedBox(height: 6),
                  Text('Sent ${adminTimestampLabel(report.createdAt!)}', style: small),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
