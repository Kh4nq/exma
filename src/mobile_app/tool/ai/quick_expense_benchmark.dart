import 'dart:io';

import 'package:exma_mobile/features/smart_ai/quick/vietnamese_quick_expense_parser.dart';

const defaultPeople = ['An', 'Bình', 'Chi', 'Mai', 'Huy', 'Trường'];
const defaultGroups = ['Nhà chung', 'Team đi làm', 'Du lịch Đà Lạt'];
final noisyInput = 'Ăn lẩu 450k chia Bình Chi ${'ghi chú thêm ' * 60}';

const benchmarkSamples = [
  'Bình mượn 200k',
  'An trả lẩu 450k chia Bình Chi',
  'Phở 120k chia đôi Mai',
  'Cafe 90k nhóm Nhà chung',
  'Lẩu 480k chia Bình Chi',
  'binh muon 200k',
  'an tra lau 450k chia binh chi',
  'pho 120k chia doi mai',
  'cafe 90k nhom nha chung',
  'Tiền nhà 1.5tr chia Bình Chi',
  'Cà phê 35k x2',
  '2 ly trà sữa 35k/ly',
  'Phở 60k + Trà đá 10k chia Bình',
  'Lẩu 400k Bình 150k Chi 250k',
  'Ăn trưa 300k chia 70% 30% Bình Chi',
  'Vé máy bay 1.500.000đ',
  'Grab 15/12 18:30 65k',
  'Bình 200k',
  'Đi ăn lẩu với Bình',
  'Khoản chi dài với nhiều từ mô tả đi siêu thị mua đồ dùng sinh hoạt 250k chia đôi Mai',
];

// Run in a fresh AOT process so JIT compilation isn't charged to the parser.
void main() {
  const parser = VietnameseQuickExpenseParser();
  final manyPeople = [
    for (var i = 1; i <= 20; i++) 'Thành viên $i',
    ...defaultPeople,
  ];
  final manyGroups = [
    for (var i = 1; i <= 10; i++) 'Nhóm số $i',
    ...defaultGroups,
  ];
  // Measure cold first parse on a fresh parser instance.
  final coldSw = Stopwatch()..start();
  final first = parser.parse(
    benchmarkSamples.first,
    knownPeople: manyPeople,
    knownGroups: manyGroups,
  );
  coldSw.stop();
  final coldMs = coldSw.elapsedMicroseconds / 1000.0;

  // Exercise every input before measuring steady-state latency.
  for (var w = 0; w < 5; w++) {
    for (final s in benchmarkSamples) {
      parser.parse(s, knownPeople: manyPeople, knownGroups: manyGroups);
    }
  }

  final expected = {
    for (final s in benchmarkSamples)
      s: parser.parse(s, knownPeople: manyPeople, knownGroups: manyGroups),
  };
  if (first != expected[benchmarkSamples.first]) {
    throw StateError('Cold and warm results differ');
  }
  const iterations = 50;
  final latenciesUs = <int>[];
  for (var iter = 0; iter < iterations; iter++) {
    for (final s in benchmarkSamples) {
      final sw = Stopwatch()..start();
      final result =
          parser.parse(s, knownPeople: manyPeople, knownGroups: manyGroups);
      sw.stop();
      if (result != expected[s]) throw StateError("Unstable result for $s");
      latenciesUs.add(sw.elapsedMicroseconds);
    }
  }

  latenciesUs.sort();
  final count = latenciesUs.length;
  final meanMs = latenciesUs.reduce((a, b) => a + b) / count / 1000.0;
  final p50Ms = latenciesUs[(count * 0.50).floor()] / 1000.0;
  final p95Ms = latenciesUs[(count * 0.95).floor()] / 1000.0;
  final p99Ms = latenciesUs[(count * 0.99).floor()] / 1000.0;
  final maxMs = latenciesUs.last / 1000.0;

  final noisy = noisyInput;
  final noisySw = Stopwatch()..start();
  final longResult = parser.parse(noisy, knownPeople: defaultPeople);
  noisySw.stop();
  final noisyMs = noisySw.elapsedMicroseconds / 1000.0;
  if (longResult.totalAmountVnd != 450000) {
    throw StateError('Incorrect amount in long input');
  }

  print(
    'AI12_BENCHMARK n=$count cold_ms=${coldMs.toStringAsFixed(3)} '
    'mean_ms=${meanMs.toStringAsFixed(3)} '
    'p50_ms=${p50Ms.toStringAsFixed(3)} '
    'p95_ms=${p95Ms.toStringAsFixed(3)} '
    'p99_ms=${p99Ms.toStringAsFixed(3)} '
    'max_ms=${maxMs.toStringAsFixed(3)} noisy_ms=${noisyMs.toStringAsFixed(3)}',
  );

  if (coldMs >= 5 || p95Ms >= 5 || maxMs >= 5 || noisyMs >= 5) {
    stderr.writeln(
        'AI12 requires cold, p95, max and long input latency below 5 ms.');
    exitCode = 1;
  }
}
