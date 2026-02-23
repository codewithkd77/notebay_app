import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/constants.dart';
import '../../models/pdf_product.dart';
import '../../providers/pdf_provider.dart';
import '../../providers/purchase_provider.dart';
import '../../providers/earnings_provider.dart';
import '../../utils/date_utils.dart';
import '../../widgets/skeleton_loader.dart';
import '../../widgets/empty_state.dart';
import '../profile/profile_tab.dart';

/// Unified home screen â€” every user can browse, sell, and buy.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        toolbarHeight: 72,
        titleSpacing: 16,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Theme.of(context).colorScheme.primary.withOpacity(0.10),
                Colors.transparent,
              ],
            ),
          ),
        ),
        title: Row(
          children: [
            Image.asset(
              'assets/play_store_512_cropped2.png',
              width: 40,
              height: 40,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'notebay.store',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
                Text(
                  'Available in store',
                  style: TextStyle(fontSize: 11, color: Colors.white70),
                ),
              ],
            ),
          ],
        ),
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          _BrowseTab(ref: ref),
          _MyPdfsTab(ref: ref),
          _PurchasesTab(ref: ref),
          const ProfileTab(),
        ],
      ),
      bottomNavigationBar: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Theme.of(context).colorScheme.primary.withOpacity(0.10),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: NavigationBar(
            selectedIndex: _currentIndex,
            onDestinationSelected: (i) => setState(() => _currentIndex = i),
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.store_outlined),
                selectedIcon: Icon(Icons.store),
                label: 'Browse',
              ),
              NavigationDestination(
                icon: Icon(Icons.currency_rupee_outlined),
                selectedIcon: Icon(Icons.currency_rupee),
                label: 'My Store',
              ),
              NavigationDestination(
                icon: Icon(Icons.shopping_bag_outlined),
                selectedIcon: Icon(Icons.shopping_bag),
                label: 'Purchases',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// Tab 1: Browse all PDFs + Search
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class _BrowseTab extends StatefulWidget {
  final WidgetRef ref;
  const _BrowseTab({required this.ref});

  @override
  State<_BrowseTab> createState() => _BrowseTabState();
}

class _BrowseTabState extends State<_BrowseTab> {
  final _searchController = TextEditingController();
  bool _isSearching = false;
  List<PdfProduct>? _searchResults;
  static const int _pageSize = 4;
  final List<PdfProduct> _products = [];
  int _currentPage = 1;
  bool _isLoadingProducts = false;
  bool _isLoadingMore = false;
  bool _hasMoreProducts = true;
  String? _productsError;

  @override
  void initState() {
    super.initState();
    _loadProducts(reset: true);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadProducts({required bool reset}) async {
    if (_isLoadingProducts || _isLoadingMore) return;
    if (!reset && !_hasMoreProducts) return;

    setState(() {
      if (reset) {
        _isLoadingProducts = true;
        _productsError = null;
      } else {
        _isLoadingMore = true;
      }
    });

    try {
      final nextPage = reset ? 1 : _currentPage + 1;
      final fetched = await listProducts(page: nextPage, limit: _pageSize);
      if (!mounted) return;

      setState(() {
        if (reset) {
          _products
            ..clear()
            ..addAll(fetched);
        } else {
          _products.addAll(fetched);
        }
        _currentPage = nextPage;
        _hasMoreProducts = fetched.length == _pageSize;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _productsError = '$e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingProducts = false;
          _isLoadingMore = false;
        });
      }
    }
  }

  Future<void> _performSearch() async {
    final query = _searchController.text.trim();

    if (query.isEmpty) {
      setState(() {
        _searchResults = null;
      });
      await _loadProducts(reset: true);
      return;
    }

    setState(() => _isSearching = true);
    try {
      final results = await searchProducts(query);
      if (mounted) {
        setState(() {
          _searchResults = results;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Search failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _searchResults = null;
    });
    _loadProducts(reset: true);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // â”€â”€ Search bar â”€â”€
        Padding(
          padding: const EdgeInsets.all(16),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Theme.of(
                    context,
                  ).colorScheme.primary.withOpacity(0.08),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by title, description, or code...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: _clearSearch,
                      )
                    : null,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (value) {
                setState(() {}); // Update to show/hide clear button
              },
              onSubmitted: (_) => _performSearch(),
            ),
          ),
        ),

        // â”€â”€ Product list â”€â”€
        Expanded(
          child: _isSearching
              ? const ProductListSkeleton()
              : _searchResults != null
              ? _buildProductList(_searchResults!)
              : RefreshIndicator(
                  onRefresh: () => _loadProducts(reset: true),
                  child: _buildBrowseBody(),
                ),
        ),
      ],
    );
  }

  Widget _buildBrowseBody() {
    if (_isLoadingProducts) {
      return const ProductListSkeleton();
    }

    if (_productsError != null) {
      return ListView(
        children: [
          const SizedBox(height: 100),
          Center(child: Text('Error: $_productsError')),
        ],
      );
    }

    return _buildProductList(_products);
  }

  Widget _buildProductList(List<PdfProduct> products) {
    if (products.isEmpty) {
      return BrowseEmptyState(
        isSearchResult: _searchResults != null,
        onClearSearch: _searchResults != null ? _clearSearch : null,
      );
    }

    final bool inSearchMode = _searchResults != null;
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 14,
              crossAxisSpacing: 12,
              childAspectRatio: 0.54,
            ),
            delegate: SliverChildBuilderDelegate((context, index) {
              final p = products[index];
              return _buildBrowseGridCard(context, p);
            }, childCount: products.length),
          ),
        ),
        if (!inSearchMode)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              child: Center(
                child: _isLoadingMore
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        ),
                      )
                    : _hasMoreProducts
                    ? OutlinedButton(
                        onPressed: () => _loadProducts(reset: false),
                        child: const Text('Load More'),
                      )
                    : Text(
                        'No more PDFs to load.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildBrowseGridCard(BuildContext context, PdfProduct p) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).shadowColor.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => context.push('/product/${p.id}'),
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () => context.push('/product/${p.id}'),
                  onLongPress: () => _showCoverPreview(context, p),
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: SizedBox(
                          width: double.infinity,
                          child: AspectRatio(
                            aspectRatio: 3 / 4,
                            child: p.coverUrl != null && p.coverUrl!.isNotEmpty
                                ? Image.network(
                                    p.coverUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) =>
                                        _coverFallback(context),
                                  )
                                : _coverFallback(context),
                          ),
                        ),
                      ),
                      if (p.discountPercent > 0)
                        Positioned(
                          top: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red.shade600,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${p.discountPercent}% OFF',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  p.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  p.sellerName ?? 'Unknown',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.outline,
                    fontSize: 11,
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (p.mrp != null && p.mrp! > p.price)
                            Text(
                              'MRP INR ${p.mrp!.toStringAsFixed(0)}',
                              style: TextStyle(
                                fontSize: 11,
                                color: Theme.of(context).colorScheme.outline,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          Text(
                            p.price == 0
                                ? 'FREE'
                                : 'INR ${p.price.toStringAsFixed(0)}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: p.price == 0
                                  ? Colors.green
                                  : Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (p.shortCode != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          p.shortCode!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _coverFallback(BuildContext context) {
    return Container(
      color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.35),
      child: Icon(
        Icons.picture_as_pdf,
        size: 36,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }

  void _showCoverPreview(BuildContext context, PdfProduct p) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (dialogContext) {
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 24,
          ),
          backgroundColor: Colors.transparent,
          child: Stack(
            children: [
              InteractiveViewer(
                minScale: 1,
                maxScale: 4,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: AspectRatio(
                    aspectRatio: 3 / 4,
                    child: p.coverUrl != null && p.coverUrl!.isNotEmpty
                        ? Image.network(
                            p.coverUrl!,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) =>
                                _coverFallback(context),
                          )
                        : _coverFallback(context),
                  ),
                ),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: IconButton.filled(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black54,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.close),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// Tab 2: My uploaded PDFs + Sell button
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class _MyPdfsTab extends StatefulWidget {
  final WidgetRef ref;
  const _MyPdfsTab({required this.ref});

  @override
  State<_MyPdfsTab> createState() => _MyPdfsTabState();
}

class _MyPdfsTabState extends State<_MyPdfsTab> {
  Future<void> _showEditProductDialog(PdfProduct product) async {
    final titleCtrl = TextEditingController(text: product.title);
    final descCtrl = TextEditingController(text: product.description ?? '');
    final mrpCtrl = TextEditingController(
      text: (product.mrp ?? product.price).toStringAsFixed(0),
    );
    final priceCtrl = TextEditingController(
      text: product.price.toStringAsFixed(0),
    );
    bool allowDownload = product.allowDownload;
    PlatformFile? newCover;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setLocalState) {
            return AlertDialog(
              title: const Text('Edit Product'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: () async {
                        final result = await FilePicker.platform.pickFiles(
                          type: FileType.image,
                          allowMultiple: false,
                        );
                        if (result != null && result.files.isNotEmpty) {
                          setLocalState(() => newCover = result.files.first);
                        }
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: 120,
                          height: 150,
                          color: Theme.of(
                            context,
                          ).colorScheme.primaryContainer.withOpacity(0.35),
                          child: newCover?.path != null
                              ? Image.file(
                                  File(newCover!.path!),
                                  fit: BoxFit.cover,
                                )
                              : product.coverUrl != null &&
                                    product.coverUrl!.isNotEmpty
                              ? Image.network(
                                  product.coverUrl!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.image_outlined,
                                    size: 36,
                                  ),
                                )
                              : const Icon(Icons.image_outlined, size: 36),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: () async {
                        final result = await FilePicker.platform.pickFiles(
                          type: FileType.image,
                          allowMultiple: false,
                        );
                        if (result != null && result.files.isNotEmpty) {
                          setLocalState(() => newCover = result.files.first);
                        }
                      },
                      child: const Text('Change Cover'),
                    ),
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(labelText: 'Title'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: descCtrl,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: mrpCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(labelText: 'MRP'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: priceCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Discounted Price',
                      ),
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      value: allowDownload,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Allow download after purchase'),
                      onChanged: (value) =>
                          setLocalState(() => allowDownload = value),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    final mrp = double.tryParse(mrpCtrl.text.trim());
                    final price = double.tryParse(priceCtrl.text.trim());
                    if (titleCtrl.text.trim().length < 3 ||
                        mrp == null ||
                        price == null ||
                        mrp < 0 ||
                        price < 0 ||
                        price > mrp) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Check values: title, MRP and discounted price are invalid.',
                            ),
                          ),
                        );
                      }
                      return;
                    }

                    Navigator.pop(dialogContext);
                    try {
                      await updateProductDetails(
                        productId: product.id,
                        title: titleCtrl.text.trim(),
                        description: descCtrl.text.trim(),
                        mrp: mrp,
                        price: price,
                        allowDownload: allowDownload,
                        coverPath: newCover?.path,
                        coverFileName: newCover?.name,
                      );
                      widget.ref.invalidate(sellerProductsProvider);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Product updated successfully'),
                          ),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Failed to update product: $e'),
                          ),
                        );
                      }
                    }
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _deleteProduct(PdfProduct product) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Listing'),
        content: Text(
          'Are you sure you want to delete "${product.title}"?\n\nThis action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await deleteProduct(product.id.toString());
        widget.ref.invalidate(sellerProductsProvider);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Listing deleted successfully')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Failed to delete: $e')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final myProductsAsync = widget.ref.watch(sellerProductsProvider);

    return RefreshIndicator(
      onRefresh: () async => widget.ref.invalidate(sellerProductsProvider),
      child: myProductsAsync.when(
        data: (products) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton.icon(
                    onPressed: () => context.push('/upload'),
                    icon: const Icon(Icons.upload_file),
                    label: const Text(
                      'Sell New PDF',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              if (products.isEmpty)
                Expanded(
                  child: SellEmptyState(
                    onUpload: () => context.push('/upload'),
                  ),
                )
              else
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                        child: Text(
                          'Your Uploaded PDFs',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          itemCount: products.length,
                          itemBuilder: (context, index) {
                            final p = products[index];
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: Theme.of(context).cardColor,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Theme.of(
                                      context,
                                    ).shadowColor.withOpacity(0.04),
                                    blurRadius: 10,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    _PdfCoverThumbnail(
                                      coverUrl: p.coverUrl,
                                      width: 56,
                                      height: 74,
                                      iconSize: 24,
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            p.title,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 15,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            p.price == 0
                                                ? 'FREE'
                                                : 'â‚¹${p.price.toStringAsFixed(0)}',
                                            style: TextStyle(
                                              color: p.price == 0
                                                  ? Colors.green
                                                  : Theme.of(
                                                      context,
                                                    ).colorScheme.primary,
                                              fontWeight: FontWeight.w600,
                                              fontSize: 14,
                                            ),
                                          ),
                                          if (p.shortCode != null)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                top: 6,
                                              ),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 4,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .primaryContainer,
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  p.shortCode!,
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 11,
                                                    color: Theme.of(
                                                      context,
                                                    ).colorScheme.primary,
                                                    letterSpacing: 1,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              top: 6,
                                            ),
                                            child: Text(
                                              p.reviewStatus == 'rejected'
                                                  ? 'Rejected'
                                                  : p.reviewStatus ==
                                                        'pending_review'
                                                  ? 'Pending approval'
                                                  : 'Approved',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color:
                                                    p.reviewStatus ==
                                                        'rejected'
                                                    ? Colors.red
                                                    : p.reviewStatus ==
                                                          'pending_review'
                                                    ? Colors.orange
                                                    : Colors.green,
                                              ),
                                            ),
                                          ),
                                          if (p.reviewStatus == 'rejected' &&
                                              p.rejectionReason != null &&
                                              p.rejectionReason!.trim().isNotEmpty)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                top: 4,
                                              ),
                                              child: Text(
                                                'Reason: ${p.rejectionReason}',
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.red,
                                                ),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          if (p.createdAt != null)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                top: 6,
                                              ),
                                              child: Row(
                                                children: [
                                                  Icon(
                                                    Icons.access_time,
                                                    size: 12,
                                                    color: Theme.of(
                                                      context,
                                                    ).colorScheme.outline,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    'Uploaded ${formatTimeAgo(p.createdAt!)}',
                                                    style: TextStyle(
                                                      color: Theme.of(
                                                        context,
                                                      ).colorScheme.outline,
                                                      fontSize: 11,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: Icon(
                                            Icons.share_outlined,
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.primary,
                                          ),
                                          tooltip: 'Share link',
                                          onPressed: () {
                                            final link =
                                                '${AppConstants.shareBaseUrl}/${p.id}';
                                            final codeStr = p.shortCode != null
                                                ? '\nCode: ${p.shortCode}\n'
                                                : '';
                                            Share.share(
                                              'Check out "${p.title}" on NoteBay!\n$codeStr\nâ‚¹${p.price.toStringAsFixed(0)}\n\n$link',
                                            );
                                          },
                                        ),
                                        PopupMenuButton<String>(
                                          icon: Icon(
                                            Icons.more_vert,
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.onSurface,
                                          ),
                                          tooltip: 'More options',
                                          onSelected: (value) {
                                            if (value == 'edit') {
                                              _showEditProductDialog(p);
                                            } else if (value == 'delete') {
                                              _deleteProduct(p);
                                            }
                                          },
                                          itemBuilder: (context) => [
                                            PopupMenuItem(
                                              value: 'edit',
                                              child: Row(
                                                children: [
                                                  Icon(
                                                    Icons.edit_outlined,
                                                    size: 20,
                                                    color: Theme.of(
                                                      context,
                                                    ).colorScheme.primary,
                                                  ),
                                                  const SizedBox(width: 12),
                                                  const Text('Edit Product'),
                                                ],
                                              ),
                                            ),
                                            PopupMenuItem(
                                              value: 'delete',
                                              child: Row(
                                                children: const [
                                                  Icon(
                                                    Icons.delete_outline,
                                                    size: 20,
                                                    color: Colors.red,
                                                  ),
                                                  SizedBox(width: 12),
                                                  Text(
                                                    'Delete',
                                                    style: TextStyle(
                                                      color: Colors.red,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
        loading: () => const ProductListSkeleton(),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// Tab 3: My Purchases
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class _PurchasesTab extends StatelessWidget {
  final WidgetRef ref;
  const _PurchasesTab({required this.ref});

  @override
  Widget build(BuildContext context) {
    final purchasesAsync = ref.watch(purchasesProvider);

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(purchasesProvider),
      child: purchasesAsync.when(
        data: (purchases) {
          if (purchases.isEmpty) {
            return PurchasesEmptyState(
              onBrowse: () {
                // Switch to browse tab (index 0)
                if (context.mounted) {
                  final homeState = context
                      .findAncestorStateOfType<_HomeScreenState>();
                  homeState?.setState(() {
                    homeState._currentIndex = 0;
                  });
                }
              },
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: purchases.length,
            itemBuilder: (context, index) {
              final p = purchases[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: const Icon(
                    Icons.picture_as_pdf,
                    color: Colors.red,
                    size: 36,
                  ),
                  title: Text(p.title),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('by ${p.sellerName}'),
                      const SizedBox(height: 4),
                      _StatusChip(status: p.status),
                    ],
                  ),
                  trailing: Text('â‚¹${p.amount.toStringAsFixed(0)}'),
                  onTap: p.isPaid
                      ? () => context.push('/pdf-viewer/${p.productId}')
                      : null,
                ),
              );
            },
          );
        },
        loading: () => const ProductListSkeleton(),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// Tab 4: My Earnings (from PDFs I sold)
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class _EarningsTab extends StatelessWidget {
  final WidgetRef ref;
  final String userName;
  const _EarningsTab({required this.ref, required this.userName});

  @override
  Widget build(BuildContext context) {
    final earningsAsync = ref.watch(earningsProvider);

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(earningsProvider),
      child: earningsAsync.when(
        data: (earnings) {
          final totalEarned = earnings.fold<double>(
            0,
            (sum, e) => sum + e.sellerAmount,
          );
          final totalFee = earnings.fold<double>(
            0,
            (sum, e) => sum + e.platformFee,
          );

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Summary card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hello, $userName!',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _StatTile(
                            label: 'Sales',
                            value: '${earnings.length}',
                          ),
                          _StatTile(
                            label: 'Earned',
                            value: 'â‚¹${totalEarned.toStringAsFixed(2)}',
                          ),
                          _StatTile(
                            label: 'Platform Fee',
                            value: 'â‚¹${totalFee.toStringAsFixed(2)}',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              if (earnings.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Text('No earnings yet. Sell a PDF to get started!'),
                  ),
                )
              else
                ...earnings.map(
                  (e) => Card(
                    child: ListTile(
                      title: Text(e.productTitle),
                      subtitle: Text(
                        'Total: â‚¹${e.totalAmount.toStringAsFixed(2)}  â€¢  '
                        'Fee: â‚¹${e.platformFee.toStringAsFixed(2)}',
                      ),
                      trailing: Text(
                        'â‚¹${e.sellerAmount.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
        loading: () => const Center(child: EarningsStatsSkeleton()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

class _PdfCoverThumbnail extends StatelessWidget {
  final String? coverUrl;
  final double width;
  final double height;
  final double iconSize;

  const _PdfCoverThumbnail({
    required this.coverUrl,
    this.width = 64,
    this.height = 86,
    this.iconSize = 26,
  });

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(12);
    final fallback = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.35),
      ),
      child: Icon(
        Icons.picture_as_pdf,
        size: iconSize,
        color: Theme.of(context).colorScheme.primary,
      ),
    );

    if (coverUrl == null || coverUrl!.isEmpty) {
      return fallback;
    }

    return ClipRRect(
      borderRadius: borderRadius,
      child: Image.network(
        coverUrl!,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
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
      label: Text(
        status.toUpperCase(),
        style: const TextStyle(fontSize: 11, color: Colors.white),
      ),
      backgroundColor: color,
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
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
        Text(
          value,
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
