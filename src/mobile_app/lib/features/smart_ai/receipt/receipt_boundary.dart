part of 'vietnamese_receipt_parser.dart';

bool _explicitContactMetadata(String line, String label) =>
    RegExp(r'^(?:\d+\s*)?(?:ma so thue|so thue|mst) \d{6,}').hasMatch(label) ||
    RegExp(r'(?:^| )(?:dt|sdt|tel|fax|hotline) \d[\d ]{5,}').hasMatch(label) ||
    RegExp(r'(?:^| )www(?: |$)').hasMatch(label) ||
    RegExp(r'^e\s*ma\s*il(?: |$)').hasMatch(label) && line.contains(':');

final _noiseWifiCredential = RegExp(
    r'^(?:(?:pass(?:word)?|mk|mat khau|ten|mang)\s*wi ?fi|wi ?fi\s+(?:pass(?:word)?|mk|mat khau|free))(?: |$)');
final _noiseWifiExplicit =
    RegExp(r'^\s*wi-?fi\s*[:=]', caseSensitive: false);
final _noiseContactWithSep = RegExp(
    r'^\s*(?:sđt|sdt|đt|dt|số điện thoại|điện thoại|tel|phone|hotline|fax|zalo|mst|mã số thuế|số thuế|tax\s*id|tax\s*code)\s*[:.=]',
    caseSensitive: false);
final _noisePhoneWithDigits = RegExp(
    r'^(?:sdt|dt|so dien thoai|dien thoai|tel|phone|fax|zalo)\s+\d[\d ]{4,}$');
final _noiseHotlineWithDigits = RegExp(r'^hotline\s+\d[\d ]{3,}$');
final _noiseTaxWithDigits =
    RegExp(r'^(?:mst|ma so thue|so thue|tax id|tax code)\s+\d[\d ]{5,}$');
final _noiseWebOrEmailPrefix = RegExp(
    r'^\s*(?:website|web|email|e-?mail|fanpage|facebook|fb|instagram|ig)\s*[:.]',
    caseSensitive: false);
final _noiseUrl = RegExp(r'(?:https?://|\bwww\.)', caseSensitive: false);
final _noiseCourtesy = RegExp(
    r'^(?:xin cam on|cam on quy khach|quy khach vui long kiem tra|chuc quy khach|see you again)(?: |$)');

bool _hasValidMoneyOrArithmeticRow(String line) {
  final mul = _explicit.firstMatch(line);
  if (mul != null && _quantity(mul[2]) != null) {
    final tail = mul[3]?.trim() ?? '';
    final parts = tail.split(RegExp(r'\s{2,}')).where((p) => p.isNotEmpty);
    if (parts.any((p) => _money(p) != null || _spatialMoney(p) != null)) {
      return true;
    }
  }
  final cols = line.split(RegExp(r'\||\t')).map((c) => c.trim()).toList();
  if ((cols.length == 4 || cols.length == 5) &&
      cols.any((c) => _money(c) != null || _spatialMoney(c) != null)) {
    return true;
  }
  return _hasPricedItemRow(line);
}

// Payment labels can also be item names after accent folding (e.g. "Trà khách").
// Empty table cells alone are insufficient evidence of a purchased item.
bool _hasPricedItemRow(String line) {
  final row = _parseRow(line);
  if (row != null) {
    final qty = _quantity(row.quantity);
    final price = _money(row.price) ?? _spatialMoney(row.price);
    final printed = _money(row.printed) ?? _spatialMoney(row.printed);
    if (qty == null || price == null) return false;
    if (_explicit.hasMatch(line)) return true;
    // A model name after the label distinguishes goods from phone digits.
    final name = row.name;
    if (row.printed == null &&
        name != null &&
        _noiseContactWithSep.hasMatch(name) &&
        _itemName(name.replaceFirst(_noiseContactWithSep, '')) != null) {
      return true;
    }
    if (printed != null) {
      try {
        if (qty.lineTotalVnd(price) == printed) return true;
      } on FormatException {
        // Ignore non-integer line totals when checking item arithmetic.
      } on RangeError {
        // Ignore overflow when checking item arithmetic.
      }
    }
  }
  return false;
}

bool _isObviousNoiseLine(String line, String label) {
  final trimmed = line.trim();
  if (trimmed.isEmpty || label.isEmpty) return false;
  if (_hasValidMoneyOrArithmeticRow(trimmed)) return false;

  if (_explicitContactMetadata(trimmed, label) ||
      _noiseContactWithSep.hasMatch(trimmed) ||
      _noisePhoneWithDigits.hasMatch(label) ||
      _noiseHotlineWithDigits.hasMatch(label) ||
      _noiseTaxWithDigits.hasMatch(label) ||
      _noiseWebOrEmailPrefix.hasMatch(trimmed) ||
      _noiseUrl.hasMatch(trimmed) ||
      _noiseCourtesy.hasMatch(label) ||
      _noiseWifiCredential.hasMatch(label) ||
      _noiseWifiExplicit.hasMatch(trimmed)) {
    return true;
  }
  return false;
}

/// Best-effort check for unmistakable non-item metadata/noise lines on receipts.
bool isObviousReceiptNoiseLine(String line) =>
    _isObviousNoiseLine(line, normalizeVietnameseText(line));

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
      RegExp(r'^(?:tien (?:tra lai|thoi(?: lai)?|khach tra|khach dua)|con lai)(?: |:|$)')
          .hasMatch(s) ||
      _isObviousNoiseLine(line, s);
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
