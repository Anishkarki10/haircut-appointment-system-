// Admin screen for US #43: look at new barber sign ups and approve or reject them.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/admin_colors.dart';
import '../constants/service_catalog.dart';
import '../model/user_model.dart';
import '../utils/admin_dates.dart';
import '../viewmodel/registration_review_view_model.dart';
import '../widgets/admin_reject_sheet.dart';
import '../widgets/shared/app_message.dart';
import 'admin_application_screen.dart';

class AdminReviewRegistrationsScreen extends StatefulWidget {
  const AdminReviewRegistrationsScreen({super.key, this.onLogout, this.onBackToOverview});

  final VoidCallback? onLogout;
  // US #84: from "All caught up" back to the dashboard.
  final VoidCallback? onBackToOverview;

  @override
  State<AdminReviewRegistrationsScreen> createState() =>
      _AdminReviewRegistrationsScreenState();
}

class _AdminReviewRegistrationsScreenState
    extends State<AdminReviewRegistrationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<RegistrationReviewViewModel>().loadPending();
    });
  }

  Future<void> refresh() =>
      context.read<RegistrationReviewViewModel>().loadPending();

  // Ask first, a rejected barber can't log in anymore.
  // Rejecting asks for the reason the owner will see (US #43).
  Future<void> review(UserModel barber, {required bool approve}) async {
    if (!approve) {
      final reason = await AdminRejectSheet.show(context, shopName: barber.shopName);
      if (reason == null || !mounted) return;
      await save(barber, approve: false, reason: reason);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AdminColors.surface,
        title: const Text('Approve salon?'),
        content: Text('${barber.name} will be able to log in and publish ${barber.shopName}.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: AdminColors.secondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Approve',
                style: TextStyle(
                  color: AdminColors.primary,
                  fontWeight: FontWeight.w700,
                )),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await save(barber, approve: true);
  }

  Future<void> save(UserModel barber, {required bool approve, String reason = ''}) async {
    final vm = context.read<RegistrationReviewViewModel>();
    final success = approve ? await vm.approve(barber.id) : await vm.reject(barber.id, reason);
    if (!mounted) return;
    AppMessage.show(context,
      title: success
          ? (approve ? 'Salon approved' : 'Salon rejected')
          : 'Unable to save',
      message: success
          ? '${barber.shopName} has been ${approve ? 'approved' : 'rejected'}.'
          : AppMessage.friendlyError(vm.error),
      type: success ? MessageType.success : MessageType.error,
    );
  }

  // US #82: the full application before deciding. The decision made there
  // goes through the same confirm step as the card buttons.
  Future<void> openApplication(UserModel barber) async {
    final approve = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AdminApplicationScreen(barber: barber)),
    );
    if (approve == null || !mounted) return;
    await review(barber, approve: approve);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RegistrationReviewViewModel>();

    return Scaffold(
      backgroundColor: AdminColors.background,
      appBar: AppBar(
        backgroundColor: AdminColors.background,
        title: const Text('Pending approvals',
            style: TextStyle(fontWeight: FontWeight.w700, color: AdminColors.text)),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: vm.loading ? null : refresh,
            icon: const Icon(Icons.refresh, color: AdminColors.primary),
          ),
          if (widget.onLogout != null)
            IconButton(
              tooltip: 'Log out',
              onPressed: widget.onLogout,
              icon: const Icon(Icons.logout, color: AdminColors.secondary),
            ),
        ],
      ),
      body: SafeArea(child: body(vm)),
    );
  }

  Widget body(RegistrationReviewViewModel vm) {
    if (vm.loading && !vm.loaded) {
      return const Center(
        child: CircularProgressIndicator(color: AdminColors.primary),
      );
    }
    if (!vm.loaded && vm.error != null) {
      return messageState(
        icon: Icons.cloud_off_outlined,
        title: 'Couldn\'t load registrations',
        message: AppMessage.friendlyError(vm.error),
        action: TextButton(
          onPressed: refresh,
          child: const Text('Try again', style: TextStyle(color: AdminColors.primary)),
        ),
      );
    }

    return RefreshIndicator(
      color: AdminColors.primary,
      onRefresh: refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          if (vm.pending.isEmpty)
            const Text(
              'No salons waiting',
              style: TextStyle(fontSize: 13, color: AdminColors.secondary),
            )
          else
            pendingSummary(vm.pending.length),
          const SizedBox(height: 12),
          if (vm.pending.isEmpty)
            allCaughtUp(vm)
          else
            for (final barber in vm.pending)
              RegistrationCard(
                barber: barber,
                busy: vm.isBusy(barber.id),
                onView: () => openApplication(barber),
                onApprove: () => review(barber, approve: true),
                onReject: () => review(barber, approve: false),
              ),
        ],
      ),
    );
  }

  // 9:05 AM
  String timeLabel(DateTime t) {
    final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '$hour:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'AM' : 'PM'}';
  }

  // US #84: every application has been reviewed.
  Widget allCaughtUp(RegistrationReviewViewModel vm) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: const BoxDecoration(
              color: AdminColors.chartBackground,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.verified_outlined, size: 38, color: AdminColors.green),
          ),
          const SizedBox(height: 16),
          const Text('All caught up',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AdminColors.text)),
          const SizedBox(height: 6),
          const Text('Every salon application has been reviewed. New sign ups will show up here.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AdminColors.secondary)),
          if (vm.checkedAt != null) ...[
            const SizedBox(height: 8),
            Text('Last checked at ${timeLabel(vm.checkedAt!)}',
                style: const TextStyle(fontSize: 12, color: AdminColors.secondary)),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            alignment: WrapAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: vm.loading ? null : refresh,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Check again'),
                style: OutlinedButton.styleFrom(foregroundColor: AdminColors.primary),
              ),
              if (widget.onBackToOverview != null)
                FilledButton(
                  onPressed: widget.onBackToOverview,
                  style: FilledButton.styleFrom(backgroundColor: AdminColors.primary),
                  child: const Text('Back to overview'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // US #83: how many salons are waiting, at a glance.
  Widget pendingSummary(int count) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminColors.warningBackground,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Text('$count',
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w700,
                letterSpacing: -1,
                color: AdminColors.warning,
              )),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('salon${count == 1 ? '' : 's'} waiting for review',
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700, color: AdminColors.text)),
                const SizedBox(height: 2),
                const Text('Oldest applications first.',
                    style: TextStyle(fontSize: 12, color: AdminColors.secondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget messageState({
    required IconData icon,
    required String title,
    required String message,
    Widget? action,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 64, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: AdminColors.secondary),
          const SizedBox(height: 12),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w700, color: AdminColors.text)),
          const SizedBox(height: 6),
          Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AdminColors.secondary)),
          ?action,
        ],
      ),
    );
  }
}

