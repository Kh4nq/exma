import 'package:exma_mobile/features/bills/domain/bill_input.dart';
import 'package:exma_mobile/shared/exact_quantity.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const maxSafe = 9007199254740991;
  test('VND totals preserve the last two safe JS integers', () {
    expect(checkedTotalVnd([maxSafe - 1]), maxSafe - 1);
    expect(checkedTotalVnd([maxSafe - 1, 1]), maxSafe);
  });

  test('VND total respects the runtime integer boundary', () {
    expect(checkedTotalVnd([maxSafe + 1]), kIsWeb ? null : maxSafe + 1);
    expect(checkedTotalVnd([maxSafe, 1]), kIsWeb ? null : maxSafe + 1);
    expect(checkedTotalVnd([maxSafe, 2]), kIsWeb ? null : maxSafe + 2);
  });

  test('a single multiplication cannot bypass the Web total limit', () {
    int line() => ExactQuantity.parse('16384').lineTotalVnd(549755813888);
    if (kIsWeb) {
      expect(line, throwsRangeError);
    } else {
      expect(line(), maxSafe + 1);
    }
  });

  test('native int64 overflow is rejected before conversion', () {
    final max = int.parse('9223372036854775807');
    expect(checkedTotalVnd([max]), max);
    expect(checkedTotalVnd([max, 1]), isNull);
  }, skip: kIsWeb);
}
