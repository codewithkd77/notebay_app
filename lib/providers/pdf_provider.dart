import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/pdf_product.dart';
import '../services/api_service.dart';

/// Provider: list of all marketplace products.
final productsProvider = FutureProvider.autoDispose<List<PdfProduct>>((
  ref,
) async {
  final response = await ApiService().dio.get('/pdf/list');
  return (response.data as List)
      .where(
        (json) =>
            (json is Map<String, dynamic>) &&
            (json['review_status'] == null ||
                json['review_status'] == 'approved'),
      )
      .map((json) => PdfProduct.fromJson(json))
      .toList();
});

/// List marketplace products with pagination.
Future<List<PdfProduct>> listProducts({int page = 1, int limit = 20}) async {
  final response = await ApiService().dio.get(
    '/pdf/list',
    queryParameters: {'page': page, 'limit': limit},
  );
  return (response.data as List)
      .where(
        (json) =>
            (json is Map<String, dynamic>) &&
            (json['review_status'] == null ||
                json['review_status'] == 'approved'),
      )
      .map((json) => PdfProduct.fromJson(json))
      .toList();
}

/// Provider: single product by ID.
final productDetailProvider = FutureProvider.autoDispose
    .family<PdfProduct, String>((ref, id) async {
      final response = await ApiService().dio.get('/pdf/$id');
      return PdfProduct.fromJson(response.data);
    });

/// Lookup a product by short code.
Future<PdfProduct> lookupProductByCode(String code) async {
  final response = await ApiService().dio.get('/pdf/code/$code');
  return PdfProduct.fromJson(response.data);
}

/// Search products by title, description, or code.
Future<List<PdfProduct>> searchProducts(String query) async {
  final response = await ApiService().dio.get(
    '/pdf/search',
    queryParameters: {'q': query},
  );
  return (response.data as List)
      .where(
        (json) =>
            (json is Map<String, dynamic>) &&
            (json['review_status'] == null ||
                json['review_status'] == 'approved'),
      )
      .map((json) => PdfProduct.fromJson(json))
      .toList();
}

/// Provider: seller's own products.
final sellerProductsProvider = FutureProvider.autoDispose<List<PdfProduct>>((
  ref,
) async {
  final response = await ApiService().dio.get('/pdf/my');
  return (response.data as List)
      .map((json) => PdfProduct.fromJson(json))
      .toList();
});

/// Upload a PDF product (seller).
Future<PdfProduct> uploadPdf({
  required String title,
  required String authorName,
  required String description,
  required double mrp,
  required double price,
  required bool allowDownload,
  required String filePath,
  required String fileName,
  String? coverPath,
  String? coverFileName,
}) async {
  final formDataMap = {
    'title': title,
    'author_name': authorName,
    'description': description,
    'mrp': mrp.toString(),
    'price': price.toString(),
    'allow_download': allowDownload.toString(),
    'file': await MultipartFile.fromFile(filePath, filename: fileName),
  };

  if (coverPath != null && coverFileName != null) {
    formDataMap['cover'] = await MultipartFile.fromFile(
      coverPath,
      filename: coverFileName,
    );
  }

  final formData = FormData.fromMap(formDataMap);

  final response = await ApiService().dio.post(
    '/pdf',
    data: formData,
    options: Options(contentType: 'multipart/form-data'),
  );

  return PdfProduct.fromJson(response.data);
}

/// Delete a PDF product (seller only).
Future<void> deleteProduct(String productId) async {
  await ApiService().dio.delete('/pdf/$productId');
}

/// Update product price (seller only).
Future<PdfProduct> updateProductPrice(String productId, double newPrice) async {
  final response = await ApiService().dio.put(
    '/pdf/$productId/price',
    data: {'price': newPrice},
  );
  return PdfProduct.fromJson(response.data);
}

/// Update full product metadata (seller only).
Future<PdfProduct> updateProductDetails({
  required String productId,
  String? title,
  String? authorName,
  String? description,
  double? mrp,
  double? price,
  bool? allowDownload,
  String? coverPath,
  String? coverFileName,
}) async {
  final formDataMap = <String, dynamic>{};
  if (title != null) formDataMap['title'] = title;
  if (authorName != null) formDataMap['author_name'] = authorName;
  if (description != null) formDataMap['description'] = description;
  if (mrp != null) formDataMap['mrp'] = mrp.toString();
  if (price != null) formDataMap['price'] = price.toString();
  if (allowDownload != null) {
    formDataMap['allow_download'] = allowDownload.toString();
  }
  if (coverPath != null && coverFileName != null) {
    formDataMap['cover'] = await MultipartFile.fromFile(
      coverPath,
      filename: coverFileName,
    );
  }

  final response = await ApiService().dio.put(
    '/pdf/$productId',
    data: FormData.fromMap(formDataMap),
    options: Options(contentType: 'multipart/form-data'),
  );
  return PdfProduct.fromJson(response.data);
}
