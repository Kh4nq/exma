import 'dart:typed_data';
import 'package:file_saver/file_saver.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

final qrExportProvider = Provider((ref) => QrExport());

class QrExport {
  Future<bool> save(Uint8List bytes) async {
    final png = bytes.first == 0x89;
    final result = await FileSaver.instance.saveAs(
        name: 'ExMa-QR',
        bytes: bytes,
        fileExtension: png ? 'png' : 'jpg',
        mimeType: png ? MimeType.png : MimeType.jpeg);
    return result != null && result.isNotEmpty;
  }

  Future<void> share(Uint8List bytes) async {
    final png = bytes.first == 0x89;
    await SharePlus.instance.share(ShareParams(files: [
      XFile.fromData(bytes, mimeType: png ? 'image/png' : 'image/jpeg')
    ], fileNameOverrides: [
      png ? 'ExMa-QR.png' : 'ExMa-QR.jpg'
    ], downloadFallbackEnabled: false));
  }
}
