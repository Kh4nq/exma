part of 'vietnamese_receipt_parser.dart';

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
