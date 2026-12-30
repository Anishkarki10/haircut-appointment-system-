// Used by Customer · Bookings · Write Review.
// Connects a rating and comment to a completed appointment.
// Lets the customer rate and review a completed appointment.
import 'package:flutter/material.dart';

import '../../../constants/app_colors.dart';
import '../../../repo/review_repo.dart';
import '../../../utils/customer/notifications/customer_notification_service.dart';
import '../../../widgets/shared/app_message.dart';
import '../../../widgets/shared/primary_button.dart';
import '../../../widgets/customer/navigation_and_layout/customer_page_header.dart';

class CustomerReviewScreen extends StatefulWidget {
  const CustomerReviewScreen({super.key, required this.appointmentId,
    required this.barberName});
  final String appointmentId;
  // Retained for older callers. The displayed name comes from the real booking.
  final String barberName;

  @override
  State<CustomerReviewScreen> createState() => _CustomerReviewScreenState();
}

class _CustomerReviewScreenState extends State<CustomerReviewScreen> {
  // Reuse CustomerReviewRepo from review_repo.dart.
  final _repo = CustomerReviewRepo();
  final _comment = TextEditingController();
  late Future<ReviewTarget> _target;
  int rating = 0;
  bool submitting = false;
  bool saved = false;
  bool get hasDraft => !saved && (rating != 0 || _comment.text.trim().isNotEmpty);

