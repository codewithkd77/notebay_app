class Earning {
  final String id;
  final String productTitle;
  final double totalAmount;
  final double platformFee;
  final double sellerAmount;
  final DateTime? createdAt;

  Earning({
    required this.id,
    required this.productTitle,
    required this.totalAmount,
    required this.platformFee,
    required this.sellerAmount,
    this.createdAt,
  });

  factory Earning.fromJson(Map<String, dynamic> json) {
    return Earning(
      id: json['id'] as String,
      productTitle: json['product_title'] as String? ?? '',
      totalAmount: double.parse(json['total_amount'].toString()),
      platformFee: double.parse(json['platform_fee'].toString()),
      sellerAmount: double.parse(json['seller_amount'].toString()),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }
}
