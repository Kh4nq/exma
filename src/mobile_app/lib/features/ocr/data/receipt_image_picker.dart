import 'package:image_picker/image_picker.dart';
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
    final picked = await picker.pickImage(source: source);
    if (picked == null) return null;
    try {
      final bytes = await picked.readAsBytes();
      ReceiptImageMemoryStore.registerPickedBytes(picked.path, bytes);
    } catch (_) {
      // Best-effort memory cache for Web previews & instant rendering.
    }
    return picked.path;
  }
}
