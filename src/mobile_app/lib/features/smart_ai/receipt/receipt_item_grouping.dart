part of 'vietnamese_receipt_parser.dart';

void _removeIdentifierCells(
    List<_SpatialRow> rows, List<_ColumnLabel> headers, ReceiptLayout layout) {
  final sequence = <_SpatialRow>[];
  for (final row in rows) {
    final codes = row.numbers
        .where((c) =>
            RegExp(r'^\d{8,}$').hasMatch(c.text) &&
            ((row.nameX != null && c.center < row.nameX!) ||
                (row.nameX == null &&
                    !_hasNumericHeadingEvidence(
                        c, headers, layout.glyphHeight))))
        .toList();
    if (codes.isNotEmpty) {
      row.numbers.removeWhere(codes.contains);
      row.issues.add('barcode_context');
    }
    final model =
        RegExp(r'^[A-Z0-9]+(?:[-/][A-Z0-9]+){2,}$').hasMatch(row.name);
    if (model && codes.isNotEmpty) {
      row.name = '';
      row.issues.add('code_only_item');
      row.numbers.removeWhere(
          (c) => _shortIndex.hasMatch(c.text) && c.center < (row.nameX ?? 0));
    }
    if (row.numbers.length >= 4 &&
        row.nameX != null &&
        _shortIndex.hasMatch(row.numbers.first.text) &&
        row.numbers.first.center < row.nameX!) sequence.add(row);
  }
  if (sequence.length >= 2) {
    var valid = 0;
    for (var i = 1; i < sequence.length; i++) {
      final a = int.tryParse(sequence[i - 1].numbers.first.text),
          b = int.tryParse(sequence[i].numbers.first.text);
      if (a != null && b == a + 1) valid++;
    }
    if (valid == sequence.length - 1) {
      for (final row in sequence) {
        row.numbers.removeAt(0);
        row.issues.add('inferred_sequence_context');
      }
    }
  }
}

void _groupLogicalItems(List<_SpatialRow> allRows, double h, bool hasHeader) {
  _joinWrappedNames(allRows, h, hasHeader);
  final rows = allRows.where((r) => !r.used).toList();
  final n = rows.length;
  final value = List<double>.filled(n + 1, double.negativeInfinity);
  value[0] = 0;
  final from = List<int>.filled(n + 1, 0);
  bool code(_SpatialRow r) =>
      r.issues.contains('code_only_item') ||
      r.issues.contains('barcode_context');
  for (var end = 1; end <= n; end++) {
    value[end] = value[end - 1];
    from[end] = end - 1;
    for (var start = math.max(0, end - 4); start < end - 1; start++) {
      final span = rows.sublist(start, end);
      final numeric = span.where((r) => r.numbers.isNotEmpty).toList();
      if (numeric.length != 1) continue;
      final anchor = numeric.single;
      if (anchor.numbers.length < 2) continue;
      if (anchor.name.isNotEmpty &&
          span.where((r) => r != anchor).any((r) => !r.name.startsWith('(')))
        continue;
      var ok = true, benefit = 0.0;
      for (var j = 1; j < span.length; j++) {
        if (span[j].band.y - span[j - 1].band.y > h * 1.8) ok = false;
      }
      for (final fragment in span.where((r) => r != anchor)) {
        final gap = fragment.band.y - anchor.band.y;
        final parenthetical =
            fragment.name.startsWith('(') && fragment.name.endsWith(')');
        if (fragment.name.isEmpty && !code(fragment)) ok = false;
        if (gap > 0 && !parenthetical) ok = false;
        if (fragment.name.startsWith('+') && gap > 0) ok = false;
        if (fragment.band.ambiguous && !parenthetical) ok = false;
        // A nearby competing numeric item prevents greedy ownership borrowing.
        final others = rows.where((r) =>
            r != anchor &&
            r.numbers.isNotEmpty &&
            (r.band.y - fragment.band.y).abs() <= (gap.abs() + h * .42));
        if (others.isNotEmpty) ok = false;
        benefit += 3 - (gap.abs() / h) * .5;
      }
      if (ok && value[start] + benefit > value[end]) {
        value[end] = value[start] + benefit;
        from[end] = start;
      }
    }
  }
  var end = n;
  while (end > 0) {
    final start = from[end];
    if (end - start > 1) {
      final span = rows.sublist(start, end),
          anchor =
              rows.sublist(start, end).firstWhere((r) => r.numbers.isNotEmpty);
      for (final r in span.where((r) => r != anchor)) {
        anchor.attach(r);
        anchor.unit ??= r.unit;
      }
    }
    end = start;
  }
}

// A heading only protects a long value when that value parses for its role.
// A long identifier aligned near Q is not an observed quantity.
bool _hasNumericHeadingEvidence(
    _NumberCell cell, List<_ColumnLabel> headers, double h) {
  final role = _headingAt((center: cell.center, right: cell.x),
      headers.where((l) => _numericRoles.contains(l.role)).toList(), h);
  return role == _Role.quantity
      ? _quantity(cell.text) != null
      : (role == _Role.unitPrice || role == _Role.lineTotal) &&
          _spatialMoney(cell.text) != null;
}
