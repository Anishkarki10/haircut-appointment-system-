import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/barber_theme.dart';
import '../viewmodel/customer/customer_shop_view_model.dart';
import 'customer/customer_app_message.dart';
import 'barber_toast.dart';

/// Warns the barber when a profile change saved but their public shop
/// listing did not update, and lets them retry. Hidden when all is in step.
class BarberSyncBanner extends StatelessWidget {
  const BarberSyncBanner({super.key, this.margin = const EdgeInsets.only(bottom: 12)});
  final EdgeInsetsGeometry margin;

  Future<void> _retry(BuildContext context) async {
    final vm = context.read<ShopViewModel>();
    final ok = await vm.retrySync();
    if (!context.mounted) return;
    showBarberToast(context, ok ? 'Map listing updated' : AppMessage.friendlyError(vm.syncError));
  }

  @override
  Widget build(BuildContext context) {
    if (!context.watch<ShopViewModel>().needsSync) return const SizedBox.shrink();
    return Container(
      margin: margin,
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: BoxDecoration(
        color: BarberColors.cream,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: BarberColors.amber.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.sync_problem, size: 20, color: BarberColors.amber),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Saved to your profile, but customers still see your old shop details.',
              style: barberText(12.5, color: BarberColors.ink, height: 1.35),
            ),
          ),
          TextButton(
            onPressed: () => _retry(context),
            child: Text('Retry', style: barberText(13.5, weight: FontWeight.w800, color: BarberColors.green)),
          ),
        ],
      ),
    );
  }
}
