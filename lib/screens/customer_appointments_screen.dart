import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../widgets/primary_button.dart';

// The Bookings tab shares the logo and navbar from Customer Discover.
class CustomerAppointmentsScreen extends StatefulWidget {
  const CustomerAppointmentsScreen({super.key, required this.onDiscover, this.onNewBooking});

  final VoidCallback onDiscover;
  final VoidCallback? onNewBooking;

  @override
  State<CustomerAppointmentsScreen> createState() =>
      _CustomerAppointmentsScreenState();
}

class _CustomerAppointmentsScreenState
    extends State<CustomerAppointmentsScreen> {
  // Switch between the two appointment sections locally for now.
  bool showPast = false;

  Widget appointmentTab(String label, bool isPast) {
    final selected = showPast == isPast;

    return Expanded(
      child: Material(
        color: selected ? AppColors.surface : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            setState(() => showPast = isPast);
          },
          child: Semantics(
            selected: selected,
            button: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected ? AppColors.primary : AppColors.secondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // A clean empty layout until the customer booking repository is connected.
  Widget appointmentContent() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D235F46),
            blurRadius: 22,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.selected,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Icon(
              showPast ? Icons.history_rounded : Icons.calendar_month_outlined,
              color: AppColors.primary,
              size: 30,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            showPast ? 'Past appointments' : 'Upcoming appointments',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            showPast
                ? 'Your appointment history will appear here once booking history is connected.'
                : 'Your appointments will appear here once online booking is connected. You can start selecting your services now.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.secondary,
              fontSize: 13,
              height: 1.5,
            ),
          ),
          if (!showPast) ...[
            const SizedBox(height: 22),
            if (widget.onNewBooking != null) ...[
              PrimaryButton(
                label: 'Start booking',
                icon: Icons.add_rounded,
                height: 48,
                onPressed: widget.onNewBooking,
              ),
              const SizedBox(height: 8),
            ],
            PrimaryButton(
              label: 'Explore shops',
              icon: Icons.arrow_forward_rounded,
              height: 48,
              onPressed: widget.onDiscover,
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    // Match the soft green background and spacing on Discover.
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.selected, AppColors.background, AppColors.background],
          stops: [0, 0.48, 1],
        ),
      ),
      child: ListView(
        padding: EdgeInsets.fromLTRB(18, 12, 18, 20 + bottomPadding),
        children: [
          const Text(
            'MY SCHEDULE',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Appointments',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 28,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Manage your visits in one place.',
            style: TextStyle(color: AppColors.secondary, fontSize: 13),
          ),
          const SizedBox(height: 22),
          // Upcoming and Past will later display the real appointment lists.
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.avatar.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                appointmentTab('Upcoming', false),
                appointmentTab('Past', true),
              ],
            ),
          ),
          const SizedBox(height: 18),
          appointmentContent(),
        ],
      ),
    );
  }
}
