import 'package:flutter/material.dart';

import '../constants/barber_theme.dart';
import '../widgets/barber_brand_header.dart';
import '../widgets/barber_button.dart';
import '../widgets/barber_heading.dart';
import '../widgets/barber_image_slot.dart';
import '../widgets/barber_switch.dart';
import '../widgets/barber_toast.dart';
import 'barber_edit_profile_screen.dart';

/// Barber's details shown on the profile.
class BarberProfile {
  const BarberProfile({
    required this.name,
    required this.email,
    required this.phone,
    required this.specialty,
    this.photo,
  });

  final String name;
  final String email;
  final String phone;
  final String specialty;

  final String? photo;
}

class BarberProfileScreen extends StatefulWidget {
  const BarberProfileScreen({super.key, this.onLogout});

  final VoidCallback? onLogout;

  @override
  State<BarberProfileScreen> createState() => _BarberProfileScreenState();
}

class _BarberProfileScreenState extends State<BarberProfileScreen> {
  BarberProfile profile = const BarberProfile(
    name: 'Ram Thapa',
    email: 'ram@northandco.com',
    phone: '07123 456789',
    specialty: 'Fades & textured cuts',
  );
  bool newRequests = true;
  bool bookingChanges = true;
  bool dailySummary = false;

  Future<void> _edit() async {
    final updated = await Navigator.of(context).push<BarberProfile>(
      MaterialPageRoute(builder: (_) => BarberEditProfileScreen(profile: profile)),
    );
    if (updated == null || !mounted) return;
    setState(() => profile = updated);
    showBarberToast(context, 'Profile updated');
  }

  Future<void> _logout() async {
    final yes = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.fromLTRB(21, 25, 21, 18),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(23)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(color: Color(0xFFF9E5E3), shape: BoxShape.circle),
                child: const Icon(Icons.logout, color: BarberColors.red, size: 22),
              ),
            ),
            const SizedBox(height: 8),
            const BarberHeading(center: true, title: 'Log out?', copy: 'You can sign back in with your account ID.'),
            BarberButton(
              label: 'Log out',
              variant: BarberButtonVariant.danger,
              expand: true,
              onPressed: () => Navigator.pop(ctx, true),
            ),
            const SizedBox(height: 5),
            BarberButton(label: 'Stay signed in', variant: BarberButtonVariant.quiet, onPressed: () => Navigator.pop(ctx, false)),
          ],
        ),
      ),
    );
    if (yes == true) widget.onLogout?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BarberColors.paper,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 40),
          children: [
            const BarberBrandHeader(),
            const BarberHeading(eyebrow: 'ACCOUNT', title: 'Your profile'),

            // profile-card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: BarberColors.line),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  // 🖼 Barber photo
                  BarberImageSlot(assetPath: profile.photo, width: 52, height: 52, radius: 26),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(profile.name, style: barberText(16, weight: FontWeight.w800)),
                        const SizedBox(height: 3),
                        Text('${profile.email} · ${profile.phone}',
                            style: barberText(12, color: BarberColors.muted), maxLines: 2),
                      ],
                    ),
                  ),
                  BarberButton(label: 'Edit', variant: BarberButtonVariant.quiet, onPressed: _edit),
                ],
              ),
            ),

            // Work
            const BarberSectionRow('Your work'),
            BarberSettingsRow(
              leading: const Icon(Icons.content_cut, size: 20, color: BarberColors.green),
              title: 'Specialty',
              subtitle: profile.specialty,
            ),
            const BarberSettingsRow(
              // 🖼 Shop photo
              leading: BarberImageSlot(assetPath: null, width: 44, height: 40),
              title: 'North & Co.',
              subtitle: '18 Camden High Street',
            ),

            // Notifications
            const BarberSectionRow('Notifications'),
            BarberSettingsRow(
              title: 'New booking requests',
              subtitle: 'As soon as a customer books',
              trailing: BarberSwitch(value: newRequests, onChanged: (v) => setState(() => newRequests = v)),
            ),
            BarberSettingsRow(
              title: 'Booking changes',
              subtitle: 'Reschedules and cancellations',
              trailing: BarberSwitch(value: bookingChanges, onChanged: (v) => setState(() => bookingChanges = v)),
            ),
            BarberSettingsRow(
              title: 'Daily summary',
              subtitle: 'Your schedule every morning at 08:00',
              trailing: BarberSwitch(value: dailySummary, onChanged: (v) => setState(() => dailySummary = v)),
            ),

            // Account
            const BarberSectionRow('Account'),
            BarberSettingsRow(
              leading: const Icon(Icons.logout, size: 20, color: BarberColors.red),
              title: 'Log out',
              trailing: const Icon(Icons.chevron_right, color: BarberColors.muted),
              onTap: _logout,
            ),
          ],
        ),
      ),
    );
  }
}
