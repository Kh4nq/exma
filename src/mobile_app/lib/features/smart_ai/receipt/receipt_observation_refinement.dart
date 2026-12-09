part of 'vietnamese_receipt_parser.dart';

Set<OcrRegionId> _numberSources(_NumberCell c) =>
    c.tokens.map((t) => t.source).toSet();
bool _overlappingNumberSources(_NumberCell a, _NumberCell b) =>
    _numberSources(a).intersection(_numberSources(b)).isNotEmpty;
bool _standaloneBarcode(String s) => RegExp(r'^\d{8,}$').hasMatch(s);

/// A strict grammar: retain every digit and every printed separator.
String? _joinObservedMoney(String a, String b) {
  if (_standaloneBarcode(a) || _standaloneBarcode(b)) return null;
  if (_spatialMoney(a) != null && _spatialMoney(b) != null) return null;
  if (!RegExp(r'[.,]$').hasMatch(a) && !RegExp(r'^[.,]').hasMatch(b))
    return null;
  final joined = a + b;
  if (!RegExp(
          r'^(?:\d{1,3}(?:,\d{3})+(?:\.00)?|\d{1,3}(?:\.\d{3})+(?:,00)?|\d+[.,]00)$')
      .hasMatch(joined)) return null;
  if (_spatialMoney(joined) == null) return null;
  if (joined.replaceAll(RegExp(r'\D'), '') !=
      (a + b).replaceAll(RegExp(r'\D'), '')) throw StateError('Digit mutation');
  return joined;
}

void _mergeObservedMoneyFragments(
    List<_SpatialRow> rows, List<_ColumnLabel> headers, ReceiptLayout layout) {
  final h = layout.glyphHeight;
  for (final row in rows) {
    if (row.band.ambiguous) continue;
    for (var i = 0; i + 1 < row.numbers.length; i++) {
      final a = row.numbers[i], b = row.numbers[i + 1];
      if (a.role != null ||
          b.role != null ||
          a.tokens.isEmpty ||
          b.tokens.isEmpty ||
          _overlappingNumberSources(a, b)) continue;
      final left = a.tokens.map((t) => t.box.left).reduce(math.min);
      final right = a.tokens.map((t) => t.box.right).reduce(math.max);
      final nextLeft = b.tokens.map((t) => t.box.left).reduce(math.min);
      if (nextLeft - right < 0 || nextLeft - right > h * 1.2) continue;
      final nearNonMoney = headers.any((l) =>
          (l.role == _Role.sequence || l.role == _Role.quantity) &&
          (l.x - a.center).abs() <= h * 1.5);
      if (nearNonMoney) continue;
      final joined = _joinObservedMoney(a.text, b.text);
      if (joined == null) continue;
      final tokens = [...a.tokens, ...b.tokens];
      final end = tokens.map((t) => t.box.right).reduce(math.max);
      row.numbers.replaceRange(i, i + 2,
          [_NumberCell(joined, end, center: (left + end) / 2, tokens: tokens)]);
      // Keep existing ambiguity reasons; successful observed joining is not uncertainty.
      i = math.max(-1, i - 1);
    }
  }
}

void _filterObservedNameTokens(
    List<_SpatialRow> rows, List<_ColumnLabel> headers, ReceiptLayout layout) {
  final h = layout.glyphHeight;
  for (final row in rows.where((r) => !r.used && r.nameTokens.isNotEmpty)) {
    final ts = row.nameTokens;
    final remove = <ReceiptToken>{};
    for (var i = 0; i < ts.length; i++) {
      final t = ts[i], s = t.text.trim();
      if (_standaloneBarcode(s)) remove.add(t);
      if (RegExp(r'^(?:VAT|TAX|AT)\s*\d{1,2}%$', caseSensitive: false)
          .hasMatch(s)) remove.add(t);
      if (RegExp(r'^(?:VAT|TAX|AT)$', caseSensitive: false).hasMatch(s) &&
          i + 1 < ts.length &&
          RegExp(r'^\d{1,2}%$').hasMatch(ts[i + 1].text)) {
        remove.add(t);
        remove.add(ts[i + 1]);
      }
      if (_shortIndex.hasMatch(s) &&
          headers
              .any((l) => l.role == _Role.sequence && (l.x - t.x).abs() <= h))
        remove.add(t);
      if (_knownUnit.contains(normalizeVietnameseText(s)) &&
          headers.any((l) =>
              l.role == _Role.unit &&
              (l.x - t.x).abs() <= h &&
              headers.any(
                  (n) => n.role == _Role.name && (n.x - t.x).abs() > h * 2)))
        remove.add(t);
    }
    // Filter-only must retain the parser's existing observed word order.
    // Geometry-token order can differ from logical name order after attachment.
    final pool = ts.toList(), ordered = <ReceiptToken>[];
    var rest = row.name.trim();
    while (rest.isNotEmpty) {
      final matches = pool
          .where((t) => rest == t.text || rest.startsWith('${t.text} '))
          .toList()
        ..sort((a, b) => b.text.length.compareTo(a.text.length));
      if (matches.isEmpty) break;
      final token = matches.first;
      ordered.add(token);
      pool.remove(token);
      rest = rest.substring(token.text.length).trimLeft();
    }
    // Unresolvable offsets abstain from filtering instead of reordering.
    if (rest.isNotEmpty || pool.isNotEmpty) continue;
    final keep = ordered.where((t) => !remove.contains(t)).toList();
    final name = keep.map((t) => t.text).join(' ').trim();
    if (remove.isNotEmpty && _itemName(name) != null) {
      row.name = name;
      row.nameTokens
        ..clear()
        ..addAll(keep);
      row.nameX = keep.first.box.left;
    }
  }
}
