import 'package:flutter/material.dart';

/// Reusable empty state widget with icon, title, and optional action
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Icon with gradient background
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Theme.of(context).colorScheme.primaryContainer,
                    Theme.of(context).colorScheme.secondaryContainer,
                  ],
                ),
              ),
              child: Icon(
                icon,
                size: 60,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 24),
            // Title
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
              textAlign: TextAlign.center,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              // Subtitle
              Text(
                subtitle!,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: 24),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Empty state for browse tab
class BrowseEmptyState extends StatelessWidget {
  final VoidCallback? onClearSearch;
  final bool isSearchResult;

  const BrowseEmptyState({
    super.key,
    this.onClearSearch,
    this.isSearchResult = false,
  });

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: isSearchResult ? Icons.search_off : Icons.shopping_bag_outlined,
      title: isSearchResult ? 'No PDFs Found' : 'No PDFs Available',
      subtitle: isSearchResult
          ? 'Try searching with different keywords'
          : 'Be the first to list a PDF!',
      action: isSearchResult && onClearSearch != null
          ? TextButton.icon(
              onPressed: onClearSearch,
              icon: const Icon(Icons.clear),
              label: const Text('Clear Search'),
            )
          : null,
    );
  }
}

/// Empty state for sell PDFs tab
class SellEmptyState extends StatelessWidget {
  final VoidCallback onUpload;

  const SellEmptyState({
    super.key,
    required this.onUpload,
  });

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.upload_file,
      title: 'No PDFs Listed',
      subtitle: 'Start earning by uploading your first PDF',
      action: FilledButton.icon(
        onPressed: onUpload,
        icon: const Icon(Icons.add),
        label: const Text('Upload PDF'),
      ),
    );
  }
}

/// Empty state for purchases tab
class PurchasesEmptyState extends StatelessWidget {
  final VoidCallback onBrowse;

  const PurchasesEmptyState({
    super.key,
    required this.onBrowse,
  });

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.shopping_cart_outlined,
      title: 'No Purchases Yet',
      subtitle: 'Browse PDFs and make your first purchase',
      action: FilledButton.icon(
        onPressed: onBrowse,
        icon: const Icon(Icons.explore),
        label: const Text('Browse PDFs'),
      ),
    );
  }
}

/// Empty state for earnings
class EarningsEmptyState extends StatelessWidget {
  const EarningsEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return const EmptyState(
      icon: Icons.account_balance_wallet_outlined,
      title: 'No Earnings Yet',
      subtitle: 'When someone buys your PDF, earnings will appear here',
    );
  }
}
