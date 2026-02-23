import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/auth_provider.dart';
import '../../providers/pdf_provider.dart';
import '../../providers/earnings_provider.dart';

class SellerDashboardScreen extends ConsumerWidget {
  const SellerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final productsAsync = ref.watch(sellerProductsProvider);
    final earningsAsync = ref.watch(earningsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Seller Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              ref.read(authProvider.notifier).logout();
              context.go('/login');
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(sellerProductsProvider);
          ref.invalidate(earningsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Greeting
            Text(
              'Hello, ${auth.user?.name ?? 'Seller'}!',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),

            // Earnings summary card
            earningsAsync.when(
              data: (earnings) {
                final totalEarned = earnings.fold<double>(
                    0, (sum, e) => sum + e.sellerAmount);
                final totalFee = earnings.fold<double>(
                    0, (sum, e) => sum + e.platformFee);
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Earnings Overview',
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _StatTile(
                                label: 'Total Sales',
                                value: '${earnings.length}'),
                            _StatTile(
                                label: 'Your Earnings',
                                value: '₹${totalEarned.toStringAsFixed(2)}'),
                            _StatTile(
                                label: 'Platform Fee',
                                value: '₹${totalFee.toStringAsFixed(2)}'),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('Error: $e'),
            ),
            const SizedBox(height: 24),

            // My products
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('My Products',
                    style: Theme.of(context).textTheme.titleMedium),
                FilledButton.icon(
                  onPressed: () => context.push('/upload'),
                  icon: const Icon(Icons.upload_file),
                  label: const Text('Upload PDF'),
                ),
              ],
            ),
            const SizedBox(height: 8),

            productsAsync.when(
              data: (products) {
                if (products.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(
                        child: Text('No products yet. Upload your first PDF!')),
                  );
                }
                return Column(
                  children: products.map((p) {
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.picture_as_pdf,
                            color: Colors.red, size: 36),
                        title: Text(p.title),
                        subtitle: Text('₹${p.price.toStringAsFixed(2)}'),
                        trailing: Icon(
                          p.allowDownload
                              ? Icons.download
                              : Icons.visibility,
                          size: 20,
                          color: Colors.grey,
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('Error loading products: $e'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;

  const _StatTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