// One pending barber with their details and the approve / reject buttons.
class RegistrationCard extends StatelessWidget {
  const RegistrationCard({
    super.key,
    required this.barber,
    required this.onApprove,
    required this.onReject,
    this.onView,
    this.busy = false,
  });

  final UserModel barber;
  final VoidCallback? onView;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final bool busy;

  // "3 services · from Rs. 250", or empty when none are chosen yet.
  String get servicesSummary {
    final count = barber.services.length;
    if (count == 0) return '';
    final from = startingPriceFor(barber.services, barber.prices, barber.ownServices);
    final services = '$count service${count == 1 ? '' : 's'}';
    return from == null ? services : '$services · from ${formatRupees(from)}';
  }

  // Details the owner left out, worth checking before approving.
  List<String> get missing => [
        if (barber.contact.trim().isEmpty) 'phone',
        if (barber.address.trim().isEmpty) 'address',
        if (barber.services.isEmpty) 'services',
        if (barber.profilePhoto == null) 'photo',
      ];

  Widget missingWarning() {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AdminColors.warningBackground,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, size: 16, color: AdminColors.warning),
          const SizedBox(width: 8),
          Expanded(
            child: Text('Missing: ${missing.join(', ')}',
                style: const TextStyle(fontSize: 12, color: AdminColors.text)),
          ),
        ],
      ),
    );
  }

  String get initials {
    final first = barber.firstName.isEmpty ? '' : barber.firstName[0];
    final last = barber.lastName.isEmpty ? '' : barber.lastName[0];
    return '$first$last'.toUpperCase();
  }

  Widget detail(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AdminColors.secondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text.trim().isEmpty ? 'Not provided' : text,
                style: const TextStyle(fontSize: 13, color: AdminColors.text)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: busy ? null : onView,
      borderRadius: BorderRadius.circular(16),
      child: Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AdminColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AdminColors.chartBackground,
                backgroundImage: barber.profilePhoto == null
                    ? null
                    : MemoryImage(barber.profilePhoto!),
                child: barber.profilePhoto == null
                    ? Text(initials,
                        style: const TextStyle(
                            color: AdminColors.primary, fontWeight: FontWeight.w700))
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(barber.shopName,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700, color: AdminColors.text)),
                    const SizedBox(height: 2),
                    Text(barber.title.trim().isEmpty ? barber.name : '${barber.name} · ${barber.title.trim()}',
                        style: const TextStyle(fontSize: 13, color: AdminColors.secondary)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AdminColors.warningBackground,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text('Pending',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AdminColors.warning)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (barber.appliedAt != null)
            detail(Icons.event_outlined, 'Applied ${adminTimestampLabel(barber.appliedAt!)}'),
          detail(Icons.mail_outline, barber.email),
          detail(Icons.phone_outlined, barber.contact),
          detail(Icons.location_on_outlined, barber.address),
          // US #83: what the salon will offer, without opening it.
          detail(Icons.content_cut_outlined, servicesSummary),
          if (missing.isNotEmpty) missingWarning(),
          if (onView != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: busy ? null : onView,
                style: TextButton.styleFrom(
                  foregroundColor: AdminColors.primary,
                  padding: EdgeInsets.zero,
                ),
                icon: const Icon(Icons.description_outlined, size: 18),
                label: const Text('View application'),
              ),
            ),
          const SizedBox(height: 14),
          if (busy)
            const Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2, color: AdminColors.primary),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onReject,
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text('Reject'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AdminColors.danger,
                      side: const BorderSide(color: AdminColors.dangerBackground, width: 1.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      minimumSize: const Size.fromHeight(44),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onApprove,
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Approve'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AdminColors.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      minimumSize: const Size.fromHeight(44),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
      ),
    );
  }
}
