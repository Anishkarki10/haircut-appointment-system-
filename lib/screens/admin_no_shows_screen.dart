// US38: customers who missed their bookings in the last 30 days, so the
// admin can spot the ones who keep doing it.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/admin_colors.dart';
import '../model/admin_booking.dart';
import '../model/admin_no_show.dart';
import '../viewmodel/admin_dashboard_view_model.dart';
import '../widgets/shared/app_message.dart';

class AdminNoShowsScreen extends StatelessWidget {
  const AdminNoShowsScreen({super.key});

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  // '2026-12-21' -> '21 Dec'
  static String dayLabel(String date) {
    final d = DateTime.tryParse(date);
    return d == null ? date : '${d.day} ${_months[d.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AdminDashboardViewModel>();
    final customers = vm.noShows;

    return Scaffold(
      backgroundColor: AdminColors.background,
      appBar: AppBar(
        backgroundColor: AdminColors.background,
        title: const Text('No-shows', style: TextStyle(fontWeight: FontWeight.w700, color: AdminColors.text)),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AdminColors.primary,
          onRefresh: vm.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Text(
                customers.isEmpty
                    ? 'Last 30 days'
                    : 'Last 30 days · ${vm.noShowCount} missed by ${customers.length} '
                        'customer${customers.length == 1 ? '' : 's'}',
                style: const TextStyle(fontSize: 13, color: AdminColors.secondary),
              ),
              if (vm.error != null) ...[
                const SizedBox(height: 8),
                Text("Couldn't refresh. ${AppMessage.friendlyError(vm.error)}",
                    style: const TextStyle(fontSize: 13, color: AdminColors.danger)),
              ],
              const SizedBox(height: 12),
              if (customers.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 64, horizontal: 24),
                  child: Column(
                    children: [
                      Icon(Icons.event_available_outlined, size: 48, color: AdminColors.secondary),
                      SizedBox(height: 12),
                      Text('No missed bookings',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AdminColors.text)),
                      SizedBox(height: 6),
                      Text('When a salon marks a customer as a no-show, they show up here.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, color: AdminColors.secondary)),
                    ],
                  ),
                )
              else
                for (final customer in customers) AdminNoShowTile(customer: customer),
            ],
          ),
        ),
      ),
    );
  }
}

// One customer: name, phone, how many they missed, and where.
class AdminNoShowTile extends StatelessWidget {
  const AdminNoShowTile({super.key, required this.customer});

  final AdminNoShowCustomer customer;

  Widget _missedLine(AdminBooking b) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(Icons.event_busy_outlined, size: 15, color: AdminColors.danger),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text('${AdminNoShowsScreen.dayLabel(b.date)} · ${b.startLabel} · ${b.shopName}',
                style: const TextStyle(fontSize: 12.5, color: AdminColors.text)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = customer.missed.length;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AdminColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: customer.repeat ? AdminColors.danger.withValues(alpha: 0.4) : AdminColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(customer.name,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AdminColors.text)),
                    const SizedBox(height: 2),
                    Text(customer.phone.isEmpty ? 'No phone saved' : customer.phone,
                        style: const TextStyle(fontSize: 12.5, color: AdminColors.secondary)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: customer.repeat ? AdminColors.dangerBackground : AdminColors.chartBackground,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  customer.repeat ? 'Repeat · $count missed' : '1 missed',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: customer.repeat ? AdminColors.danger : AdminColors.secondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          for (final b in customer.missed.take(5)) _missedLine(b),
          if (count > 5)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('and ${count - 5} more',
                  style: const TextStyle(fontSize: 12, color: AdminColors.secondary)),
            ),
        ],
      ),
    );
  }
}
