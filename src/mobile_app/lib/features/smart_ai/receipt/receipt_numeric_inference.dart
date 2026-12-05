part of 'vietnamese_receipt_parser.dart';

int? _zeroFractionMoney(String? source) {
  if (source == null) return null;
  var s = source.trim().replaceFirst(_currency, '').trim();
  // Only zero fractional VND and consistent thousands groups; no digit repair.
  s = s.replaceAllMapped(RegExp(r'([.,])\s+(00)$'), (m) => '${m[1]}${m[2]}');
  for (final pattern in [
    r'^(\d{1,3}(?:,\d{3})+)\.00$',
    r'^(\d{1,3}(?:\.\d{3})+),00$',
    r'^(\d+)[.,]00$'
  ]) {
    final m = RegExp(pattern).firstMatch(s);
    if (m != null) return _money(m[1]!.replaceAll(RegExp(r'[.,]'), ''));
  }
  return null;
}

void _rescueNumericColumns(
    List<_SpatialRow> rows, List<_ColumnLabel> headers, ReceiptLayout layout) {
  final h = layout.glyphHeight,
      tolerance = math.max(h * 1.7, layout.width * .022);
  final complete = rows
      .where((r) =>
          r.numbers.length == 3 &&
          !r.issues.contains('row_alignment_ambiguous'))
      .toList();
  if (headers.isNotEmpty) {
    // Partial rows use independent heading evidence; existing assignments are immutable.
    for (final row in rows) {
      final free = row.numbers.where((c) => c.role == null).toList();
      final slots = <_Role, List<_NumberCell>>{};
      for (final c in free) {
        final role = _headingAt((center: c.center, right: c.x),
            headers.where((l) => _numericRoles.contains(l.role)).toList(), h);
        if (role != null && !row.numbers.any((v) => v.role == role))
          (slots[role] ??= []).add(c);
      }
      for (final e in slots.entries) {
        if (e.value.length == 1 &&
            (e.key != _Role.quantity ||
                !_thousandShape.hasMatch(e.value.single.text) ||
                headers.any((l) => l.role == _Role.quantity))) {
          e.value.single.role = e.key;
          row.issues.add('partial_column_rescue');
        }
      }
    }
  }
  if (complete.length < 2) return;
  final tracks = [
    for (var j = 0; j < 3; j++)
      medianLayoutValue(complete.map((r) => r.numbers[j].x).toList())
  ];
  if (tracks[1] - tracks[0] < h || tracks[2] - tracks[1] < h) return;
  final coherent = complete
      .where((r) => r.numbers.indexed
          .every((e) => (e.$2.x - tracks[e.$1]).abs() <= tolerance))
      .toList();
  if (coherent.length < 2 || coherent.length * 2 < complete.length) return;
  final hypotheses = <(List<_Role>, double)>[];
  for (final roles in _roleOrders(3)) {
    var exact = 0, conflict = 0, informative = 0;
    for (final row in coherent) {
      if (row.numbers.indexed
          .any((e) => e.$2.role != null && e.$2.role != roles[e.$1])) continue;
      final qi = roles.indexOf(_Role.quantity),
          pi = roles.indexOf(_Role.unitPrice),
          ti = roles.indexOf(_Role.lineTotal);
      final q = _quantity(row.numbers[qi].text),
          p = _spatialMoney(row.numbers[pi].text),
          t = _spatialMoney(row.numbers[ti].text);
      if (q == null ||
          p == null ||
          t == null ||
          _thousandShape.hasMatch(row.numbers[qi].text) ||
          double.parse(q.value) > 1000) continue;
      if (_productMatches(q, p, t)) {
        exact++;
        if (p != t) informative++;
      } else {
        conflict++;
      }
    }
    if (exact < 2 || exact <= conflict || informative == 0) continue;
    var position = 0.0;
    for (var j = 0; j < 3; j++) {
      final head = headers.where((l) => l.role == roles[j]).firstOrNull;
      if (head != null)
        position += math.max(0, 2 - (tracks[j] - head.x).abs() / h);
    }
    hypotheses
        .add((roles, position + (5 * exact - 5 * conflict) / coherent.length));
  }
  hypotheses.sort((a, b) => b.$2.compareTo(a.$2));
  if (hypotheses.isEmpty) return;
  final contenders =
      hypotheses.where((x) => hypotheses.first.$2 - x.$2 < 1.15).toList();

  for (final row in rows) {
    if (row.issues.contains('row_alignment_ambiguous')) continue;
    final placements = <int, List<_NumberCell>>{};
    for (final cell in row.numbers.where((c) => c.role == null)) {
      final ds = [for (var j = 0; j < 3; j++) (j, (cell.x - tracks[j]).abs())]
        ..sort((a, b) => a.$2.compareTo(b.$2));
      if (ds.first.$2 > tolerance || ds[1].$2 - ds[0].$2 < h * .28) continue;
      (placements[ds.first.$1] ??= []).add(cell);
    }
    for (final e in placements.entries) {
      final roles = contenders.map((x) => x.$1[e.key]).toSet();
      if (e.value.length != 1 || roles.length != 1) continue;
      final role = roles.single, cell = e.value.single;
      if (row.numbers.any((c) => c.role == role) ||
          role == _Role.quantity && _thousandShape.hasMatch(cell.text))
        continue;
      cell.role = role;
      row.issues.add('robust_column_rescue');
    }
  }
}
