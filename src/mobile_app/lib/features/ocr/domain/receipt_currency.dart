/// HD05 only represents whole VND. Absence of a marker is not evidence of VND:
/// applying a review also requires an explicit VND acknowledgement.
enum ReceiptCurrency { unmarked, ambiguous, foreign }

final _marker = RegExp(
  r'[$€£¥₩฿₹₽₱₭៛]|(?<![a-z])(?:usd|eur|jpy|krw|thb|sgd|gbp|aud|cny|rmb|hkd|cad|inr|myr|php|idr|twd|chf|nzd|khr|lak)(?![a-z])',
  caseSensitive: false,
);
final _afterAmount = RegExp(r'\d[ \t]*$');
final _beforeAmount = RegExp(r'^[ \t:]*[-+]?[ \t]*[.,]?\d');
final _declaration = RegExp(
    r'(?:currency|loại tiền|đơn vị tiền|total|tổng cộng|thanh toán)[ \t:(]*$',
    caseSensitive: false);
final _damagedDigits = RegExp(r'^0[.,]000(?![\d.,])');

ReceiptCurrency receiptCurrency(String text) {
  var result = ReceiptCurrency.unmarked;
  for (final line in text.split('\n')) {
    for (final marker in _marker.allMatches(line)) {
      final before = line.substring(0, marker.start);
      final after = line.substring(marker.end);
      final code = marker[0]!.toUpperCase();
      // A leading digit may have been read as a dollar sign. Never restore it.
      if (code == r'$' && _damagedDigits.hasMatch(after)) {
        result = ReceiptCurrency.ambiguous;
        continue;
      }
      if (_afterAmount.hasMatch(before) ||
          _beforeAmount.hasMatch(after) ||
          _declaration.hasMatch(before)) {
        return ReceiptCurrency.foreign;
      }
      // LAK alone commonly occurs in Vietnamese addresses.
      if (code != 'LAK') result = ReceiptCurrency.ambiguous;
    }
  }
  return result;
}

const foreignReceiptWarning =
    'Có dấu hiệu ngoại tệ. OCR chỉ hỗ trợ VND. Hãy nhập tay và kiểm tra tỷ giá.';

bool hasForeignMoney(String text) =>
    receiptCurrency(text) == ReceiptCurrency.foreign;
