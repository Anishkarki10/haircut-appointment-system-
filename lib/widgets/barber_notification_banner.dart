import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/barber_theme.dart';
import '../model/booking_event.dart';
import '../model/booking_notification_model.dart';
import '../viewmodel/notification_viewmodel.dart';


class BarberNotificationBanner extends StatefulWidget {
  const BarberNotificationBanner({super.key, this.onOpen});

  final ValueChanged<BookingNotificationModel>? onOpen;

  @override
  State<BarberNotificationBanner> createState() => _BarberNotificationBannerState();
}

class _BarberNotificationBannerState extends State<BarberNotificationBanner> {
  NotificationViewModel? _vm;
  BookingNotificationModel? _shown;
  String? _lastSeenId;
  bool _visible = false;
  Timer? _hideTimer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final vm = context.read<NotificationViewModel>();
    if (vm != _vm) {
      _vm?.removeListener(_check);
      _vm = vm..addListener(_check);
      _lastSeenId = vm.latest?.id; // don't replay old notifications
    }
  }

  void _check() {
    final latest = _vm?.latest;
    if (latest == null || latest.id == _lastSeenId) return;
    _lastSeenId = latest.id;
    setState(() {
      _shown = latest;
      _visible = true;
    });
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 5), _hide);
  }

  void _hide() {
    if (mounted) setState(() => _visible = false);
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _vm?.removeListener(_check);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = _shown;
    final cancelled = n?.type == BookingEventType.cancelledByCustomer;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        child: AnimatedSlide(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          offset: _visible ? Offset.zero : const Offset(0, -1.6),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 250),
            opacity: _visible ? 1 : 0,
            child: n == null
                ? const SizedBox.shrink()
                : Material(
              color: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: BarberColors.line),
              ),
              shadowColor: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: _visible
                    ? () {
                  _hide();
                  _vm?.markRead(n.id); // US72 – seen via the banner
                  widget.onOpen?.call(n);
                }
                    : null,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: BarberColors.ink.withValues(alpha: 0.10),
                        blurRadius: 28,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: cancelled ? const Color(0xFFF9E5E3) : BarberColors.mint,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          cancelled ? Icons.event_busy_outlined : Icons.notifications_active_outlined,
                          size: 20,
                          color: cancelled ? BarberColors.red : BarberColors.green,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(n.title, style: barberText(14, weight: FontWeight.w800)),
                            const SizedBox(height: 2),
                            Text(n.message, style: barberText(12, color: BarberColors.muted), maxLines: 2),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Dismiss',
                        icon: const Icon(Icons.close, size: 18, color: BarberColors.muted),
                        onPressed: _hide,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
