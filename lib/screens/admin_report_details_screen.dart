// US106: one problem report in full, and what the admin can do about it.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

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

  // Opens the phone or email app, or copies the value when there isn't one.
  Future<void> contact(BuildContext context, String scheme, String value) async {
    try {
      if (await launchUrl(Uri(scheme: scheme, path: value))) return;
    } catch (_) {
      // No app for it on this device: copy it below.
    }
    await Clipboard.setData(ClipboardData(text: value));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(scheme == 'tel' ? 'Phone number copied' : 'Email address copied')));
  }

  Widget sender(BuildContext context, AdminReportCustomer? customer) {
    if (customer == null) {
      return section('Customer', [
        const SizedBox(height: 10),
        Text('This customer has deleted their account.',
            style: TextStyle(fontSize: 13, color: AdminColors.secondary)),
      ]);
    }
    final phone = customer.phone.replaceAll(' ', '');
    final email = customer.email.trim();
    return section('Customer', [
      detail(Icons.person_outline, 'Name', customer.name),
      detail(Icons.phone_outlined, 'Phone', customer.phone),
      detail(Icons.mail_outline, 'Email', email),
      Wrap(
        spacing: 8,
        children: [
          if (phone.isNotEmpty)
            TextButton.icon(
              onPressed: () => contact(context, 'tel', phone),
              style: TextButton.styleFrom(foregroundColor: AdminColors.primary),
              icon: const Icon(Icons.call_outlined, size: 18),
              label: const Text('Call'),
            ),
          if (email.isNotEmpty)
            TextButton.icon(
              onPressed: () => contact(context, 'mailto', email),
              style: TextButton.styleFrom(foregroundColor: AdminColors.primary),
              icon: const Icon(Icons.mail_outline, size: 18),
              label: const Text('Email'),
            ),
        ],
      ),
    ]);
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
                  sender(context, vm.customerOf(report)),
                ],
              ),
      ),
    );
  }
}
