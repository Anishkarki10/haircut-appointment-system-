// Admin screen for US #82: the full salon registration, so the admin can
// check everything before approving or rejecting it. Pops true to approve,
// false to reject, or nothing to decide later.
import 'package:flutter/material.dart';

import '../constants/admin_colors.dart';
import '../constants/service_catalog.dart';
import '../model/user_model.dart';
import '../utils/admin_dates.dart';

class AdminApplicationScreen extends StatelessWidget {
  const AdminApplicationScreen({super.key, required this.barber});

  final UserModel barber;

  String get initials {
    final first = barber.firstName.isEmpty ? '' : barber.firstName[0];
    final last = barber.lastName.isEmpty ? '' : barber.lastName[0];
    return '$first$last'.toUpperCase();
  }

  // Offered services with the salon's own price, shared menu first.
  List<CatalogService> get offered => [
        for (final s in [...serviceCatalog, ...barber.ownServices])
          if (barber.services.contains(s.id)) s,
      ];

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
          Text(title.toUpperCase(),
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
                color: AdminColors.primary,
              )),
          const SizedBox(height: 6),
          ...children,
        ],
      ),
    );
  }

  Widget detail(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AdminColors.secondary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(fontSize: 11, color: AdminColors.secondary)),
                const SizedBox(height: 2),
                Text(value.trim().isEmpty ? 'Not provided' : value.trim(),
                    style: TextStyle(
                      fontSize: 14,
                      color: value.trim().isEmpty ? AdminColors.secondary : AdminColors.text,
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget serviceRow(CatalogService service) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(service.name,
                style: const TextStyle(fontSize: 14, color: AdminColors.text)),
          ),
          Text('${service.minutes} min',
              style: const TextStyle(fontSize: 12, color: AdminColors.secondary)),
          const SizedBox(width: 14),
          SizedBox(
            width: 76,
            child: Text(formatRupees(priceFor(service, barber.prices)),
                textAlign: TextAlign.right,
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w600, color: AdminColors.text)),
          ),
        ],
      ),
    );
  }

  Widget buildHeader() {
    return Row(
      children: [
        CircleAvatar(
          radius: 32,
          backgroundColor: AdminColors.chartBackground,
          backgroundImage:
              barber.profilePhoto == null ? null : MemoryImage(barber.profilePhoto!),
          child: barber.profilePhoto == null
              ? Text(initials,
                  style: const TextStyle(
                      fontSize: 20, color: AdminColors.primary, fontWeight: FontWeight.w700))
              : null,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(barber.shopName.trim().isEmpty ? 'Unnamed salon' : barber.shopName,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.6,
                    color: AdminColors.text,
                  )),
              const SizedBox(height: 4),
              Text('Owned by ${barber.name}',
                  style: const TextStyle(fontSize: 13, color: AdminColors.secondary)),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final services = offered;

    return Scaffold(
      backgroundColor: AdminColors.background,
      appBar: AppBar(
        backgroundColor: AdminColors.background,
        title: const Text('Application',
            style: TextStyle(fontWeight: FontWeight.w700, color: AdminColors.text)),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: const BoxDecoration(
            color: AdminColors.background,
            border: Border(top: BorderSide(color: AdminColors.border)),
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.pop(context, false),
                  icon: const Icon(Icons.close, size: 18),
                  label: const Text('Reject'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AdminColors.danger,
                    side: const BorderSide(color: AdminColors.dangerBackground, width: 1.5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    minimumSize: const Size.fromHeight(46),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => Navigator.pop(context, true),
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('Approve'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AdminColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    minimumSize: const Size.fromHeight(46),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            buildHeader(),
            const SizedBox(height: 20),
            section('Owner', [
              if (barber.appliedAt != null)
                detail(Icons.event_outlined, 'Applied', adminTimestampLabel(barber.appliedAt!)),
              detail(Icons.person_outline, 'Full name', barber.name),
              detail(Icons.mail_outline, 'Email', barber.email),
              detail(Icons.phone_outlined, 'Phone', barber.contact),
            ]),
            section('Salon', [
              detail(Icons.storefront_outlined, 'Salon name', barber.shopName),
              detail(Icons.location_on_outlined, 'Address', barber.address),
              detail(Icons.badge_outlined, 'Title', barber.title),
              detail(Icons.auto_awesome_outlined, 'Specialties', barber.specialties),
              detail(Icons.notes_outlined, 'About', barber.about),
            ]),
            section('Services', [
              if (services.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 10),
                  child: Text('No services chosen yet',
                      style: TextStyle(fontSize: 14, color: AdminColors.secondary)),
                )
              else
                for (final service in services) serviceRow(service),
            ]),
          ],
        ),
      ),
    );
  }
}
