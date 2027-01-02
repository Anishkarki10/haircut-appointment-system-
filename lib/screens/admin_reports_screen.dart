// US106: the problems customers reported, for the admin to sort out.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/admin_colors.dart';
import '../model/customer_problem_report.dart';
import '../viewmodel/admin_reports_view_model.dart';
import '../widgets/admin_report_card.dart';
import '../widgets/shared/app_message.dart';
import 'admin_report_details_screen.dart';

class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const AdminReportsScreen()),
      );

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  final searchText = TextEditingController();

  @override
  void dispose() {
    searchText.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final vm = context.read<AdminReportsViewModel>();
      searchText.text = vm.query; // kept from the last visit
      if (!vm.loaded) vm.load();
    });
  }

  Widget searchBox(AdminReportsViewModel vm) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: color));
    return TextField(
      controller: searchText,
      onChanged: vm.search,
      textInputAction: TextInputAction.search,
      style: TextStyle(fontSize: 14, color: AdminColors.text),
      decoration: InputDecoration(
        hintText: 'Customer, phone, email or problem',
        hintStyle: TextStyle(fontSize: 14, color: AdminColors.secondary),
        prefixIcon: Icon(Icons.search, size: 20, color: AdminColors.secondary),
        suffixIcon: vm.query.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                icon: Icon(Icons.close, size: 18, color: AdminColors.secondary),
                onPressed: () {
                  searchText.clear();
                  vm.search('');
                },
              ),
        filled: true,
        fillColor: AdminColors.surface,
        isDense: true,
        enabledBorder: border(AdminColors.border),
        focusedBorder: border(AdminColors.primary),
      ),
    );
  }

  Widget openOrSorted(AdminReportsViewModel vm) {
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<bool>(
        showSelectedIcon: false,
        segments: [
          ButtonSegment(value: false, label: Text('Open (${vm.openCount})')),
          ButtonSegment(value: true, label: Text('Sorted (${vm.reports.length - vm.openCount})')),
        ],
        selected: {vm.showSorted},
        onSelectionChanged: (choice) => vm.setShowSorted(choice.first),
        style: SegmentedButton.styleFrom(
          foregroundColor: AdminColors.secondary,
          selectedForegroundColor: AdminColors.onPrimary,
          selectedBackgroundColor: AdminColors.primary,
          side: BorderSide(color: AdminColors.border),
        ),
      ),
    );
  }

  // All, then each type of problem.
  Widget categoryFilters(AdminReportsViewModel vm) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final category in [null, ...ProblemCategory.values])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(category?.label ?? 'All'),
                selected: vm.category == category,
                onSelected: (_) => vm.setCategory(category),
                showCheckmark: false,
                backgroundColor: AdminColors.surface,
                selectedColor: AdminColors.primary,
                side: BorderSide(color: AdminColors.border),
                labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: vm.category == category ? AdminColors.onPrimary : AdminColors.text),
              ),
            ),
        ],
      ),
    );
  }

  Widget message(IconData icon, String title, String text, {Widget? action}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: AdminColors.secondary),
          const SizedBox(height: 12),
          Text(title,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AdminColors.text)),
          const SizedBox(height: 6),
          Text(text,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AdminColors.secondary)),
          ?action,
        ],
      ),
    );
  }

  Widget emptyMessage(AdminReportsViewModel vm) {
    if (vm.category != null || vm.query.isNotEmpty) {
      return message(Icons.search_off, 'No matching reports', 'Try another search or type.');
    }
    if (vm.reports.isNotEmpty) {
      return vm.showSorted
          ? message(Icons.inbox_outlined, 'Nothing sorted yet', 'Reports you mark as sorted move here.')
          : message(Icons.mark_chat_read_outlined, 'All sorted', 'There are no open reports.');
    }
    return message(Icons.mark_chat_read_outlined, 'No problem reports',
        'When a customer reports a problem, it shows up here.');
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminReportsViewModel>();
    return Scaffold(
      backgroundColor: AdminColors.background,
      appBar: AppBar(
        backgroundColor: AdminColors.background,
        title: Text('Problem reports',
            style: TextStyle(fontWeight: FontWeight.w700, color: AdminColors.text)),
      ),
      body: SafeArea(child: body(vm)),
    );
  }

  Widget body(AdminReportsViewModel vm) {
    if (!vm.loaded && vm.error != null) {
      return Center(
        child: message(
          Icons.cloud_off_outlined,
          'Couldn\'t load the reports',
          AppMessage.friendlyError(vm.error),
          action: TextButton(
            onPressed: vm.load,
            child: Text('Try again', style: TextStyle(color: AdminColors.primary)),
          ),
        ),
      );
    }
    if (!vm.loaded) {
      return Center(child: CircularProgressIndicator(color: AdminColors.primary));
    }

    return RefreshIndicator(
      color: AdminColors.primary,
      onRefresh: vm.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          if (vm.error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(AppMessage.friendlyError(vm.error),
                  style: TextStyle(fontSize: 13, color: AdminColors.danger)),
            ),
          if (vm.reports.isNotEmpty) ...[
            searchBox(vm),
            const SizedBox(height: 10),
            openOrSorted(vm),
            const SizedBox(height: 8),
            categoryFilters(vm),
            const SizedBox(height: 8),
          ],
          if (vm.visible.isEmpty) emptyMessage(vm),
          for (final report in vm.visible)
            AdminReportCard(
              key: ValueKey(report.id),
              report: report,
              customer: vm.customerOf(report),
              onTap: () => AdminReportDetailsScreen.open(context, report),
            ),
        ],
      ),
    );
  }
}
