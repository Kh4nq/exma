import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'receipt_image_memory_store.dart';
export 'package:image_picker/image_picker.dart' show ImageSource;

abstract class ReceiptImagePicker {
  Future<String?> pickImage(ImageSource source);
}

class DeviceReceiptImagePicker implements ReceiptImagePicker {
  final ImagePicker picker;
  DeviceReceiptImagePicker({ImagePicker? picker})
      : picker = picker ?? ImagePicker();

  @override
  Future<String?> pickImage(ImageSource source) async {
    final generation = ReceiptImageMemoryStore.generation;
    final picked = await picker.pickImage(source: source);
    if (picked == null) return null;
    if (!kIsWeb) return picked.path;
    try {
      final bytes = await picked.readAsBytes();
      ReceiptImageMemoryStore.registerPickedBytes(picked.path, bytes,
          generation: generation);
    } catch (_) {
      // Best-effort memory cache for Web previews & instant rendering.
    }
    return picked.path;
  }
}
