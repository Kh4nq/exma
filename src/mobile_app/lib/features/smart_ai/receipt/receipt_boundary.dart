part of 'vietnamese_receipt_parser.dart';

bool _explicitContactMetadata(String line, String label) =>
    RegExp(r'^(?:\d+\s*)?(?:ma so thue|so thue|mst) \d{6,}').hasMatch(label) ||
    RegExp(r'(?:^| )(?:dt|sdt|tel|fax|hotline) \d[\d ]{5,}').hasMatch(label) ||
    RegExp(r'(?:^| )www(?: |$)').hasMatch(label) ||
    RegExp(r'^e\s*ma\s*il(?: |$)').hasMatch(label) && line.contains(':');

/// A global geometric band can split one native OCR label and pair its tail
/// with another line's count. Abstain; never borrow a nearby monetary value.
bool _hasSplitSummaryLabel(ReceiptBand band, ReceiptLayout layout) {
  final labelLines = band.tokens
      .where((t) =>
          t.source.line >= 0 &&
          _itemName(t.text) != null &&
          !_currencyToken.hasMatch(t.text))
      .map((t) => (t.source.block, t.source.line))
      .toSet();
  return layout.bands.where((b) => !identical(b, band)).any((b) => b.tokens.any(
      (t) =>
          labelLines.contains((t.source.block, t.source.line)) &&
          _itemName(t.text) != null &&
          !_currencyToken.hasMatch(t.text)));
}

bool _isAuxiliaryReceiptLine(String line) {
  final s = normalizeVietnameseText(line);
  return RegExp(
              r'^(?:tong (?:so|sl|so luong)|so gd|so giao dich|ma the|id the|diem |diem$|hang hien|gia tri thuong|so tham chieu|phuong thuc|ngan hang|passwifi|website|email|www |ghi chu|gia goc|gia dang ky|gia ban)(?: |:|$)')
          .hasMatch(s) ||
      RegExp(r'^(?:tien (?:tra lai|khach tra|khach dua)|con lai)(?: |:|$)')
          .hasMatch(s);
}

int? _receiptSummaryRank(String line) {
  if (_isAuxiliaryReceiptLine(line)) return null;
  final withoutQualifier = line.replaceAll(RegExp(r'\([^)]*\)'), ' ');
  final suffix = _amountSuffix.firstMatch(withoutQualifier);
  final s = normalizeVietnameseText(suffix == null
      ? withoutQualifier
      : withoutQualifier.substring(0, suffix.start));
  if (RegExp(
          r'^(?:tong (?:so )?tien (?:phai )?thanh toan|tong (?:phai )?thanh toan|tien thanh toan)$')
      .hasMatch(s)) return 2;
  return _summaryRank(withoutQualifier);
}
