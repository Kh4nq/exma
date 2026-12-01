import 'dart:io';
import 'package:flutter/material.dart';

Widget buildOcrReceiptPreviewWidget(String imagePath) {
  final trimmed = imagePath.trim();
  final isNetworkLike = trimmed.startsWith('http://') ||
      trimmed.startsWith('https://') ||
      trimmed.startsWith('blob:') ||
      trimmed.startsWith('data:');
  if (isNetworkLike) {
    return InteractiveViewer(
      minScale: 0.8,
      maxScale: 4,
      child: Image.network(
        trimmed,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => _receiptFallbackCard(trimmed),
      ),
    );
  }

  try {
    final file = File(trimmed);
    if (file.existsSync()) {
      return InteractiveViewer(
        minScale: 0.8,
        maxScale: 4,
        child: Image.file(
          file,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => _receiptFallbackCard(trimmed),
        ),
      );
    }
  } catch (_) {}

  return _receiptFallbackCard(trimmed);
}

Widget _receiptFallbackCard(String path) => Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.receipt_long_outlined,
            size: 52,
            color: Color(0xFF4A582C),
          ),
          const SizedBox(height: 12),
          const Text(
            'Đã lưu đường dẫn ảnh hóa đơn gốc để đối chiếu.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            path,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      ),
    );
