import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../constants/customer/customer_app_colors.dart';
import '../../model/customer/customer_appointment.dart';
import '../../repo/customer/customer_review_repo.dart';
import '../../screens/customer/customer_review_screen.dart';

// Stable subscription, so typing, scrolling and parent rebuilds do not
// restart the review listener. Each shop has its own query.
class ShopReviewBuilder extends StatefulWidget {
  const ShopReviewBuilder({super.key, required this.barberId, required this.builder});
  final String barberId;
  final Widget Function(BuildContext, AsyncSnapshot<ShopReviewFeed>, VoidCallback) builder;

  @override
  State<ShopReviewBuilder> createState() => _ShopReviewBuilderState();
}

class _ShopReviewBuilderState extends State<ShopReviewBuilder> {
  final _repo = CustomerReviewRepo();
  late Stream<ShopReviewFeed> _stream;
  int _version = 0;

  @override
  void initState() {
    super.initState();
    _stream = _repo.watchShopReviews(widget.barberId);
  }

  @override
  void didUpdateWidget(covariant ShopReviewBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.barberId != widget.barberId) {
      _version++;
      _stream = _repo.watchShopReviews(widget.barberId);
    }
  }

  void retry() => setState(() {
    _version++;
    _stream = _repo.watchShopReviews(widget.barberId);
  });

  @override
  Widget build(BuildContext context) => StreamBuilder<ShopReviewFeed>(
      key: ValueKey(_version), stream: _stream,
      builder: (context, snapshot) => widget.builder(context, snapshot, retry));
}

// Use the same verified ratings in Discover, Favourites, Map and shop details.
class ShopRatingRow extends StatelessWidget {
  const ShopRatingRow({super.key, required this.barberId, this.fontSize = 12});
  final String barberId;
  final double fontSize;

  @override
  Widget build(BuildContext context) => ShopReviewBuilder(barberId: barberId,
      builder: (context, snapshot, retry) {
        final feed = snapshot.hasError ? null : snapshot.data;
        final hasReviews = feed != null && feed.count > 0;
        final String label;
        if (snapshot.hasError) {
          label = 'Rating unavailable';
        } else if (feed == null || (feed.isCached && feed.count == 0)) {
          label = 'Checking ratings…';
        } else {
          label = '${feed.label}${feed.isCached ? ' · saved' : ''}';
        }
        return Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(hasReviews ? Icons.star_rounded : Icons.star_outline_rounded,
              color: hasReviews ? AppColors.star : AppColors.secondary, size: 16),
          const SizedBox(width: 4),
          Flexible(child: Text(label, style: TextStyle(color: AppColors.secondary, fontSize: fontSize))),
        ]);
      });
}

class ReviewStars extends StatelessWidget {
  const ReviewStars({super.key, required this.rating});
  final int rating;
  @override
  Widget build(BuildContext context) => Semantics(
    label: '$rating out of 5 stars',
    child: ExcludeSemantics(child: Wrap(spacing: 2,
        children: List.generate(5, (i) => Icon(i < rating ? Icons.star_rounded : Icons.star_border_rounded,
            color: AppColors.star, size: 17)))),
  );
}

// Review status follows the document, not a local flag, including other devices.
class CustomerReviewAction extends StatefulWidget {
  const CustomerReviewAction({super.key, required this.appointment});
  final CustomerAppointment appointment;

  @override
  State<CustomerReviewAction> createState() => _CustomerReviewActionState();
}

class _CustomerReviewActionState extends State<CustomerReviewAction> {
  final _repo = CustomerReviewRepo();
  late Stream<DocumentSnapshot<Map<String, dynamic>>> _stream;
  int _version = 0;
  bool _opening = false;

