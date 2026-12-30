// US106: one problem report in full, and what the admin can do about it.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/admin_colors.dart';
import '../model/admin_problem_report.dart';
import '../utils/admin_dates.dart';
import '../viewmodel/admin_reports_view_model.dart';
import '../widgets/admin_report_card.dart';

class AdminReportDetailsScreen extends StatelessWidget {
  const AdminReportDetailsScreen({super.key, required this.reportId});

  // Read from the view model by id, so it updates when it is marked as sorted.
  final String reportId;

  static Future<void> open(BuildContext context, AdminProblemReport report) => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => AdminReportDetailsScreen(reportId: report.id)),
      );

  Widget section(String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AdminColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AdminColors.primary)),
          ...children,
        ],
      ),
    );
  }

  Widget detail(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AdminColors.secondary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 11, color: AdminColors.secondary)),
                const SizedBox(height: 2),
                Text(value.trim().isEmpty ? 'Not provided' : value.trim(),
                    style: TextStyle(fontSize: 14, color: AdminColors.text)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminReportsViewModel>();
    final report = vm.reportById(reportId);
    return Scaffold(
      backgroundColor: AdminColors.background,
      appBar: AppBar(
        backgroundColor: AdminColors.background,
        title: Text('Problem report',
            style: TextStyle(fontWeight: FontWeight.w700, color: AdminColors.text)),
      ),
      body: SafeArea(
        // Null when a refresh finds it was removed.
        child: report == null
            ? Center(
                child: Text('This report is no longer available.',
                    style: TextStyle(fontSize: 13, color: AdminColors.secondary)))
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  section('What happened', [
                    const SizedBox(height: 10),
                    SelectableText(report.description,
                        style: TextStyle(fontSize: 14, height: 1.4, color: AdminColors.text)),
                    detail(AdminReportCard.iconOf(report.category), 'Type', report.category.label),
                    detail(Icons.schedule_outlined, 'Sent',
                        report.createdAt == null ? 'Time not recorded' : adminTimestampLabel(report.createdAt!)),
                    if (report.resolvedAt != null)
                      detail(Icons.check_circle_outline, 'Marked as sorted',
                          adminTimestampLabel(report.resolvedAt!)),
                  ]),
                ],
              ),
      ),
    );
  }
}
