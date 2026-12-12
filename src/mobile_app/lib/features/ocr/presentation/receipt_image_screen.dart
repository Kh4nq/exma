import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../app/theme.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../data/receipt_image_memory_store.dart';

/// Opens only the local/session receipt original across Mobile, Desktop, and Web.
/// Image failures keep the review route intact without crashing.
class ReceiptImageScreen extends StatefulWidget {
  const ReceiptImageScreen({super.key, required this.path});

  final String path;

  @override
  State<ReceiptImageScreen> createState() => _ReceiptImageState();
}

class _ReceiptImageState extends State<ReceiptImageScreen> {
  String get path => widget.path;

  @override
  void dispose() {
    if (!kIsWeb && !_isNetworkOrBlobPath(path)) {
      ResizeImage.resizeIfNeeded(1440, null, FileImage(File(path))).evict();
    }
    super.dispose();
  }

  bool _isNetworkOrBlobPath(String raw) {
    final lower = raw.trim().toLowerCase();
    return lower.startsWith('blob:') ||
        lower.startsWith('http://') ||
        lower.startsWith('https://') ||
        lower.startsWith('data:');
  }

  Widget _buildImageError() => const Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.broken_image_outlined,
              size: 42,
              color: ExmaColors.mutedInk,
            ),
            SizedBox(height: 10),
            Text(
              'Không mở được ảnh. Quay lại để chụp hoặc chọn ảnh khác.',
              textAlign: TextAlign.center,
              style: TextStyle(color: ExmaColors.mutedInk),
            ),
          ],
        ),
      );

  Widget _buildImageContent() {
    final cachedBytes = ReceiptImageMemoryStore.getBytes(path);
    if (cachedBytes != null) {
      return Image.memory(
        cachedBytes,
        key: const Key('ocr-original-image'),
        cacheWidth: 1440,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => _buildImageError(),
      );
    }
    if (kIsWeb || _isNetworkOrBlobPath(path)) {
      return Image.network(
        path,
        key: const Key('ocr-original-image'),
        cacheWidth: 1440,
        fit: BoxFit.contain,
        loadingBuilder: (_, child, progress) => progress == null
            ? child
            : const Center(child: CircularProgressIndicator()),
        errorBuilder: (_, __, ___) => _buildImageError(),
      );
    }
    return Image.file(
      File(path),
      key: const Key('ocr-original-image'),
      cacheWidth: 1440,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => _buildImageError(),
    );
  }

  @override
  Widget build(BuildContext context) => BillPage(
        title: 'Ảnh hóa đơn gốc',
        subtitle: 'Chụm hai ngón hoặc cuộn để phóng to đối chiếu từng dòng',
        bottom: ExmaSecondaryPillButton(
          onPressed: () => Navigator.of(context).maybePop(),
          child: const Text('Đóng'),
        ),
        children: [
          Container(
            height: 440,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: ExmaColors.border),
            ),
            child: SizedBox(
              width: double.infinity,
              height: 440,
              child: InteractiveViewer(
                minScale: 0.5,
                maxScale: 5,
                child: Center(child: _buildImageContent()),
              ),
            ),
          ),
        ],
      );
}
