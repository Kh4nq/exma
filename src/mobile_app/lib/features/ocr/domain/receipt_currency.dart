/// HD05 only represents whole VND. Absence of a marker is not evidence of VND:
/// applying a review also requires an explicit VND acknowledgement.
final _foreignMoney = RegExp(
  r'[$€£¥₩฿₹₽₱₭៛]|(?:^|[^a-z])(?:usd|eur|jpy|krw|thb|sgd|gbp|aud|cny|rmb|hkd|cad|inr|myr|php|idr|twd|chf|nzd|khr)(?![a-z])'
  r'|(?:^|[^a-z])lak[ \t:]*\d|\d[ \t]*lak(?![a-z])',
  caseSensitive: false,
);

const foreignReceiptWarning =
    'Có dấu hiệu ngoại tệ. OCR chỉ hỗ trợ VND. Hãy nhập tay và kiểm tra tỷ giá.';

bool hasForeignMoney(String text) => _foreignMoney.hasMatch(text);
