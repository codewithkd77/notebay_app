import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfx/pdfx.dart';
import '../../providers/pdf_provider.dart';

class UploadPdfScreen extends ConsumerStatefulWidget {
  const UploadPdfScreen({super.key});

  @override
  ConsumerState<UploadPdfScreen> createState() => _UploadPdfScreenState();
}

class _UploadPdfScreenState extends ConsumerState<UploadPdfScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _authorCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _mrpCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  bool _allowDownload = false;
  PlatformFile? _pickedFile;
  PlatformFile? _pickedCoverFile;
  bool _isUploading = false;
  String? _error;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _authorCtrl.dispose();
    _descCtrl.dispose();
    _mrpCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (result != null && result.files.isNotEmpty) {
      final file = result.files.first;

      // Check file size (10 MB max)
      const maxSize = 10 * 1024 * 1024; // 10 MB in bytes
      if (file.size > maxSize) {
        setState(() {
          _error =
              'File size exceeds 10 MB limit. Please choose a smaller file.';
          _pickedFile = null;
        });
        return;
      }

      setState(() {
        _pickedFile = file;
        _error = null;
      });
    }
  }

  Future<void> _upload() async {
    if (!_formKey.currentState!.validate()) return;
    if (_pickedFile == null) {
      setState(() => _error = 'Please select a PDF file');
      return;
    }

    setState(() {
      _isUploading = true;
      _error = null;
    });

    try {
      String? coverPath = _pickedCoverFile?.path;
      String? coverName = _pickedCoverFile?.name;

      if (coverPath == null) {
        final generatedCover = await _generateCoverFromFirstPage();
        coverPath = generatedCover?.path;
        coverName = generatedCover?.name;
      }

      await uploadPdf(
        title: _titleCtrl.text.trim(),
        authorName: _authorCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        mrp: double.parse(_mrpCtrl.text.trim()),
        price: double.parse(_priceCtrl.text.trim()),
        allowDownload: _allowDownload,
        filePath: _pickedFile!.path!,
        fileName: _pickedFile!.name,
        coverPath: coverPath,
        coverFileName: coverName,
      );

      if (!mounted) return;
      ref.invalidate(sellerProductsProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('PDF uploaded successfully!')),
      );
      context.pop();
    } catch (e) {
      setState(() {
        _error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  Future<PlatformFile?> _generateCoverFromFirstPage() async {
    final pdfPath = _pickedFile?.path;
    if (pdfPath == null) return null;

    try {
      final document = await PdfDocument.openFile(pdfPath);
      final page = await document.getPage(1);
      final rendered = await page.render(
        width: page.width * 2,
        height: page.height * 2,
        format: PdfPageImageFormat.png,
      );
      await page.close();
      await document.close();

      if (rendered == null) return null;

      final tempDir = await getTemporaryDirectory();
      final fileName = 'cover_${DateTime.now().millisecondsSinceEpoch}.png';
      final filePath = '${tempDir.path}/$fileName';
      final outFile = File(filePath);
      await outFile.writeAsBytes(rendered.bytes, flush: true);

      return PlatformFile(
        name: fileName,
        path: filePath,
        size: rendered.bytes.length,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _pickCoverImage() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
    );

    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    const maxSize = 5 * 1024 * 1024;
    if (file.size > maxSize) {
      setState(() => _error = 'Cover image exceeds 5 MB limit.');
      return;
    }

    setState(() {
      _pickedCoverFile = file;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Upload PDF',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // File picker card
              GestureDetector(
                onTap: _pickFile,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: _pickedFile != null
                        ? Theme.of(
                            context,
                          ).colorScheme.primaryContainer.withOpacity(0.3)
                        : Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _pickedFile != null
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).dividerColor,
                      width: 2,
                      strokeAlign: BorderSide.strokeAlignInside,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        _pickedFile != null
                            ? Icons.check_circle
                            : Icons.upload_file_outlined,
                        size: 56,
                        color: _pickedFile != null
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.outline,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _pickedFile != null
                            ? _pickedFile!.name
                            : 'Tap to select PDF file',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          color: _pickedFile != null
                              ? Theme.of(context).colorScheme.primary
                              : null,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      if (_pickedFile != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            '${(_pickedFile!.size / 1024 / 1024).toStringAsFixed(2)} MB',
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                              fontSize: 13,
                            ),
                          ),
                        )
                      else
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            'PDF files only · Max 10MB',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.outline,
                              fontSize: 13,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Optional cover picker
              GestureDetector(
                onTap: _pickCoverImage,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Theme.of(context).dividerColor),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: _pickedCoverFile?.path != null
                            ? Image.file(
                                File(_pickedCoverFile!.path!),
                                width: 70,
                                height: 90,
                                fit: BoxFit.cover,
                              )
                            : Container(
                                width: 70,
                                height: 90,
                                color: Theme.of(context)
                                    .colorScheme
                                    .primaryContainer
                                    .withOpacity(0.45),
                                child: Icon(
                                  Icons.image_outlined,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Cover photo (optional)',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _pickedCoverFile != null
                                  ? _pickedCoverFile!.name
                                  : 'If skipped, first page of PDF will be used.',
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: _pickCoverImage,
                        child: Text(
                          _pickedCoverFile != null ? 'Change' : 'Add',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Title
              TextFormField(
                controller: _titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  hintText: 'e.g. Complete Guide to Flutter',
                  prefixIcon: Icon(Icons.title),
                ),
                validator: (v) =>
                    v == null || v.length < 3 ? 'Min 3 characters' : null,
              ),
              const SizedBox(height: 20),

              // Description
              TextFormField(
                controller: _authorCtrl,
                decoration: const InputDecoration(
                  labelText: 'Author Name',
                  hintText: 'e.g. John Doe',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (v) {
                  if (v == null || v.trim().length < 2) {
                    return 'Author name is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Description
              TextFormField(
                controller: _descCtrl,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                  hintText: 'Describe what this PDF is about...',
                  prefixIcon: Icon(Icons.description_outlined),
                  alignLabelWithHint: true,
                ),
                maxLines: 4,
              ),
              const SizedBox(height: 20),

              // MRP
              TextFormField(
                controller: _mrpCtrl,
                decoration: const InputDecoration(
                  labelText: 'MRP (Original Price)',
                  hintText: '199',
                  prefixIcon: Icon(Icons.sell_outlined),
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Required';
                  final mrp = double.tryParse(v);
                  if (mrp == null || mrp < 0) return 'Enter a valid MRP';
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Discounted Price
              TextFormField(
                controller: _priceCtrl,
                decoration: const InputDecoration(
                  labelText: 'Discounted Price (INR 0 for free)',
                  hintText: '99 (or 0 for free)',
                  prefixIcon: Icon(Icons.currency_rupee),
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Required';
                  final price = double.tryParse(v);
                  if (price == null || price < 0) return 'Enter a valid price';
                  final mrp = double.tryParse(_mrpCtrl.text.trim());
                  if (mrp != null && price > mrp) {
                    return 'Discounted price cannot be greater than MRP';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              // Allow download toggle
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _allowDownload
                            ? Colors.green.shade50
                            : Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        _allowDownload ? Icons.download : Icons.visibility,
                        color: _allowDownload ? Colors.green : Colors.blue,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Allow download after purchase',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _allowDownload
                                ? 'Buyers can download the PDF'
                                : 'Buyers can only view in-app',
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _allowDownload,
                      onChanged: (v) => setState(() => _allowDownload = v),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              if (_error != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline,
                        color: Colors.red.shade700,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _error!,
                          style: TextStyle(
                            color: Colors.red.shade700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 20),
              SizedBox(
                height: 54,
                child: FilledButton.icon(
                  onPressed: _isUploading ? null : _upload,
                  icon: _isUploading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.cloud_upload_outlined),
                  label: Text(
                    _isUploading ? 'Uploading...' : 'Upload & Publish',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
