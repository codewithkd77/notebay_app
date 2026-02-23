import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/purchase_model.dart';
import '../services/api_service.dart';

/// Provider: buyer's purchases.
final purchasesProvider =
    FutureProvider.autoDispose<List<Purchase>>((ref) async {
  final response = await ApiService().dio.get('/purchase/my');
  return (response.data as List)
      .map((json) => Purchase.fromJson(json))
      .toList();
});

/// Create a Razorpay order for a product.
Future<Map<String, dynamic>> createPaymentOrder(String productId) async {
  final response = await ApiService().dio.post('/payment/create-order', data: {
    'product_id': productId,
  });
  return response.data as Map<String, dynamic>;
}

/// Get signed URL after purchase.
Future<Map<String, dynamic>> getSignedUrl(String productId) async {
  final response = await ApiService().dio.get('/pdf/$productId/access');
  return response.data as Map<String, dynamic>;
}
