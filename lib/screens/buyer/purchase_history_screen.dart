import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/purchase_provider.dart';

class PurchaseHistoryScreen extends ConsumerWidget {
  const PurchaseHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final purchasesAsync = ref.watch(purchasesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My Purchases')),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(purchasesProvider),
        child: purchasesAsync.when(
          data: (purchases) {
            if (purchases.isEmpty) {
              return const Center(child: Text('No purchases yet.'));
            }
            return ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: purchases.length,
              itemBuilder: (context, index) {
                final p = purchases[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: const Icon(Icons.picture_as_pdf,
                        color: Colors.red, size: 36),
                    title: Text(p.title),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('by ${p.sellerName}'),
                        const SizedBox(height: 4),
                        _StatusChip(status: p.status),
                      ],
                    ),
                    trailing: Text('₹${p.amount.toStringAsFixed(0)}'),
                    onTap: p.isPaid
                        ? () =>
                            context.push('/pdf-viewer/${p.productId}')
                        : null,
                  ),
                );
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;

  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'paid' => Colors.green,
      'pending' => Colors.orange,
      _ => Colors.red,
    };

    return Chip(
      label: Text(status.toUpperCase(),
          style: const TextStyle(fontSize: 11, color: Colors.white)),
      backgroundColor: color,
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
    );
  }
}
