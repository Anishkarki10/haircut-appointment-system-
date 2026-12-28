// Checks whether an appointment has been reviewed and opens the review screen.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../../constants/shared/app_colors.dart';
import '../../../model/shared/appointment.dart';
import '../../../repo/shared/review_repo.dart';
import '../../../screens/customer/reviews/customer_review_screen.dart';
import '../../shared/review_widgets.dart';

// Review status follows the document, not a local flag, including other devices.
class CustomerReviewAction extends StatefulWidget {
  const CustomerReviewAction({super.key, required this.appointment});
  final CustomerAppointment appointment;

  @override
  State<CustomerReviewAction> createState() => _CustomerReviewActionState();
}

class _CustomerReviewActionState extends State<CustomerReviewAction> {
  // Reuse CustomerReviewRepo from review_repo.dart.
  final _repo = CustomerReviewRepo();
  late Stream<DocumentSnapshot<Map<String, dynamic>>> _stream;
  int _version = 0;
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    // Set up the initial data or controller when this screen opens.
    _stream = _repo.watchBookingReview(widget.appointment.id);
  }

  @override
  void didUpdateWidget(covariant CustomerReviewAction oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.appointment.id != widget.appointment.id) {
      _version++;
      _stream = _repo.watchBookingReview(widget.appointment.id);
    }
  }

  // Opens the review page for the selected completed booking.
  Future<void> openReview() async {
    if (_opening || widget.appointment.status != 'completed') return;
    setState(() => _opening = true);
    try {
      // Reuse CustomerReviewScreen from customer_review_screen.dart.
      await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => CustomerReviewScreen(
          appointmentId: widget.appointment.id, barberName: widget.appointment.barberName)));
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.appointment.status != 'completed') return const SizedBox.shrink();
    // Listen for new stream data and rebuild the displayed section.
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        key: ValueKey(_version), stream: _stream, builder: (context, snapshot) {
      // Handle a failed request separately from an empty result.
      if (snapshot.hasError) {
        return TextButton.icon(onPressed: () => setState(() {
          _version++;
          _stream = _repo.watchBookingReview(widget.appointment.id);
        }), icon: const Icon(Icons.refresh), label: const Text('Retry review status'));
      }
      final doc = snapshot.data;
      if (doc == null || doc.metadata.hasPendingWrites || (doc.metadata.isFromCache && !doc.exists)) {
        return const Text('Checking review status…', style: TextStyle(color: AppColors.secondary, fontSize: 12));
      }
      final reviewed = doc.exists;
      final value = doc.data()?['rating'];
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (reviewed && value is int && value >= 1 && value <= 5) ...[
          // Reuse ReviewStars from review_widgets.dart.
          ReviewStars(rating: value),
          const SizedBox(height: 4),
          Text(doc.metadata.isFromCache ? 'Review submitted · saved' : 'Review submitted',
              style: const TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
        OutlinedButton.icon(
          onPressed: _opening || doc.metadata.isFromCache ? null : openReview,
          icon: Icon(reviewed ? Icons.check_circle_outline : Icons.rate_review_outlined),
          label: Text(reviewed ? 'View your review' : 'Write a review'),
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
        ),
      ]);
    });
  }
}