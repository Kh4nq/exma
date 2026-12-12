class SupportedCurrency {
  final String code;
  final String symbol;
  final String label;
  final int defaultRateVnd;

  const SupportedCurrency({
    required this.code,
    required this.symbol,
    required this.label,
    required this.defaultRateVnd,
  });
}

const List<SupportedCurrency> supportedCurrencies = [
  SupportedCurrency(
    code: 'VND',
    symbol: 'đ',
    label: 'VND (Việt Nam Đồng)',
    defaultRateVnd: 1,
  ),
  SupportedCurrency(
    code: 'USD',
    symbol: '\$',
    label: 'USD (Đô la Mỹ)',
    defaultRateVnd: 25500,
  ),
  SupportedCurrency(
    code: 'EUR',
    symbol: '€',
    label: 'EUR (Euro)',
    defaultRateVnd: 27000,
  ),
  SupportedCurrency(
    code: 'JPY',
    symbol: '¥',
    label: 'JPY (Yên Nhật)',
    defaultRateVnd: 170,
  ),
  SupportedCurrency(
    code: 'KRW',
    symbol: '₩',
    label: 'KRW (Won Hàn Quốc)',
    defaultRateVnd: 19,
  ),
  SupportedCurrency(
    code: 'THB',
    symbol: '฿',
    label: 'THB (Baht Thái)',
    defaultRateVnd: 740,
  ),
  SupportedCurrency(
    code: 'SGD',
    symbol: 'S\$',
    label: 'SGD (Đô la Singapore)',
    defaultRateVnd: 19000,
  ),
  SupportedCurrency(
    code: 'GBP',
    symbol: '£',
    label: 'GBP (Bảng Anh)',
    defaultRateVnd: 32000,
  ),
  SupportedCurrency(
    code: 'AUD',
    symbol: 'A\$',
    label: 'AUD (Đô la Úc)',
    defaultRateVnd: 16500,
  ),
  SupportedCurrency(
    code: 'CNY',
    symbol: '¥',
    label: 'CNY (Nhân dân tệ)',
    defaultRateVnd: 3500,
  ),
];

SupportedCurrency currencyByCode(String code) {
  final upper = code.trim().toUpperCase();
  for (final c in supportedCurrencies) {
    if (c.code == upper) return c;
  }
  return supportedCurrencies.first;
}

String formatForeignApprox(
  int amountVnd,
  String currencyCode,
  int exchangeRateToVnd,
) {
  final upper = currencyCode.trim().toUpperCase();
  if (upper == 'VND' || exchangeRateToVnd <= 1) {
    return '$amountVnd VND';
  }
  final value = amountVnd / exchangeRateToVnd;
  final decimals = (upper == 'JPY' || upper == 'KRW') ? 0 : 2;
  final formatted = value.toStringAsFixed(decimals);
  return '$formatted $upper';
}

/// Editing only. A separator without a fraction is never a final price.
bool isPendingForeignFraction(String raw) =>
    RegExp(r'^\d{1,16}[.,]$').hasMatch(raw.trim());

// Reject ambiguous grouping rather than silently scaling a price by 1000.
BigInt? _minorUnits(String raw) {
  final match =
      RegExp(r'^(\d{1,16})(?:[.,](\d{1,2}))?$').firstMatch(raw.trim());
  if (match == null) return null;
  return BigInt.parse(match[1]! + (match[2] ?? '').padRight(2, '0'));
}

double? parseForeignDecimal(String raw) {
  final cents = _minorUnits(raw);
  return cents == null ? null : cents.toDouble() / 100;
}

/// Convert once, rounding half up to a whole VND without binary floats.
int? foreignPriceVnd(String raw, int rate) {
  final cents = _minorUnits(raw);
  if (cents == null || rate <= 0) return null;
  final vnd = (cents * BigInt.from(rate) + BigInt.from(50)) ~/ BigInt.from(100);
  if (vnd > BigInt.from(9007199254740991) ||
      (vnd == BigInt.zero && cents > BigInt.zero)) {
    return null;
  }
  return vnd.toInt();
}
