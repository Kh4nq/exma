import 'dart:typed_data';

/// Session-scoped memory store for receipt images picked or attached on Web
/// (where `dart:io` file paths and local SQLite image paths are unavailable)
/// and as an instant preview fallback on mobile/desktop before persistence.
class ReceiptImageMemoryStore {
  ReceiptImageMemoryStore._();

  static final Map<String, Uint8List> _pickedBytesByPath = {};
  static final Map<String, String> _pathByBillKey = {};

  static String _billKey(String scopeNamespace, String billId) =>
      '$scopeNamespace|$billId';

  static void registerPickedBytes(String path, Uint8List bytes) {
    final trimmed = path.trim();
    if (trimmed.isEmpty || bytes.isEmpty) return;
    _pickedBytesByPath[trimmed] = bytes;
  }

  static Uint8List? getBytes(String path) => _pickedBytesByPath[path.trim()];

  static void attachToBill(
    String scopeNamespace,
    String billId,
    String path,
  ) {
    final trimmed = path.trim();
    if (trimmed.isEmpty) return;
    _pathByBillKey[_billKey(scopeNamespace, billId)] = trimmed;
  }

  static String? getBillImagePath(String scopeNamespace, String billId) =>
      _pathByBillKey[_billKey(scopeNamespace, billId)];

  static void clearForTest() {
    _pickedBytesByPath.clear();
    _pathByBillKey.clear();
  }
}
