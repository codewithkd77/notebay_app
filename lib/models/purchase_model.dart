class Purchase {
  final String purchaseId;
  final String productId;
  final String title;
  final String? description;
  final bool allowDownload;
  final String sellerName;
  final double amount;
  final String status;
  final DateTime? createdAt;

  Purchase({
    required this.purchaseId,
    required this.productId,
    required this.title,
    this.description,
    required this.allowDownload,
    required this.sellerName,
    required this.amount,
    required this.status,
    this.createdAt,
  });

  bool get isPaid => status == 'paid';

  factory Purchase.fromJson(Map<String, dynamic> json) {
    return Purchase(
      purchaseId: json['purchase_id'] as String,
      productId: json['product_id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      allowDownload: json['allow_download'] as bool? ?? false,
      sellerName: json['seller_name'] as String,
      amount: double.parse(json['amount'].toString()),
      status: json['status'] as String,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }
}
