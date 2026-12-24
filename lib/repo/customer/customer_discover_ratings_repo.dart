import 'dart:async';

import '../../repo/shared/review_repo.dart';

// One review listener per shop, even if it appears in both lists.
class CustomerDiscoverRatingsRepo {
  final repo = CustomerReviewRepo();
  final feeds = <String, ShopReviewFeed>{};
  final errors = <String>{};
  final _listeners = <String, StreamSubscription<ShopReviewFeed>>{};
  final _timers = <String, Timer>{};

  void sync(Set<String> ids, void Function() onChanged) {
    for (final id in _listeners.keys.toList()) {
      if (!ids.contains(id)) {
        _stop(id);
      }
    }
    for (final id in ids) {
      if (!_listeners.containsKey(id)) {
        _listen(id, onChanged);
      }
    }
  }

  void _listen(String id, void Function() onChanged) {
    // Let the rest of the shops load if one review request is slow.
    _timers[id] = Timer(const Duration(seconds: 10), () {
      errors.add(id);
      onChanged();
    });

    _listeners[id] = repo.watchShopReviews(id).listen((feed) {
      _timers.remove(id)?.cancel();
      feeds[id] = feed;
      errors.remove(id);
      onChanged();
    }, onError: (Object error) {
      _timers.remove(id)?.cancel();
      errors.add(id);
      onChanged();
    });
  }

  void _stop(String id) {
    _timers.remove(id)?.cancel();
    _listeners.remove(id)?.cancel();
    feeds.remove(id);
    errors.remove(id);
  }

  // Stop listening on retry, logout and when leaving the customer screens.
  void clear() {
    for (final id in _listeners.keys.toList()) {
      _stop(id);
    }
  }
}