  @override
  void initState() {
    super.initState();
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

  Future<void> openReview() async {
    if (_opening || widget.appointment.status != 'completed') return;
    setState(() => _opening = true);
    try {
      await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => CustomerReviewScreen(
          appointmentId: widget.appointment.id, barberName: widget.appointment.barberName)));
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.appointment.status != 'completed') return const SizedBox.shrink();
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        key: ValueKey(_version), stream: _stream, builder: (context, snapshot) {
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

// The same real review feed appears on the customer's shop details and barber profile.
class ShopReviewsSection extends StatelessWidget {
  const ShopReviewsSection({super.key, required this.barberId});
  final String barberId;

  @override
  Widget build(BuildContext context) => ShopReviewBuilder(barberId: barberId,
      builder: (context, snapshot, retry) {
        if (snapshot.hasError) {
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Could not load reviews.', style: TextStyle(color: AppColors.secondary)),
            TextButton(onPressed: retry, child: const Text('Retry')),
          ]);
        }
        final feed = snapshot.data;
        if (feed == null || (feed.isCached && feed.count == 0)) {
          return const Text('Checking reviews…', style: TextStyle(color: AppColors.secondary));
        }
        if (feed.count == 0) {
          return const Text('No reviews yet. Reviews appear after completed visits.',
              style: TextStyle(color: AppColors.secondary, fontSize: 13));
        }
        return _ReviewList(key: ValueKey(barberId), feed: feed);
      });
}

class _ReviewList extends StatefulWidget {
  const _ReviewList({super.key, required this.feed});
  final ShopReviewFeed feed;
  @override
  State<_ReviewList> createState() => _ReviewListState();
}

class _ReviewListState extends State<_ReviewList> {
  int _limit = 3;
  int _sort = 0;

  String dateLabel(DateTime? date) {
    if (date == null) return '';
    final nepal = date.toUtc().add(const Duration(hours: 5, minutes: 45));
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${nepal.day} ${months[nepal.month - 1]} ${nepal.year}';
  }

  @override
  Widget build(BuildContext context) {
    final feed = widget.feed;
    final sorted = feed.reviews.toList();
    if (_sort != 0) {
      sorted.sort((a, b) {
        final order = _sort == 1 ? b.rating.compareTo(a.rating) : a.rating.compareTo(b.rating);
        if (order != 0) return order;
        return (b.createdAt?.millisecondsSinceEpoch ?? 0).compareTo(a.createdAt?.millisecondsSinceEpoch ?? 0);
      });
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
        const Icon(Icons.star_rounded, color: AppColors.star, size: 27),
        Text('${feed.average.toStringAsFixed(1)}/5', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.text)),
        Text('${feed.count} ${feed.count == 1 ? 'review' : 'reviews'}', style: const TextStyle(color: AppColors.secondary)),
      ]),
      if (feed.isCached) const Text('Showing saved reviews.', style: TextStyle(fontSize: 12, color: AppColors.secondary)),
      const SizedBox(height: 12),
      for (int star = 5; star >= 1; star--)
        Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Row(children: [
          SizedBox(width: 32, child: Text('$star ★')),
          Expanded(child: LinearProgressIndicator(
            value: feed.reviews.where((r) => r.rating == star).length / feed.count,
            color: AppColors.star, backgroundColor: AppColors.avatar,
          )),
          const SizedBox(width: 8),
          Text('${feed.reviews.where((r) => r.rating == star).length}'),
        ])),
      const SizedBox(height: 12),
      Wrap(spacing: 8, children: [
        for (final entry in ['Most recent', 'Highest rated', 'Lowest rated'].asMap().entries)
          ChoiceChip(label: Text(entry.value), selected: _sort == entry.key,
              onSelected: (_) => setState(() { _sort = entry.key; _limit = 3; })),
      ]),
      const SizedBox(height: 12),
      for (final review in sorted.take(_limit))
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppColors.surface,
              borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [Icon(Icons.verified_outlined, color: AppColors.primary, size: 17),
              SizedBox(width: 6), Expanded(child: Text('Verified customer',
                  style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.primary)))]),
            const SizedBox(height: 8),
            ReviewStars(rating: review.rating),
            if (review.createdAt != null) ...[
              const SizedBox(height: 4), Text(dateLabel(review.createdAt), style: const TextStyle(color: AppColors.secondary, fontSize: 12)),
            ],
            const SizedBox(height: 8),
            Text(review.comment.isEmpty ? 'Rating only' : review.comment,
                style: const TextStyle(fontSize: 14, height: 1.4, color: AppColors.text)),
          ]),
        ),
      if (_limit < feed.count)
        TextButton(onPressed: () => setState(() => _limit += 10), child: const Text('Show more reviews')),
    ]);
  }
}
