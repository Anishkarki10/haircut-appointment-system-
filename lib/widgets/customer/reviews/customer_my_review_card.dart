// Displays a review written by the customer with the related shop details.
import 'package:flutter/material.dart';
import '../../../constants/shared/app_colors.dart';
import '../../../repo/shared/review_repo.dart';
import '../../shared/review_widgets.dart';

class CustomerMyReviewCard extends StatelessWidget {
  const CustomerMyReviewCard({super.key, required this.target, required this.onTap});

  final ReviewTarget target;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    // Read the linked booking and review from ReviewTarget.
    final booking = target.appointment;
    final review = target.review!;
    return Card(
      elevation: 0,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: ListTile(
        onTap: onTap,
        title: Text(booking.shopName.isEmpty ? booking.barberName : booking.shopName,
            style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 6),
          // Reuse ReviewStars from review_widgets.dart.
          ReviewStars(rating: review.rating),
          const SizedBox(height: 4),
          Text(reviewDateLabel(review.createdAt)),
          // Only show the written review if the customer entered a comment.
          if (review.comment.isNotEmpty)
            Text(review.comment, maxLines: 3, overflow: TextOverflow.ellipsis),
        ]),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}