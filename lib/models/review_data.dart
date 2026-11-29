import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/api_client.dart';
import '../core/network/api_envelope.dart';

/// One published review, from `GET /reviews/product/{productId}`. Live on
/// submit; staff can hide it later from the admin panel.
class ProductReview {
  const ProductReview({
    required this.id,
    required this.rating,
    required this.comment,
    required this.userName,
    required this.createdAt,
    this.purchaseLabel,
  });

  final String id;
  final int rating;
  final String? comment;
  final String userName;
  final DateTime createdAt;

  /// "Bought 2 months ago" when the reviewer bought the product — coarse by
  /// design, the API never sends the order date. Null for non-buyers.
  final String? purchaseLabel;

  factory ProductReview.fromJson(Map<String, dynamic> json) {
    return ProductReview(
      id: json['id'] as String,
      rating: (json['rating'] as num).toInt(),
      comment: json['comment'] as String?,
      userName: json['userName'] as String? ?? 'IrriKart customer',
      purchaseLabel: json['purchaseLabel'] as String?,
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '')?.toLocal() ??
              DateTime.now(),
    );
  }
}

class ReviewsRepository {
  ReviewsRepository(this._dio);

  final Dio _dio;

  Future<List<ProductReview>> listForProduct(String productId) => apiRequest(
        () => _dio.get<dynamic>('/reviews/product/$productId'),
        (data) => (data as List)
            .map((e) => ProductReview.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  /// Any signed-in user, one review per product — 409 means "already
  /// reviewed". The server links it to the caller's purchase, if any.
  Future<void> submit({
    required String productId,
    required int rating,
    String? comment,
  }) =>
      apiRequest(
        () => _dio.post<dynamic>(
          '/reviews',
          data: {
            'productId': productId,
            'rating': rating,
            if (comment != null && comment.trim().isNotEmpty)
              'comment': comment.trim(),
          },
        ),
        (_) {},
      );
}

final reviewsRepositoryProvider = Provider<ReviewsRepository>(
  (ref) => ReviewsRepository(ref.watch(dioProvider)),
);
