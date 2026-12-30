// Used by Customer · Profile · Report Problem.
// Checks the form and sends the customer's report through the repository.
import 'package:flutter/material.dart';

import '../../../model/customer_problem_report.dart';
import '../../../repo/customer_problem_report_repo.dart';
import '../../../widgets/shared/app_message.dart';
import '../../../widgets/shared/primary_button.dart';

class CustomerReportProblemScreen extends StatefulWidget {
  final String customerId;
  final CustomerProblemReportRepo? repo;

  const CustomerReportProblemScreen({
    super.key,
    required this.customerId,
    this.repo,
  });

  @override
  State<CustomerReportProblemScreen> createState() =>
      _CustomerReportProblemScreenState();
}

class _CustomerReportProblemScreenState
    extends State<CustomerReportProblemScreen> {
  final formKey = GlobalKey<FormState>();
  final descriptionController = TextEditingController();

  late final CustomerProblemReportRepo repo;

  ProblemCategory? category;
  CustomerProblemReport? lastAttempt;
  String? reportId;

  bool submitting = false;
  bool submitted = false;

  @override
  void initState() {
    super.initState();
    repo = widget.repo ?? CustomerProblemReportRepo();
  }

  @override
  void dispose() {
    descriptionController.dispose();
    super.dispose();
  }

  // Validate the form before sending the report.
  // Let the report repository handle the save after the form checks pass.
  Future<void> submitReport() async {
    if (submitting ||
        formKey.currentState?.validate() != true) {
      return;
    }

    FocusScope.of(context).unfocus();

    final report = CustomerProblemReport(
      category: category!,
      description: descriptionController.text.trim(),
    );

    setState(() => submitting = true);

    try {
      // Keep the same report ID if the customer retries.
      if (reportId == null ||
          lastAttempt?.category != report.category ||
          lastAttempt?.description != report.description) {
        reportId = repo.createReportId(widget.customerId);
        lastAttempt = report;
      }

      await repo.submitReport(
        customerId: widget.customerId,
        reportId: reportId!,
        report: report,
      );

      if (!mounted) return;

      setState(() => submitted = true);
    } catch (error) {
      if (!mounted) return;

      AppMessage.show(
        context,
        title: 'Unable to submit report',
        message: AppMessage.friendlyError(
          error.toString(),
          fallback: 'Please check your connection and try again.',
        ),
        type: MessageType.error,
      );
    } finally {
      if (mounted) {
        setState(() => submitting = false);
      }
    }
  }

  // Display confirmation after the report is saved.
  Widget successContent(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      children: [
        const SizedBox(height: 40),

        CircleAvatar(
          radius: 40,
          backgroundColor: colors.primaryContainer,
          child: Icon(
            Icons.check_circle_outline,
            size: 48,
            color: colors.onPrimaryContainer,
          ),
        ),

        const SizedBox(height: 24),

        Text(
          'Report submitted',
          style: Theme.of(context).textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),

        const SizedBox(height: 12),

        const Text(
          'Thank you for helping us improve KapalTime.',
          textAlign: TextAlign.center,
        ),

        const SizedBox(height: 32),

        PrimaryButton(
          label: 'Done',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return PopScope(
      canPop: !submitting,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Report a problem'),
        ),

        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              if (submitted)
                successContent(context)
              else
                Form(
                  key: formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: colors.primaryContainer,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Icon(
                          Icons.feedback_outlined,
                          size: 36,
                          color: colors.onPrimaryContainer,
                        ),
                      ),

                      const SizedBox(height: 24),

                      Text(
                        'How can we help?',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        'Tell us about the issue you experienced.',
                        style: theme.textTheme.bodyMedium,
                      ),

                      const SizedBox(height: 24),

                      // Let the customer select the problem type.
                      DropdownButtonFormField<ProblemCategory>(
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Problem category',
                          border: OutlineInputBorder(),
                        ),
                        items: ProblemCategory.values.map((item) {
                          return DropdownMenuItem(
                            value: item,
                            child: Text(item.label),
                          );
                        }).toList(),
                        onChanged: submitting
                            ? null
                            : (value) {
                          setState(() => category = value);
                        },
                        validator: (value) => value == null
                            ? 'Please select a problem category.'
                            : null,
                      ),

                      const SizedBox(height: 20),

                      // Validate the description using our report model.
                      TextFormField(
                        controller: descriptionController,
                        enabled: !submitting,
                        minLines: 4,
                        maxLines: 7,
                        maxLength: CustomerProblemReport.maxLength,
                        textCapitalization:
                        TextCapitalization.sentences,
                        keyboardType: TextInputType.multiline,
                        autovalidateMode:
                        AutovalidateMode.onUserInteraction,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          hintText: 'Describe what went wrong...',
                          border: OutlineInputBorder(),
                          alignLabelWithHint: true,
                        ),
                        validator: (value) {
                          return CustomerProblemReport(
                            category: category ?? ProblemCategory.other,
                            description: value ?? '',
                          ).validationError;
                        },
                      ),

                      Text(
                        'Do not include passwords or sensitive details.',
                        style: theme.textTheme.bodySmall,
                      ),

                      const SizedBox(height: 24),

                      PrimaryButton(
                        label: submitting
                            ? 'Submitting...'
                            : 'Submit report',
                        onPressed: submitting ? null : submitReport,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}