import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Opens only the local original. Image failures keep the review route intact.
class ReceiptImageScreen extends StatelessWidget {
  const ReceiptImageScreen({super.key, required this.path});

  final String path;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Ảnh hóa đơn gốc')),
        body: Center(
          child: kIsWeb
              ? const Text('Không thể xem ảnh cục bộ trên nền tảng này.')
              : InteractiveViewer(
                  minScale: 0.5,
                  maxScale: 5,
                  child: Image.file(
                    File(path),
                    key: const Key('ocr-original-image'),
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                          'Không mở được ảnh. Quay lại để chụp hoặc chọn ảnh khác.'),
                    ),
                  ),
                ),
        ),
      );
}
