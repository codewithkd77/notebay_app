import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/pdf_provider.dart';
import '../../providers/purchase_provider.dart';

class ProductDetailScreen extends ConsumerStatefulWidget {
  final String productId;

  const ProductDetailScreen({super.key, required this.productId});

  @override
  ConsumerState<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  late Razorpay _razorpay;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
  }

  @override
  void dispose() {
    _razorpay.clear();
    super.dispose();
  }

  /// Called when Razorpay checkout succeeds on client side.
  /// NOTE: The actual purchase confirmation happens via webhook
  /// on the server. This callback is for UX feedback only.
  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    setState(() => _isProcessing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Payment successful! Verifying with server...'),
        backgroundColor: Colors.green,
      ),
    );
    // Payment verification happens server-side via Razorpay webhook.
    // After a short delay, user can check their purchases.
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) context.push('/purchases');
    });
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    setState(() => _isProcessing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Payment failed: ${response.message ?? 'Unknown error'}'),
        backgroundColor: Colors.red,
      ),
    );
  }

  Future<void> _buyProduct() async {
    setState(() => _isProcessing = true);
    try {
      final order = await createPaymentOrder(widget.productId);

      // Handle free PDFs
      if (order['free'] == true) {
        setState(() => _isProcessing = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Free PDF acquired successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          // Refresh purchases and navigate
          ref.invalidate(purchasesProvider);
          await Future.delayed(const Duration(milliseconds: 500));
          if (mounted) context.push('/purchases');
        }
        return;
      }

      // Handle paid PDFs with Razorpay
      final auth = ref.read(authProvider);

      var options = {
        'key': AppConstants.razorpayKeyId,
        'amount': order['amount'],
        'currency': order['currency'],
        'order_id': order['order_id'],
        'name': 'Sell Your PDF',
        'description': 'PDF Purchase',
        'prefill': {'email': auth.user?.email ?? ''},
      };

      _razorpay.open(options);
    } catch (e) {
      setState(() => _isProcessing = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final productAsync = ref.watch(productDetailProvider(widget.productId));
    final auth = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Product Details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Share',
            onPressed: () {
              final link = '${AppConstants.shareBaseUrl}/${widget.productId}';
              Share.share('Check out this PDF on NoteBay!\n\n$link');
            },
          ),
        ],
      ),
      body: productAsync.when(
        data: (product) {
          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Cover + title
                      Center(
                        child: Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: AspectRatio(
                                aspectRatio: 3 / 4,
                                child:
                                    product.coverUrl != null &&
                                        product.coverUrl!.isNotEmpty
                                    ? Image.network(
                                        product.coverUrl!,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            _coverFallback(context),
                                      )
                                    : _coverFallback(context),
                              ),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              product.title,
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.bold),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Author: ${product.authorName?.trim().isNotEmpty == true ? product.authorName : 'Unknown'}',
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Seller: ${product.sellerName ?? 'Unknown'}',
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Short code badge
                      if (product.shortCode != null)
                        Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Theme.of(
                                    context,
                                  ).colorScheme.primaryContainer,
                                  Theme.of(
                                    context,
                                  ).colorScheme.secondaryContainer,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.tag, size: 20),
                                const SizedBox(width: 8),
                                Text(
                                  product.shortCode!,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 18,
                                    letterSpacing: 2,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onPrimaryContainer,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 24),

                      // Details card
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Theme.of(context).dividerColor,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Description
                            if (product.description != null &&
                                product.description!.isNotEmpty) ...[
                              Text(
                                'About',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                product.description!,
                                style: TextStyle(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                  height: 1.5,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 20),
                              Divider(color: Theme.of(context).dividerColor),
                              const SizedBox(height: 16),
                            ],

                            // Access type
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: product.allowDownload
                                        ? Colors.green.shade50
                                        : Colors.blue.shade50,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    product.allowDownload
                                        ? Icons.download
                                        : Icons.visibility,
                                    size: 20,
                                    color: product.allowDownload
                                        ? Colors.green
                                        : Colors.blue,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    product.allowDownload
                                        ? 'Download available after purchase'
                                        : 'View only (no download)',
                                    style: TextStyle(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Bottom price + buy button
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  boxShadow: [
                    BoxShadow(
                      color: Theme.of(context).shadowColor.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Price',
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            product.price == 0
                                ? 'FREE'
                                : '₹${product.price.toStringAsFixed(0)}',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: product.price == 0
                                  ? Colors.green
                                  : Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: SizedBox(
                          height: 54,
                          child: auth.isAuthenticated
                              ? FilledButton.icon(
                                  onPressed: _isProcessing ? null : _buyProduct,
                                  icon: _isProcessing
                                      ? const SizedBox(
                                          height: 20,
                                          width: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : Icon(
                                          product.price == 0
                                              ? Icons.download_outlined
                                              : Icons.shopping_cart_outlined,
                                        ),
                                  label: Text(
                                    product.price == 0 ? 'Get Free' : 'Buy Now',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                )
                              : OutlinedButton(
                                  onPressed: () => context.go('/login'),
                                  child: const Text('Login to Buy'),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }

  Widget _coverFallback(BuildContext context) {
    return Container(
      width: 220,
      color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.35),
      child: Icon(
        Icons.picture_as_pdf,
        color: Theme.of(context).colorScheme.primary,
        size: 72,
      ),
    );
  }
}
