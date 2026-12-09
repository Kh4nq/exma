import 'dart:typed_data';

/// Session-scoped memory store for receipt images picked or attached on Web
/// (where `dart:io` file paths and local SQLite image paths are unavailable)
/// and as an instant preview fallback on mobile/desktop before persistence.
class ReceiptImageMemoryStore {
  ReceiptImageMemoryStore._();

  static final Map<String, Uint8List> _pickedBytesByPath = {};
  static final Map<(String, String), String> _pathByBillKey = {};
  static const maxCachedBytes = 32 * 1024 * 1024;
  static const maxCachedImages = 16;
  static const maxBillMappings = 128;
  static int _generation = 0;
  static String? _sessionKey;
  static int get generation => _generation;

  static (String, String) _billKey(String scopeNamespace, String billId) =>
      (scopeNamespace, billId);

  /// Changing identity invalidates even an in-flight picker read.
  static void activateSession(String sessionKey) {
    if (_sessionKey == sessionKey) return;
    clear();
    _sessionKey = sessionKey;
  }

  static void registerPickedBytes(String path, Uint8List bytes,
      {int? generation}) {
    if (generation != null && generation != _generation) return;
    final trimmed = path.trim();
    if (trimmed.isEmpty || bytes.isEmpty) return;
    _pickedBytesByPath.remove(trimmed);
    if (bytes.lengthInBytes > maxCachedBytes) return;
    while (_pickedBytesByPath.length >= maxCachedImages ||
        _pickedBytesByPath.values.fold<int>(0, (n, b) => n + b.lengthInBytes) +
                bytes.lengthInBytes >
            maxCachedBytes) {
      _pickedBytesByPath.remove(_pickedBytesByPath.keys.first);
    }
    // A subview must not retain an arbitrarily large backing buffer.
    _pickedBytesByPath[trimmed] = Uint8List.fromList(bytes);
  }

  static Uint8List? getBytes(String path) {
    final key = path.trim();
    final bytes = _pickedBytesByPath.remove(key);
    if (bytes != null) _pickedBytesByPath[key] = bytes;
    return bytes;
  }

  /// Unapplied acquisitions are released on retake/cancel/dispose.
  static void releasePickedBytes(String path) {
    final key = path.trim();
    if (!_pathByBillKey.containsValue(key)) _pickedBytesByPath.remove(key);
  }

  static void attachToBill(
    String scopeNamespace,
    String billId,
    String path,
  ) {
    final trimmed = path.trim();
    if (trimmed.isEmpty) return;
    final key = _billKey(scopeNamespace, billId);
    final previous = _pathByBillKey.remove(key);
    _pathByBillKey[key] = trimmed;
    if (previous != null) releasePickedBytes(previous);
    while (_pathByBillKey.length > maxBillMappings) {
      final removed = _pathByBillKey.remove(_pathByBillKey.keys.first)!;
      releasePickedBytes(removed);
    }
  }

  static String? getBillImagePath(String scopeNamespace, String billId) =>
      _pathByBillKey[_billKey(scopeNamespace, billId)];

  static void clear() {
    _pickedBytesByPath.clear();
    _pathByBillKey.clear();
    _generation++;
  }

  static void clearForTest() {
    clear();
    _sessionKey = null;
  }
}
