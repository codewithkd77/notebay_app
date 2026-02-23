import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

/// Service for caching purchased PDF files locally.
///
/// FEATURES:
/// - Downloads PDF from signed URL on first access
/// - Stores PDF in app's cache directory
/// - Returns cached file path for subsequent access
/// - Supports cache invalidation/refresh
class PdfCacheService {
  static final PdfCacheService _instance = PdfCacheService._internal();
  factory PdfCacheService() => _instance;
  PdfCacheService._internal();

  final Dio _dio = Dio();

  /// Get the cache directory for PDFs
  Future<Directory> _getCacheDir() async {
    final appDir = await getApplicationDocumentsDirectory();
    final cacheDir = Directory('${appDir.path}/pdf_cache');
    
    if (!await cacheDir.exists()) {
      await cacheDir.create(recursive: true);
    }
    
    return cacheDir;
  }

  /// Get the local file path for a product ID
  Future<String> _getCacheFilePath(String productId) async {
    final cacheDir = await _getCacheDir();
    return '${cacheDir.path}/$productId.pdf';
  }

  /// Check if PDF is cached
  Future<bool> isCached(String productId) async {
    final filePath = await _getCacheFilePath(productId);
    return await File(filePath).exists();
  }

  /// Get cached PDF file
  Future<File?> getCachedFile(String productId) async {
    final filePath = await _getCacheFilePath(productId);
    final file = File(filePath);
    
    if (await file.exists()) {
      return file;
    }
    
    return null;
  }

  /// Download and cache PDF from signed URL
  /// 
  /// [productId] - The product ID to use as cache key
  /// [signedUrl] - The Supabase signed URL to download from
  /// [onProgress] - Optional callback for download progress (0.0 to 1.0)
  Future<File> downloadAndCache(
    String productId,
    String signedUrl, {
    Function(double)? onProgress,
  }) async {
    final filePath = await _getCacheFilePath(productId);
    
    await _dio.download(
      signedUrl,
      filePath,
      onReceiveProgress: (received, total) {
        if (total > 0 && onProgress != null) {
          onProgress(received / total);
        }
      },
    );
    
    return File(filePath);
  }

  /// Delete cached PDF
  Future<void> deleteCached(String productId) async {
    final filePath = await _getCacheFilePath(productId);
    final file = File(filePath);
    
    if (await file.exists()) {
      await file.delete();
    }
  }

  /// Clear all cached PDFs
  Future<void> clearAllCache() async {
    final cacheDir = await _getCacheDir();
    
    if (await cacheDir.exists()) {
      await cacheDir.delete(recursive: true);
      await cacheDir.create(recursive: true);
    }
  }

  /// Get total cache size in bytes
  Future<int> getCacheSize() async {
    final cacheDir = await _getCacheDir();
    
    if (!await cacheDir.exists()) {
      return 0;
    }
    
    int totalSize = 0;
    await for (final entity in cacheDir.list(recursive: true)) {
      if (entity is File) {
        totalSize += await entity.length();
      }
    }
    
    return totalSize;
  }

  /// Get human-readable cache size
  Future<String> getCacheSizeFormatted() async {
    final bytes = await getCacheSize();
    
    if (bytes < 1024) {
      return '$bytes B';
    } else if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    } else if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    } else {
      return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
    }
  }
}
