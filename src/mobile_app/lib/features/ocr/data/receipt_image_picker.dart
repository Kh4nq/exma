import 'package:image_picker/image_picker.dart';
export 'package:image_picker/image_picker.dart' show ImageSource;

abstract class ReceiptImagePicker {
  Future<String?> pickImage(ImageSource source);
}

class DeviceReceiptImagePicker implements ReceiptImagePicker {
  final ImagePicker picker;
  DeviceReceiptImagePicker({ImagePicker? picker})
      : picker = picker ?? ImagePicker();
  @override
  Future<String?> pickImage(ImageSource source) async =>
      (await picker.pickImage(source: source))?.path;
}