  // Confirms whether to leave without saving the review.
  // Give the customer a chance to keep writing before the review form closes.
  Future<void> askToDiscard() async {
    if (submitting || !hasDraft || ModalRoute.of(context)?.isCurrent != true) return;
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        scrollable: true,
        title: const Text('Discard your review?'),
        content: const Text('Your rating and comment have not been submitted.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Keep editing')),
          TextButton(onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Discard')),
        ],
      ),
    );
    if (mounted && discard == true && !submitting && !saved) Navigator.pop(context);
  }
  String? error;

  @override
  void initState() {
    super.initState();
    // Set up the initial data or controller when this screen opens.
    _target = _repo.loadTarget(widget.appointmentId);
  }

  @override
  void dispose() {
    // Release the controllers and listeners when this object is disposed.
    _comment.dispose();
    super.dispose();
  }

  // Converts the review error into a message the customer can read.
  String friendly(Object e) => e is ReviewException ? e.message :
  // Use the shared AppMessage helper from app_message.dart.
  AppMessage.friendlyError(e.toString(), fallback: 'Could not load or save the review. Please try again.');

  // Checks the input and submits it through the relevant action.
  Future<void> submit(ReviewTarget target) async {
    if (saved || submitting || target.review != null) return;
    if (_comment.text.trim().length > 500) {
      setState(() => error = 'Shorten your comment. Some symbols count more than once.');
      return;
    }
    if (rating == 0) {
      setState(() => error = 'Please choose a star rating.');
      return;
    }
    // Close the keyboard before starting the next action.
    FocusScope.of(context).unfocus();
    setState(() { submitting = true; error = null; });
    try {
      final created = await _repo.submit(bookingId: widget.appointmentId,
          customerId: target.appointment.customerId, rating: rating, comment: _comment.text);
      // Notification cleanup is best effort, never a reason to report a failed save.
      try {
        await NotificationService.cancelReviewReminder(widget.appointmentId)
            .timeout(const Duration(seconds: 2));
      } catch (_) {
        // The review was already saved, even if local reminder cleanup failed.
      }
      // The screen may have closed while waiting for an async request.
      if (!mounted) return;
      setState(() {
        saved = true;
        submitting = false;
      });
      AppMessage.show(context, title: created ? 'Thank you for your review!' : 'Already reviewed',
          message: created ? 'Your rating and feedback are now visible to the shop.' :
          'This appointment already has a review. Only one review is allowed per visit.',
          type: MessageType.success);
      // Pop after the busy PopScope is rebuilt.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ModalRoute.of(context)?.isCurrent == true) Navigator.pop(context, true);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { submitting = false; error = friendly(e); });
    }
  }

  // Displays the rating stars and lets the customer select a rating.
  Widget starPicker(int value, {required bool readOnly}) => Wrap(
    alignment: WrapAlignment.center,
    children: List.generate(5, (index) => IconButton(
      tooltip: '${index + 1} ${index == 0 ? 'star' : 'stars'}',
      onPressed: readOnly || submitting ? null : () => setState(() {
        rating = index + 1;
        error = null;
      }),
      icon: Icon(index < value ? Icons.star_rounded : Icons.star_border_rounded,
          size: 36, color: AppColors.star),
    )),
  );

  // Shares the card style used in the review form.
  Widget panel(ReviewTarget target) {
    final booking = target.appointment;
    final existing = target.review;
    final chosen = existing?.rating ?? rating;
    final labels = ['Tap a star to rate', 'Poor', 'Fair', 'Good', 'Very good', 'Excellent'];
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppColors.surface, AppColors.selected],
            begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Icon(Icons.rate_review_outlined, size: 42, color: AppColors.primary),
        const SizedBox(height: 16),
        Text(existing == null ? 'How was your visit?' : 'Your review', textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.text)),
        const SizedBox(height: 10),
        Text(booking.shopName.isEmpty ? booking.barberName : booking.shopName,
            textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.primary)),
        const SizedBox(height: 4),
        Text('${booking.serviceLabel} · ${booking.dateLabel}', textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AppColors.secondary)),
        const SizedBox(height: 18),
        starPicker(chosen, readOnly: existing != null),
        Text(chosen == 0 ? labels[0] : '$chosen/5 · ${labels[chosen]}', textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
        const SizedBox(height: 20),
        if (existing != null) ...[
          Text(existing.comment.isEmpty ? 'Rating only' : existing.comment,
              style: const TextStyle(color: AppColors.text, height: 1.5)),
          const SizedBox(height: 12),
          const Text('Review submitted · Verified visit', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
        ] else ...[
          TextField(controller: _comment, enabled: !submitting, maxLines: 5, maxLength: 500,
              onChanged: (_) => setState(() => error = null),
              decoration: InputDecoration(labelText: 'Your feedback (optional)',
                  hintText: 'Tell others about your experience', filled: true, fillColor: AppColors.surface,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)))),
          const Text('Your rating and comment will be visible to signed-in users. Do not include private information.',
              style: TextStyle(color: AppColors.secondary, fontSize: 12, height: 1.4)),
          if (error != null) ...[
            const SizedBox(height: 12),
            AppMessage.inlineError(error!),
          ],
          const SizedBox(height: 18),
          // Reuse PrimaryButton from primary_button.dart.
          PrimaryButton(label: submitting ? 'Submitting…' : 'Submit review',
              icon: Icons.star_outline, onPressed: submitting ? null : () => submit(target)),
        ],
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !submitting && !hasDraft,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop) askToDiscard();
    },
    child: Scaffold(
      backgroundColor: AppColors.background,
      // Reuse CustomerPageBody from customer_page_header.dart.
      body: CustomerPageBody(
        // Reuse CustomerPageHeader from customer_page_header.dart.
        header: CustomerPageHeader(title: 'Review appointment', showBack: true,
            onBack: submitting ? null : () => Navigator.maybePop(context)),
        child: FutureBuilder<ReviewTarget>(future: _target, builder: (context, snapshot) {
          // Show the loading state until the first result arrives.
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return Center(child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: Column(
              mainAxisSize: MainAxisSize.min, children: [
              Text(friendly(snapshot.error ?? const ReviewException('Appointment unavailable.')),
                  textAlign: TextAlign.center),
              TextButton(onPressed: () => setState(() => _target = _repo.loadTarget(widget.appointmentId)),
                  child: const Text('Retry')),
            ],
            )));
          }
          return ListView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(18), children: [panel(snapshot.data!)]);
        }),
      ),
    ),
  );
}