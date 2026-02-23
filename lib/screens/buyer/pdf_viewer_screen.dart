import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import '../../providers/purchase_provider.dart';
import '../../services/pdf_cache_service.dart';

/// Secure PDF viewer screen with local caching.
///
/// HOW IT WORKS:
/// 1. Checks if PDF is already cached locally
/// 2. If cached, loads from local file instantly
/// 3. If not cached, calls backend GET /pdf/:id/access for signed URL
/// 4. Downloads and caches the PDF locally
/// 5. Future opens use the cached version (no network needed)
///
/// CACHING BENEFITS:
/// - Instant load for previously viewed PDFs
/// - Works offline after first download
/// - Reduces bandwidth usage
/// - Better user experience
///
/// SECURITY:
/// - Cache is stored in app's private directory
/// - Only accessible by the app
/// - Can be refreshed if needed
class PdfViewerScreen extends ConsumerStatefulWidget {
  final String productId;

  const PdfViewerScreen({super.key, required this.productId});

  @override
  ConsumerState<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends ConsumerState<PdfViewerScreen> {
  final _cacheService = PdfCacheService();
  
  File? _cachedFile;
  bool _allowDownload = false;
  bool _loading = true;
  double _downloadProgress = 0.0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPdf();
  }

  Future<void> _loadPdf({bool forceRefresh = false}) async {
    setState(() {
      _loading = true;
      _error = null;
      _downloadProgress = 0.0;
    });

    try {
      // Check if already cached (unless force refresh)
      if (!forceRefresh) {
        final cachedFile = await _cacheService.getCachedFile(widget.productId);
        if (cachedFile != null) {
          setState(() {
            _cachedFile = cachedFile;
            _loading = false;
          });
          return;
        }
      } else {
        // Delete old cache if refreshing
        await _cacheService.deleteCached(widget.productId);
      }

      // Not cached - get signed URL from backend
      final data = await getSignedUrl(widget.productId);
      final signedUrl = data['signed_url'] as String;
      _allowDownload = data['allow_download'] as bool? ?? false;

      // Download and cache the PDF
      final cachedFile = await _cacheService.downloadAndCache(
        widget.productId,
        signedUrl,
        onProgress: (progress) {
          setState(() {
            _downloadProgress = progress;
          });
        },
      );

      setState(() {
        _cachedFile = cachedFile;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PDF Viewer'),
        actions: [
          if (_cachedFile != null)
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh PDF',
              onPressed: () => _loadPdf(forceRefresh: true),
            ),
          if (_allowDownload && _cachedFile != null)
            IconButton(
              icon: const Icon(Icons.download),
              tooltip: 'Download permitted',
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('PDF is cached locally in app storage'),
                  ),
                );
              },
            ),
        ],
      ),
      body: _loading
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(
                    _downloadProgress > 0
                        ? 'Downloading: ${(_downloadProgress * 100).toStringAsFixed(0)}%'
                        : 'Loading PDF...',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            )
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline,
                            size: 48, color: Colors.red),
                        const SizedBox(height: 12),
                        Text('Failed to load PDF',
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 8),
                        Text(_error!,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () => _loadPdf(),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : SfPdfViewer.file(_cachedFile!),
    );
  }
}
