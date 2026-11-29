import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/review_data.dart';

/// Published reviews for one product. Shared by the PDP's reviews preview
/// and the full reviews screen so both read the same cache.
final productReviewsProvider =
    FutureProvider.autoDispose.family<List<ProductReview>, String>(
  (ref, productId) =>
      ref.watch(reviewsRepositoryProvider).listForProduct(productId),
);

/// Star (1–5) → count, for [RatingSummary].
Map<int, int> ratingHistogram(List<ProductReview> reviews) {
  final map = {for (var s = 1; s <= 5; s++) s: 0};
  for (final r in reviews) {
    final star = r.rating.clamp(1, 5);
    map[star] = map[star]! + 1;
  }
  return map;
}

double averageRating(List<ProductReview> reviews) {
  if (reviews.isEmpty) return 0;
  return reviews.fold<int>(0, (sum, r) => sum + r.rating) / reviews.length;
}
