import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/service_catalog.dart';
import '../widgets/primary_button.dart';
import '../widgets/shop_model.dart';

class CustomerBookingScreen extends StatefulWidget {
  const CustomerBookingScreen({
    super.key,
    required this.shop,
    this.isDemo = false,
  });

  final ShopModel shop;
  final bool isDemo;

  @override
  State<CustomerBookingScreen> createState() => _CustomerBookingScreenState();
}

class _CustomerBookingScreenState extends State<CustomerBookingScreen> {
  // Keep the selection on this page until the booking backend is ready.
  final List<String> selectedServices = [];

  // Real shops only show the services their barber has published.
  // The demo menu is just for testing the selection UI.
  List<CatalogService> get services {
    if (widget.isDemo) return serviceCatalog;
    return serviceCatalog.where((service) {
      return widget.shop.services.contains(service.id);
    }).toList();
  }

  void toggleService(String id) {
    setState(() {
      if (selectedServices.contains(id)) {
        selectedServices.remove(id);
      } else {
        selectedServices.add(id);
      }
    });
  }

  // Use the shared catalog prices and durations rather than hardcoded values.
  int get totalPrice {
    int total = 0;
    for (final service in services) {
      if (selectedServices.contains(service.id)) total += service.price;
    }
    return total;
  }

  int get totalMinutes {
    int total = 0;
    for (final service in services) {
      if (selectedServices.contains(service.id)) total += service.minutes;
    }
    return total;
  }

  // Show the shop chosen on the map, without inventing photos or ratings.
  Widget shopHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.selected,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.avatar,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.content_cut, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.shop.name, style: const TextStyle(
                  fontSize: 17, fontWeight: FontWeight.w700,
                  color: AppColors.text,
                )),
                const SizedBox(height: 4),
                Text(widget.shop.address.isEmpty ? 'Address not listed' : widget.shop.address,
                    style: const TextStyle(fontSize: 13, color: AppColors.secondary)),
                if (widget.isDemo)
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text('Sample shop · demo menu in NPR',
                        style: TextStyle(fontSize: 12, color: AppColors.secondary)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // The whole service row is tappable, not just the checkbox.
  Widget serviceCard(CatalogService service) {
    final selected = selectedServices.contains(service.id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? AppColors.selected : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: CheckboxListTile(
          value: selected,
          onChanged: (_) => toggleService(service.id),
          activeColor: AppColors.primary,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          title: Text(service.name, style: const TextStyle(
            color: AppColors.text, fontSize: 15, fontWeight: FontWeight.w600,
          )),
          subtitle: Text('${service.minutes} min  •  ${formatRupees(service.price)}',
              style: const TextStyle(color: AppColors.secondary, fontSize: 13)),
        ),
      ),
    );
  }

  // The next booking step will use real availability from the backend.
  Widget availabilityNote() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.muted,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.calendar_today_outlined, size: 20, color: AppColors.primary),
          SizedBox(width: 12),
          Expanded(child: Text(
            'Appointment times are not available yet. You can choose services, but no booking will be placed.',
            style: TextStyle(color: AppColors.secondary, fontSize: 13, height: 1.4),
          )),
        ],
      ),
    );
  }

  // Keep the running total visible while the customer scrolls the menu.
  Widget bookingSummary() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(
                  '${selectedServices.length} selected · $totalMinutes min',
                  style: const TextStyle(color: AppColors.secondary, fontSize: 13),
                )),
                Text(formatRupees(totalPrice), style: const TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.text,
                )),
              ],
            ),
            const SizedBox(height: 12),
            // Leave confirmation disabled until real slots can be reserved.
            const PrimaryButton(label: 'Booking unavailable', onPressed: null),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: AppColors.text,
        title: const Text('Book appointment', style: TextStyle(
          fontSize: 18, fontWeight: FontWeight.w700,
        )),
        centerTitle: true,
      ),
      // The content scrolls on smaller screens. The back button returns to the map.
      body: SafeArea(
        top: false,
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
          children: [
            shopHeader(),
            const SizedBox(height: 24),
            const Text('Choose services', style: TextStyle(
              color: AppColors.text, fontSize: 19, fontWeight: FontWeight.w700,
            )),
            const SizedBox(height: 5),
            const Text('Select one or more services for your visit.',
                style: TextStyle(color: AppColors.secondary, fontSize: 13)),
            const SizedBox(height: 14),
            if (services.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('This shop has not published any services yet.',
                    style: TextStyle(color: AppColors.secondary)),
              ),
            for (final service in services) serviceCard(service),
            const SizedBox(height: 16),
            availabilityNote(),
          ],
        ),
      ),
      bottomNavigationBar: bookingSummary(),
    );
  }
}
