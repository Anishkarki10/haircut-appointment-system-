
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/notification_service.dart';

class CustomerReviewScreen extends StatefulWidget {
  final String appointmentId;
  final String barberName;

  const CustomerReviewScreen({
    super.key,
    required this.appointmentId,
    required this.barberName,
  });

  @override
  State<CustomerReviewScreen> createState() =>
      _CustomerReviewScreenState();
}

class _CustomerReviewScreenState
    extends State<CustomerReviewScreen> {

  static const Color green = Color(0xFF23664E);

  final TextEditingController commentController =
  TextEditingController();

  int rating = 0;
  bool isSubmitting = false;

  Future<void> submitReview() async {
    if (rating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a rating')),
      );
      return;
    }

    setState(() => isSubmitting = true);

    try {
      await FirebaseFirestore.instance
          .collection('reviews')
          .add({
        'appointmentId': widget.appointmentId,
        'barberName': widget.barberName,
        'rating': rating,
        'comment': commentController.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Cancel reminder only after Firebase saves the review.
      await NotificationService.cancelReviewReminder(
        widget.appointmentId,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Thank you! Your review was submitted.'),
          backgroundColor: green,
        ),
      );

      Navigator.pop(context);

    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to submit review: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => isSubmitting = false);
      }
    }
  }

  @override
  void dispose() {
    commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFCFDFC),
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: const Text(
          'Write a Review',
          style: TextStyle(
            color: green,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: const Color(0xFFFCFDFC),
        iconTheme: const IconThemeData(color: green),
      ),
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(22, 22, 22, 22 + MediaQuery.paddingOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [

            const SizedBox(height: 25),

            const Icon(
              Icons.rate_review_outlined,
              color: green,
              size: 65,
            ),

            const SizedBox(height: 20),

            const Text(
              'How was your haircut?',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: green,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'Share your experience with ${widget.barberName}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.black54,
                fontSize: 14,
              ),
            ),

            const SizedBox(height: 30),

            Wrap(
              alignment: WrapAlignment.center,
              children: List.generate(5, (index) {
                return IconButton(
                  onPressed: () {
                    setState(() {
                      rating = index + 1;
                    });
                  },
                  icon: Icon(
                    index < rating
                        ? Icons.star
                        : Icons.star_border,
                    color: const Color(0xFFD58B32),
                    size: 42,
                  ),
                );
              }),
            ),

            Text(
              rating == 0
                  ? 'Tap to rate'
                  : '$rating out of 5 stars',
              style: const TextStyle(
                color: green,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 30),

            TextField(
              controller: commentController,
              maxLines: 5,
              decoration: InputDecoration(
                hintText: 'Write about your experience...',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: Color(0xFFE5EAE6),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                    color: Color(0xFFE5EAE6),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: isSubmitting ? null : submitReview,
                style: ElevatedButton.styleFrom(
                  backgroundColor: green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: isSubmitting
                    ? const CircularProgressIndicator(
                  color: Colors.white,
                )
                    : const Text(
                  'Submit Review',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}