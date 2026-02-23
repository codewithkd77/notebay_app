import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/earning_model.dart';
import '../services/api_service.dart';

/// Provider: seller's earnings with commission breakdown.
final earningsProvider =
    FutureProvider.autoDispose<List<Earning>>((ref) async {
  final response = await ApiService().dio.get('/purchase/earnings');
  return (response.data as List)
      .map((json) => Earning.fromJson(json))
      .toList();
});
