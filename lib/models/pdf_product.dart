class PdfProduct {
  final String id;
  final String? sellerId;
  final String? shortCode;
  final String title;
  final String? authorName;
  final String? description;
  final double? mrp;
  final double price;
  final bool allowDownload;
  final bool? isActive;
  final String? reviewStatus;
  final String? rejectionReason;
  final String? sellerName;
  final String? coverUrl;
  final DateTime? createdAt;

  PdfProduct({
    required this.id,
    this.sellerId,
    this.shortCode,
    required this.title,
    this.authorName,
    this.description,
    this.mrp,
    required this.price,
    required this.allowDownload,
    this.isActive,
    this.reviewStatus,
    this.rejectionReason,
    this.sellerName,
    this.coverUrl,
    this.createdAt,
  });

  factory PdfProduct.fromJson(Map<String, dynamic> json) {
    return PdfProduct(
      id: json['id'] as String,
      sellerId: json['seller_id'] as String?,
      shortCode: json['short_code'] as String?,
      title: json['title'] as String,
      authorName: json['author_name'] as String?,
      description: json['description'] as String?,
      mrp: json['mrp'] != null ? double.parse(json['mrp'].toString()) : null,
      price: double.parse(json['price'].toString()),
      allowDownload: json['allow_download'] as bool? ?? false,
      isActive: json['is_active'] as bool?,
      reviewStatus: json['review_status'] as String?,
      rejectionReason: json['rejection_reason'] as String?,
      sellerName: json['seller_name'] as String?,
      coverUrl: json['cover_url'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  int get discountPercent {
    if (mrp == null || mrp! <= 0 || mrp! <= price) return 0;
    return (((mrp! - price) / mrp!) * 100).round();
  }

  bool get isApproved => reviewStatus == null || reviewStatus == 'approved';
}
