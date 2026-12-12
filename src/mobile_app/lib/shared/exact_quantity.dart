/// Native storage uses signed BIGINT. Web must also survive JS/JSON round trips.
final maxExactVnd = const bool.fromEnvironment('dart.library.js_interop')
    ? BigInt.from(9007199254740991)
    : BigInt.parse('9223372036854775807');

/// Exact NUMERIC(12,4), represented as integer units of 1/10000.
class ExactQuantity {
  final String value;
  final BigInt _scaled;
  ExactQuantity._(this.value, this._scaled);
  factory ExactQuantity.parse(String value) {
    if (!RegExp(r'^\d{1,8}(?:\.\d{1,4})?$').hasMatch(value))
      throw FormatException('Invalid quantity', value);
    final parts = value.split('.');
    final scaled = BigInt.parse(parts[0]) * BigInt.from(10000) +
        BigInt.parse(parts.length == 1 ? '0' : parts[1].padRight(4, '0'));
    if (scaled <= BigInt.zero)
      throw FormatException('Quantity must be positive');
    return ExactQuantity._(value, scaled);
  }
  int lineTotalVnd(int unitPriceVnd) {
    if (unitPriceVnd < 0) throw ArgumentError('Negative price');
    final product = _scaled * BigInt.from(unitPriceVnd);
    if (product % BigInt.from(10000) != BigInt.zero)
      throw FormatException('NON_INTEGER_LINE_TOTAL');
    final total = product ~/ BigInt.from(10000);
    if (total > maxExactVnd) throw RangeError('VND exceeds exact integer range');
    return total.toInt();
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is ExactQuantity && _scaled == other._scaled;

  @override
  int get hashCode => _scaled.hashCode;

  @override
  String toString() => value;
}
