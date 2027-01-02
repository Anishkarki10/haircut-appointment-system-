// Customer Profile > Notification settings.
// Keep the customer's choices separate from the phone's system permissions.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../../../constants/app_colors.dart';
import '../../../model/customer_notification.dart';
import '../../../utils/customer/notifications/customer_notification_service.dart';
import '../../../viewmodel/customer_notification_view_model.dart';
import '../../../widgets/customer/navigation_and_layout/customer_page_header.dart';
import '../../../widgets/shared/app_message.dart';
import '../../../widgets/shared/primary_button.dart';

class CustomerNotificationSettingsScreen extends StatefulWidget {
  const CustomerNotificationSettingsScreen({super.key});

  @override
  State<CustomerNotificationSettingsScreen> createState() =>
      _CustomerNotificationSettingsScreenState();
}

class _CustomerNotificationSettingsScreenState
    extends State<CustomerNotificationSettingsScreen> with WidgetsBindingObserver {
  final edits = <CustomerNotificationType, bool>{};
  Map<String, bool> device = {};
  bool saving = false;
  bool opening = false;
  bool checking = true;
  String? owner;

  bool get android => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    readAccess();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      readAccess(refresh: true);
    }
  }

  // Android can return without granting permission. Always read the actual state.
  Future<void> readAccess({bool refresh = false}) async {
    if (!android) return;
    Map<String, bool> status;
    try {
      status = await NotificationService.deviceStatus();
    } catch (_) {
      status = {};
    }
    if (!mounted) return;
    setState(() {
      device = status;
      checking = false;
    });
    if (refresh && status.isNotEmpty) {
      await context.read<CustomerNotificationViewModel>().refreshReminders();
    }
  }

  Future<void> openSettings(String page) async {
    if (opening) return;
    setState(() => opening = true);
    var opened = false;
    try {
      opened = android
          ? await NotificationService.openSettings(page)
          : await Geolocator.openAppSettings();
    } catch (_) {
      opened = false;
    }
    if (!mounted) return;
    setState(() => opening = false);
    if (!opened) {
      AppMessage.show(context, title: 'Open phone settings',
          message: 'Go to Apps → KapalTime → Notifications.');
    }
  }

  Future<void> save(CustomerNotificationViewModel vm) async {
    if (saving || edits.isEmpty || owner != vm.uid || !vm.settingsReady) return;
    setState(() => saving = true);
    final saved = await vm.saveSettings(Map.of(edits));
    if (!mounted) return;
    setState(() {
      saving = false;
      if (saved) edits.clear();
    });
    AppMessage.show(context,
      title: saved ? 'Preferences saved' : 'Could not save changes',
      message: saved ? 'Your choices are saved on this device.' : 'Please try again.',
      type: saved ? MessageType.success : MessageType.error,
    );
  }

  // Leaving Android settings keeps edits. Leaving this page asks before discarding.
  Future<void> leave() async {
    if (saving) return;
    if (edits.isNotEmpty) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Discard unsaved changes?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialog, false),
                child: const Text('Keep editing')),
            TextButton(onPressed: () => Navigator.pop(dialog, true),
                child: const Text('Discard')),
          ],
        ),
      );
      if (!mounted || discard != true) return;
    }
    Navigator.pop(context);
  }

  Widget setting(CustomerNotificationViewModel vm, CustomerNotificationType type,
      String title, String subtitle) {
    return SwitchListTile(
      title: Text(title, style: TextStyle(fontSize: 14,
          color: AppColors.text, fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle, style: TextStyle(fontSize: 12, color: AppColors.secondary)),
      activeTrackColor: AppColors.primary,
      activeThumbColor: AppColors.onPrimary,
      value: edits[type] ?? vm.enabled(type),
      onChanged: saving || !vm.settingsReady ? null : (value) {
        setState(() {
          owner = vm.uid;
          if (value == vm.enabled(type)) {
            edits.remove(type);
          } else {
            edits[type] = value;
          }
        });
      },
    );
  }

  // A reminder channel can be silent even when app notifications are allowed.
  String get accessText {
    if (checking) return 'Checking phone settings…';
    if (device.isEmpty) return 'Could not check access. Open phone settings to verify.';
    if (device['alerts'] != true) return 'Notifications are off for KapalTime.';
    if (device['blocked'] == true) return 'Appointment notifications are blocked.';
    if (device['quiet'] == true) return 'Appointment alerts may be silent. Check pop-up settings.';
    return 'Phone notifications are allowed.';
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CustomerNotificationViewModel>();
    final mobile = android || (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS);
    final current = vm.isCurrent && (edits.isEmpty || owner == vm.uid);
    final divider = Divider(height: 1, color: AppColors.border);
    return PopScope<void>(
      canPop: !saving && edits.isEmpty,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) leave();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: CustomerPageBody(
          header: CustomerPageHeader(
            title: 'Notification settings', showBack: true, onBack: leave,
          ),
          child: !current ? const Center(child: Text('Sign in first.')) : ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Card(
                margin: EdgeInsets.zero,
                elevation: 0,
                color: AppColors.surface,
                child: Column(children: [
                  setting(vm, CustomerNotificationType.reminder, 'Appointment reminders',
                      '24 hours before and when a confirmed visit starts'),
                  divider,
                  setting(vm, CustomerNotificationType.confirmation, 'Booking confirmations',
                      'Confirmed or declined bookings'),
                  divider,
                  setting(vm, CustomerNotificationType.change, 'Appointment changes',
                      'Cancellations and changes to your booking'),
                  divider,
                  setting(vm, CustomerNotificationType.review, 'Review reminders',
                      'A prompt after a completed visit'),
                ]),
              ),
              const SizedBox(height: 14),
              Text('Save these choices for your account on this device.',
                  style: TextStyle(color: AppColors.secondary, fontSize: 12)),
              const SizedBox(height: 12),
              PrimaryButton(
                label: saving ? 'Saving…' : 'Save changes',
                onPressed: saving || edits.isEmpty || !vm.settingsReady
                    ? null : () => save(vm),
              ),
              if (vm.error != null)
                TextButton(onPressed: vm.retry, child: Text(vm.error!)),
              if (vm.deliveryError != null)
                TextButton(onPressed: vm.refreshReminders, child: Text(vm.deliveryError!)),
              if (mobile) ...[
                const SizedBox(height: 24),
                Text('Phone settings', style: TextStyle(fontSize: 17,
                    fontWeight: FontWeight.w700, color: AppColors.text)),
                const SizedBox(height: 8),
                if (android) Text(accessText, style: TextStyle(color: AppColors.secondary)),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.notifications_outlined, size: 19),
                  label: const Text('Manage notifications'),
                  onPressed: opening ? null : () => openSettings('notifications'),
                ),
              ],
              if (android) ...[
                if (device['alerts'] == true && device['quiet'] == true)
                  TextButton(onPressed: opening ? null : () => openSettings('channel'),
                      child: const Text('Check appointment alerts')),
              ],
            ],
          ),
        ),
      ),
    );
  }
}