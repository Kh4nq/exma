part of 'vietnamese_receipt_parser.dart';

class ReceiptRowEvidence {
  const ReceiptRowEvidence(this.bands, this.observedTotal, this.issues,
      {this.calculatedTotal});

  final List<ReceiptBand> bands;
  final int? observedTotal;
  final int? calculatedTotal;
  final List<String> issues;
}

typedef ReceiptBalance = ({
  int? lineAmountsVnd,
  int? adjustmentsVnd,
  int? expectedVnd,
  int? differenceVnd,
  String status,
});

typedef LayoutParseDetails = ({
  OcrParseResult result,
  ReceiptLayout? layout,
  List<ReceiptRowEvidence> evidence,
  List<ReceiptNote> notes,
  ReceiptBalance? balance,
});

/// The positions and evidence stay in AI. FE continues to receive HD05.
class LayoutReceiptParser implements ReceiptParser {
  const LayoutReceiptParser(
      {this.classifier,
      this.reconstructor = const ReceiptLayoutReconstructor()});

  final CategoryClassifier? classifier;
  final ReceiptLayoutReconstructor reconstructor;

  @override
  OcrParseResult parse(OcrRawResult raw) => analyze(raw).result;

  LayoutParseDetails analyze(OcrRawResult raw) {
    final legacy = VietnameseReceiptParser(classifier: classifier);
    if (raw is PositionedOcrResult) {
      final scope = assessReceiptScope(raw.geometry);
      if (scope.ambiguous) {
        return (
          result: OcrParseResult(
              schemaVersion: '1.0.0',
              status: OcrParseStatus.failedNoItems,
              computedTotalVnd: 0,
              items: const []),
          layout: null,
          evidence: const [],
          balance: null,
          notes: [(kind: ReceiptNoteKind.unparsed, rawLine: scope.reason)],
        );
      }
    }
    final layout = raw is PositionedOcrResult
        ? reconstructor.reconstruct(raw.geometry)
        : null;
    if (layout == null) return _textFallback(legacy, raw);

    final headerIndex = layout.bands.indexWhere(_isTableHeader);
    final headers = headerIndex < 0
        ? <_ColumnLabel>[]
        : _columnLabels(layout.bands[headerIndex]);
    final candidates = <_SpatialRow>[];
    final notes = <ReceiptNote>[];
    final metadata = <String>[];
    final totals = <(int, String, int, int)>[];
    int? ambiguousTotalRank;
    final adjustments = <(int, String)>[];
    var footer = false;
    for (final (index, band) in layout.bands.indexed) {
      if (index == headerIndex) continue;
      final line = band.text;
      final label = normalizeVietnameseText(line);
      if (index < headerIndex) {
        if (_knownReceiptHeader(line, label)) metadata.add(line);
        continue;
      }
      final payment =
          (_payment.hasMatch(label) || _spatialPayment.hasMatch(label)) &&
              !_hasPricedItemRow(line);
      // Preserve a structurally complete item even when its name starts like metadata.
      if (_isAuxiliaryReceiptLine(line) &&
          (payment || _readBand(band, layout, headers).numbers.length < 2)) {
        notes.add((
          kind: payment ? ReceiptNoteKind.payment : ReceiptNoteKind.unparsed,
          rawLine: line
        ));

        continue;
      }
      final totalRank = _receiptSummaryRank(line);
      if (totalRank != null) {
        footer = true;
        if (_hasSplitSummaryLabel(band, layout)) {
          ambiguousTotalRank =
              math.max(ambiguousTotalRank ?? totalRank, totalRank);
          notes.add((kind: ReceiptNoteKind.conflictingMetadata, rawLine: line));
          continue;
        }
        final amount = _spatialMoney(_amountSuffix.firstMatch(line)?[0]);
        if (amount == null) {
          notes.add((kind: ReceiptNoteKind.unparsed, rawLine: line));
        } else {
          totals.add((totalRank, line, amount, index));
        }
      } else if (payment) {
        notes.add((kind: ReceiptNoteKind.payment, rawLine: line));
      } else if (_adjustment.hasMatch(label) ||
          _spatialAdjustment.hasMatch(label)) {
        notes.add((kind: ReceiptNoteKind.adjustment, rawLine: line));
        // A tax-rate prefix can share a continuation with an item's numeric cells.
        final prior = candidates.lastOrNull;
        final prefix = _itemTaxPrefix.firstMatch(line);
        var continuation = false;
        if (!footer &&
            headerIndex >= 0 &&
            prior != null &&
            prior.name.isNotEmpty &&
            !prior.used &&
            prior.numbers.isEmpty &&
            prefix != null &&
            band.y - prior.band.y <= layout.glyphHeight * 1.8) {
          final tail = _readBand(band, layout, headers, skipText: prefix[0]!);
          if (tail.numbers.length == 3 &&
              tail.name.isEmpty &&
              tail.numbers
                  .every((number) => _spatialMoney(number.text) != null)) {
            tail.attach(prior);
            candidates.add(tail);
            continuation = true;
          }
        }
        if (!continuation) adjustments.add((index, line));
      } else if (_knownReceiptHeader(line, label)) {
        metadata.add(line);
      } else if (footer) {
        notes.add((kind: ReceiptNoteKind.unparsed, rawLine: line));
      } else {
        candidates.add(_readBand(band, layout, headers));
      }
    }
    final (meta, metaNotes) = legacy.parseWithDetails(OcrRawResult(
      success: true,
      fullText: metadata.join('\n'),
      lines: metadata,
      elapsedMs: raw.elapsedMs,
    ));
    notes.addAll(metaNotes);
    int? printedTotal, selectedTotalIndex;
    if (totals.isNotEmpty) {
      final rank = totals.map((entry) => entry.$1).reduce(math.max);
      final best = totals.where((entry) => entry.$1 == rank).toList();
      final distinct = best.map((entry) => entry.$3).toSet();
      if (distinct.length == 1 &&
          (ambiguousTotalRank == null || rank > ambiguousTotalRank)) {
        printedTotal = distinct.single;
        selectedTotalIndex = best.first.$4;
      } else {
        notes.addAll(best.map((entry) =>
            (kind: ReceiptNoteKind.conflictingMetadata, rawLine: entry.$2)));
      }
    }
    if (headers.isEmpty && candidates.every((row) => row.numbers.isEmpty)) {
      return _textFallback(legacy, raw, layout: layout);
    }
    _prepareRows(candidates, headers, layout, notes);
    _removeIdentifierCells(candidates, headers, layout);
    _mergeObservedMoneyFragments(candidates, headers, layout);
    _groupLogicalItems(candidates, layout.glyphHeight, headers.isNotEmpty);
    _filterObservedNameTokens(candidates, headers, layout);
    final rows = candidates
        .where((row) =>
            !row.used && (row.numbers.isNotEmpty || row.standaloneName))
        .toList();
    if (headers.isEmpty) {
      _identifyUnlabeledColumns(rows, layout, printedTotal);
    } else {
      _assignTableColumns(rows, headers, layout);
    }

    _rescueNumericColumns(rows, headers, layout);
    var computed = BigInt.zero;
    final items = <ParsedReceiptItem>[];
    final evidence = <ReceiptRowEvidence>[];
    for (final row in rows) {
      // Keep metadata anchors through grouping and column assignment. Only
      // suppress obvious noise without a financial role, retaining its source.
      if (row.numbers.every((n) => n.role == null) &&
          row.bands.any((b) {
            final label = normalizeVietnameseText(b.text);
            return _explicitContactMetadata(b.text, label) ||
                _isObviousNoiseLine(b.text, label);
          })) {
        notes.add((kind: ReceiptNoteKind.unparsed, rawLine: row.rawLine));
        continue;
      }
      if (row.name.isEmpty &&
          row.numbers.length == 1 &&
          row.numbers.single.role == null &&
          !row.issues.contains('row_alignment_ambiguous')) {
        notes.add((kind: ReceiptNoteKind.unparsed, rawLine: row.rawLine));
        continue;
      }
      final reasons = <ReviewReason>{};
      String? value(_Role role) {
        final matches =
            row.numbers.where((number) => number.role == role).toList();
        if (matches.length == 1) return matches.single.text;
        if (matches.length > 1) row.issues.add('duplicate_column');
        return null;
      }

      final name = _itemName(row.name);
      final qty = _quantity(value(_Role.quantity));
      final price = _spatialMoney(value(_Role.unitPrice));
      final observed = _spatialMoney(value(_Role.lineTotal));
      if (name == null) reasons.add(ReviewReason.missingName);
      if (qty == null) reasons.add(ReviewReason.missingQuantity);
      if (price == null) reasons.add(ReviewReason.missingUnitPrice);
      if (row.numbers.any((n) => n.role == null))
        row.issues.add('unassigned_numeric_cell');
      if (row.numbers.any(
          (n) => n.role == _Role.lineTotal && _spatialMoney(n.text) == null)) {
        row.issues.add('illegible_printed_amount');
      }
      int? calculated;
      if (qty != null && price != null) {
        try {
          calculated = qty.lineTotalVnd(price);
          final next = computed + BigInt.from(calculated);
          if (next > _maxVnd) throw RangeError('Receipt total exceeds int64');
          computed = next;
        } on RangeError {
          calculated = null;
          reasons.add(ReviewReason.priceLowConfidence);
        } on FormatException {
          reasons.add(ReviewReason.nonIntegerLineTotal);
        }
      }
      if (observed != null && calculated != null && observed != calculated) {
        row.issues.add('printed_amount_disagrees');
        reasons.add(ReviewReason.totalMismatch);
      }
      if (row.issues.isNotEmpty) reasons.add(ReviewReason.priceLowConfidence);
      items.add(ParsedReceiptItem(
        name: name,
        unit: row.unit ?? 'phần',
        quantity: qty?.value,
        unitPriceVnd: price,
        lineTotalVnd: calculated ?? observed,
        suggestedCategoryCode: name == null
            ? 'UNCATEGORIZED'
            : classifier?.classify(name).categoryCode ?? 'UNCATEGORIZED',
        needsReview: reasons.isNotEmpty,
        reviewReasons: List.unmodifiable(reasons),
        rawLine: row.rawLine,
      ));
      evidence.add(ReceiptRowEvidence(
          List.unmodifiable(row.bands), observed, List.unmodifiable(row.issues),
          calculatedTotal: calculated));
    }
    final discrepancy =
        printedTotal == null ? null : printedTotal - computed.toInt();
    final balance = printedTotal == null
        ? null
        : _reconcileReceipt(
            evidence,
            adjustments
                .where((entry) => entry.$1 < selectedTotalIndex!)
                .map((entry) => entry.$2),
            printedTotal);
    final review = items.any((item) => item.needsReview) ||
        notes.any((note) => note.kind != ReceiptNoteKind.payment) ||
        discrepancy != null && discrepancy != 0 ||
        balance?.status == 'mismatch';
    return (
      result: OcrParseResult(
        schemaVersion: '1.0.0',
        status: items.isEmpty
            ? OcrParseStatus.failedNoItems
            : review
                ? OcrParseStatus.partialReviewRequired
                : OcrParseStatus.readyForReview,
        merchantGuess: meta.merchantGuess,
        purchaseDateGuess: meta.purchaseDateGuess,
        printedTotalVnd: printedTotal,
        computedTotalVnd: computed.toInt(),
        discrepancyVnd: discrepancy,
        items: List.unmodifiable(items),
      ),
      layout: layout,
      evidence: List.unmodifiable(evidence),
      notes: List.unmodifiable(notes),
      balance: balance,
    );
  }

  void _prepareRows(List<_SpatialRow> rows, List<_ColumnLabel> headers,
      ReceiptLayout layout, List<ReceiptNote> notes) {}
}

LayoutParseDetails _textFallback(
    VietnameseReceiptParser parser, OcrRawResult raw,
    {ReceiptLayout? layout}) {
  final (result, notes) = parser.parseWithDetails(raw);
  return (
    result: result,
    layout: layout,
    evidence: const [],
    notes: notes,
    balance: null
  );
}

final _discountLabel =
    RegExp(r'^(?:tien chiet khau|chiet khau|giam gia|discount|voucher)(?: |$)');
final _addedCharge = RegExp(
    r'^(?:phu thu|phu phi|phi dich vu|service charge|cong (?:tien )?thue)(?: |$)');
final _possiblyIncluded = RegExp(r'^(?:vat|thue|tax|khuyen mai|phi)(?: |$)');

ReceiptBalance _reconcileReceipt(
    List<ReceiptRowEvidence> rows, Iterable<String> adjustments, int total) {
  var base = BigInt.zero, delta = BigInt.zero;
  var uncertain = false;
  var complete = rows.isNotEmpty;
  for (final row in rows) {
    final amount = row.observedTotal ?? row.calculatedTotal;
    if (amount == null) {
      complete = false;
    } else {
      base += BigInt.from(amount);
    }
  }
  for (final line in adjustments) {
    final label = normalizeVietnameseText(line);
    final discount = _discountLabel.hasMatch(label);
    final extra = _addedCharge.hasMatch(label);
    if (!discount && !extra && !_possiblyIncluded.hasMatch(label)) continue;
    final printed = _amountSuffix.firstMatch(line)?[0];
    final unsigned = printed?.replaceFirst(RegExp(r'^[-−]'), '');
    final amount = _spatialMoney(unsigned);
    if (amount == null || !discount && (!extra || printed != unsigned)) {
      uncertain = true;
    } else {
      delta += BigInt.from(discount ? -amount : amount);
    }
  }
  final expected = base + delta;
  if (base > _maxVnd || expected.abs() > _maxVnd || delta.abs() > _maxVnd)
    complete = false;
  final difference =
      complete && !uncertain ? BigInt.from(total) - expected : null;
  final comparable = difference != null && difference.abs() <= _maxVnd;
  return (
    lineAmountsVnd: complete ? base.toInt() : null,
    adjustmentsVnd: complete && !uncertain ? delta.toInt() : null,
    expectedVnd: comparable ? expected.toInt() : null,
    differenceVnd: comparable ? difference.toInt() : null,
    status: !complete
        ? 'incomplete_rows'
        : !comparable
            ? 'unresolved_adjustments'
            : difference == BigInt.zero
                ? 'matches'
                : 'mismatch',
  );
}

bool _knownReceiptHeader(String line, String label) =>
    _dateLabel.hasMatch(label) ||
    _standaloneDate.hasMatch(line) ||
    _merchantLabel.hasMatch(line) ||
    (_merchantPrefix.hasMatch(label) && !_amountSuffix.hasMatch(line)) ||
    _metadata.hasMatch(label) ||
    _receiptItemCount.hasMatch(label);

final _spatialPayment =
    RegExp(r'^(?:(?:tong )?(?:tien )?khach (?:dua|tra)|tien thoi(?: lai)?|'
        r'tien tra lai|tien thua|tien thu|phuong thuc thanh toan|tra khach)(?: |$)');
final _spatialAdjustment =
    RegExp(r'^(?:tien chiet khau|cong (?:tien )?thue)(?: |$)');
final _receiptItemCount =
    RegExp(r'^tong (?:so(?! thanh toan)|sl|so luong)(?: |$)');
final _itemTaxPrefix =
    RegExp(r'^(?:vat|thuế)\s+\d{1,3}\s*%\s+', caseSensitive: false);
final _receiptTotal = RegExp(
    r'^(?:tong(?: cong(?: vat)?| tien)?|thanh (?:tien|tlen)|grand total|amount due|total)$');
final _amountDue = RegExp(r'^(?:tong (?:so )?|tien )thanh toan$');

int? _summaryRank(String line) {
  final suffix = _amountSuffix.firstMatch(line);
  final label = normalizeVietnameseText(
      suffix == null ? line : line.substring(0, suffix.start));
  if (_amountDue.hasMatch(label)) return 2;
  if (_receiptTotal.hasMatch(label)) return 1;
  return null;
}

enum _Role { name, quantity, unitPrice, lineTotal, unit, sequence, adjustment }

const _labels = {
  'ten mon': _Role.name,
  'ten hang': _Role.name,
  'mat hang': _Role.name,
  'ten san pham': _Role.name,
  'hang hoa': _Role.name,
  'san pham': _Role.name,
  'item': _Role.name,
  'description': _Role.name,
  'mon': _Role.name,
  'sl': _Role.quantity,
  'so luong': _Role.quantity,
  'qty': _Role.quantity,
  'don gia': _Role.unitPrice,
  'd gia': _Role.unitPrice,
  'gia': _Role.unitPrice,
  'unit price': _Role.unitPrice,
  'thanh tien': _Role.lineTotal,
  'thanh tlen': _Role.lineTotal,
  't tien': _Role.lineTotal,
  'l tien': _Role.lineTotal,
  'tong tien': _Role.lineTotal,
  'amount': _Role.lineTotal,
  'line total': _Role.lineTotal,
  'dvt': _Role.unit,
  'don vi': _Role.unit,
  'unit': _Role.unit,
  'stt': _Role.sequence,
  'tt': _Role.sequence,
  'no': _Role.sequence,
  'ck': _Role.adjustment,
};

const _numericRoles = {_Role.quantity, _Role.unitPrice, _Role.lineTotal};
typedef _ColumnLabel = ({_Role role, double x});

bool _isTableHeader(ReceiptBand band) {
  final labels = _columnLabels(band);
  final numeric = labels.where((label) => _numericRoles.contains(label.role));
  return !band.tokens.any((token) => _money(token.text) != null) &&
      (numeric.length >= 2 ||
          numeric.isNotEmpty &&
              labels.any((label) => label.role == _Role.name));
}

List<_ColumnLabel> _columnLabels(ReceiptBand band) {
  final labels = <_ColumnLabel>[];
  final words = band.tokens;
  var i = 0;
  while (i < words.length) {
    var consumed = 0;
    for (var count = math.min(3, words.length - i); count > 0; count--) {
      final tokens = words.sublist(i, i + count);
      final key = normalizeVietnameseText(tokens.map((t) => t.text).join(' '));
      final role = _labels[key] ?? _nearMoneyHeading(key);
      if (role == null && (key == 'don giasl' || key == 'giasl')) {
        final left = tokens.first.box.left;
        final width = tokens.last.box.right - left;
        labels.addAll([
          (role: _Role.unitPrice, x: left + width * .35),
          (role: _Role.quantity, x: left + width * .88),
        ]);
        consumed = count;
        break;
      }
      if (role == null) continue;
      final position = (tokens.first.box.left + tokens.last.box.right) / 2;
      if (!labels.any((label) => label.role == role))
        labels.add((role: role, x: position));
      consumed = count;
      break;
    }
    i += math.max(1, consumed);
  }
  // A leftmost T can be the surviving letter of TT. Require a distinct
  // name column and keep the normal numeric heading precedence.
  final name = labels.where((label) => label.role == _Role.name).firstOrNull;
  if (name != null &&
      labels.every((label) => label.role != _Role.sequence) &&
      words.isNotEmpty &&
      normalizeVietnameseText(words.first.text) == 't' &&
      words.first.box.right < name.x &&
      labels
          .where((label) => _numericRoles.contains(label.role))
          .every((label) => label.x > name.x)) {
    labels.add((role: _Role.sequence, x: words.first.x));
  }
  return labels.any((label) => _numericRoles.contains(label.role))
      ? labels
      : const [];
}

_Role? _nearMoneyHeading(String key) {
  // Only full multi-word headings are long enough to tolerate an OCR edit.
  if (key.length < 7 || key.split(' ').length != 2) return null;
  for (final (label, role) in [
    ('thanh tien', _Role.lineTotal),
    ('don gia', _Role.unitPrice)
  ]) {
    final shorter = key.length <= label.length ? key : label;
    final longer = key.length <= label.length ? label : key;
    final difference = longer.length - shorter.length;
    if (difference > 1) continue;
    var index = 0;
    while (index < shorter.length && shorter[index] == longer[index]) {
      index++;
    }
    if (difference == 0 &&
            index < shorter.length &&
            shorter.substring(index + 1) == longer.substring(index + 1) ||
        difference == 1 &&
            shorter.substring(index) == longer.substring(index + 1)) {
      return role;
    }
  }
  return null;
}

typedef _ObservationSpan = ({OcrRegionId source, int start, int end});

class _NumberCell {
  _NumberCell(this.text, this.x,
      {double? center,
      this.role,
      this.tokens = const [],
      this.sourceSpans = const []})
      : center = center ?? x;
  final String text;
  final List<ReceiptToken> tokens;
  final List<_ObservationSpan> sourceSpans;
  final double x;
  final double center;
  _Role? role;
}

class _SpatialRow {
  _SpatialRow(this.band, this.name, this.nameX, this.numbers, this.unit)
      : bands = [band] {
    if (band.ambiguous) issues.add('row_alignment_ambiguous');
  }

  final ReceiptBand band;
  final List<ReceiptBand> bands;
  final List<ReceiptToken> nameTokens = [];
  String name;
  double? nameX;
  final List<_NumberCell> numbers;
  String? unit;
  final issues = <String>{};
  bool used = false;
  bool standaloneName = false;

  String get rawLine => bands.map((r) => r.text).join('\n');

  void attach(_SpatialRow fragment) {
    final before = fragment.band.y < band.y;
    name = (before ? [fragment.name, name] : [name, fragment.name])
        .join(' ')
        .trim();
    nameX ??= fragment.nameX;
    bands.addAll(fragment.bands);
    nameTokens.addAll(fragment.nameTokens);
    nameTokens
        .sort((a, b) => a.y == b.y ? a.x.compareTo(b.x) : a.y.compareTo(b.y));
    bands.sort((a, b) => a.y.compareTo(b.y));
    issues.addAll(fragment.issues);
    fragment.used = true;
  }
}

final _spatialArithmetic =
    RegExp(r'^([0-9OolI|][0-9OolI|.,]*)\s*[x×*]\s*(.*)$', caseSensitive: false);
final _multiplicationContinuation =
    RegExp(r'^[x×*]\s*(.*)$', caseSensitive: false);
final _uncertainDigits = RegExp(r'^[-−]?[0-9OolI|][0-9OolI|.,]*$');
final _currencyToken = RegExp(r'^(?:VND|VNĐ|đ|₫)$', caseSensitive: false);
final _wordToken = RegExp(r'\s+');
final _shortIndex = RegExp(r'^\d{1,3}[.)]?$');
final _productCode = RegExp(r'^0\d{6,}$');

_SpatialRow _readBand(
    ReceiptBand band, ReceiptLayout layout, List<_ColumnLabel> headers,
    {String? skipText}) {
  final height = layout.glyphHeight;
  final tokens = band.tokens.toList();
  if (skipText != null) {
    final prefixLength = skipText.trimRight().length;
    var length = 0;
    for (final (i, token) in tokens.indexed) {
      length += token.text.length + (i == 0 ? 0 : 1);
      if (length < prefixLength) continue;
      if (length == prefixLength) tokens.removeRange(0, i + 1);
      break;
    }
  }
  final sequence =
      headers.where((label) => label.role == _Role.sequence).firstOrNull;
  if (sequence != null &&
      tokens.length > 1 &&
      _shortIndex.hasMatch(tokens.first.text) &&
      (tokens.first.x - sequence.x).abs() < height * 1.5) {
    tokens.removeAt(0);
  }
  if (tokens.length > 1 &&
      _productCode.hasMatch(tokens.first.text) &&
      _itemName(tokens[1].text) != null &&
      headers.any((column) =>
          column.role == _Role.name &&
          (column.x - tokens.first.x).abs() <= height * 3)) {
    tokens.removeAt(0);
  }
  final cells = <List<ReceiptToken>>[];
  for (final token in tokens) {
    final gap = cells.isEmpty
        ? double.infinity
        : token.box.left - cells.last.last.box.right;
    final arithmetic = _spatialArithmetic.firstMatch(token.text);
    final startsExpression = arithmetic != null &&
        _quantity(arithmetic[1]) != null &&
        (arithmetic[2]!.trim().isEmpty ||
            _numericWords(arithmetic[2]!.trim()).isNotEmpty);
    // Explicit observed syntax starts a numeric cell even when a short name
    // sits within the geometric gap tolerance. Never split model dimensions.
    if (gap > .82 * math.min(band.height, layout.glyphHeight * 1.4) ||
        startsExpression) {
      cells.add([token]);
    } else {
      cells.last.add(token);
    }
  }

  final names = <String>[];
  final nameTokens = <ReceiptToken>[];
  double? nameX;
  String? unit;
  final numbers = <_NumberCell>[];
  final issues = <String>{};
  final labelTolerance =
      math.max(layout.glyphHeight * 2.1, layout.width * .075);
  _Role? column(double x) {
    final ordered = headers
        .where((label) => (x - label.x).abs() <= labelTolerance)
        .toList()
      ..sort((a, b) => (a.x - x).abs().compareTo((b.x - x).abs()));
    if (ordered.isEmpty) return null;
    if (ordered.length > 1 &&
        ((ordered[1].x - x).abs() - (ordered[0].x - x).abs()) <
            layout.glyphHeight * .25) {
      issues.add('column_alignment_ambiguous');
      return null;
    }
    return ordered.first.role;
  }

  var nextPrice = false;
  for (final cell in cells) {
    final text = cell.map((t) => t.text).join(' ');
    final center = (cell.first.box.left + cell.last.box.right) / 2;
    final role = column(center);
    if (RegExp(r'^(?:VAT|AT|TAX)\s*\d{1,2}%$', caseSensitive: false)
        .hasMatch(text)) continue;
    if (role == _Role.unit &&
        _knownUnit.contains(normalizeVietnameseText(text))) {
      unit = text;
      continue;
    }
    final expression = _spatialArithmetic.firstMatch(text);
    final preceding = numbers.lastOrNull;
    final continuation = preceding == null ||
            preceding.role != null && preceding.role != _Role.quantity ||
            (cell.first.box.left - preceding.x).abs() > layout.glyphHeight * 2.5
        ? null
        : _multiplicationContinuation.firstMatch(text);
    final tail = (expression?[2] ?? continuation?[1])?.trim();
    if (tail != null) {
      final fields = _numericWords(tail);
      if (fields.isNotEmpty || tail.isEmpty) {
        List<_ObservationSpan> spans(int start, int end) {
          var offset = 0;
          final result = <_ObservationSpan>[];
          for (final token in cell) {
            final a = math.max(0, start - offset);
            final b = math.min(token.text.length, end - offset);
            if (a < b) result.add((source: token.source, start: a, end: b));
            offset += token.text.length + 1;
          }
          return result;
        }

        List<ReceiptToken> parents(List<_ObservationSpan> ranges) =>
            cell.where((t) => ranges.any((s) => s.source == t.source)).toList();
        if (expression != null) {
          final ranges = spans(0, expression[1]!.length);
          numbers.add(_NumberCell(expression[1]!, cell.first.x,
              role: _Role.quantity,
              tokens: parents(ranges),
              sourceSpans: ranges));
        } else {
          preceding!.role = _Role.quantity;
        }
        nextPrice = tail.isEmpty;
        if (fields.isNotEmpty) {
          var cursor =
              text.length - (expression?[2] ?? continuation![1])!.length;
          for (final (index, field) in fields.indexed) {
            final start = text.indexOf(field, cursor);
            final ranges = spans(start, start + field.length);
            numbers.add(_NumberCell(field, cell.last.x,
                role: index == 0 ? _Role.unitPrice : null,
                tokens: parents(ranges),
                sourceSpans: ranges));
            cursor = start + field.length;
          }
        }
        continue;
      }
    }
    final pieces = _numericWords(text);
    if (pieces.isNotEmpty) {
      if (role == _Role.name &&
          names.isNotEmpty &&
          cell.first.box.left - (nameX ?? center) < layout.glyphHeight * 5) {
        names.add(text);
        nameTokens.addAll(cell);
        continue;
      }
      for (final (index, piece) in pieces.indexed) {
        final individual = pieces.length == cell.length ? cell[index] : null;
        final x = individual?.x ?? center;
        final semantic = pieces.length == 1 ? role : column(x);
        final field =
            nextPrice && semantic != _Role.lineTotal ? _Role.unitPrice : null;
        nextPrice = false;
        numbers.add(_NumberCell(
            piece, individual?.box.right ?? cell.last.box.right,
            center: x,
            role: field,
            tokens: individual == null ? cell : [individual]));
      }
      continue;
    }
    nextPrice = false;
    if (_itemName(text) == null || _currencyToken.hasMatch(text)) continue;
    names.add(text);
    nameTokens.addAll(cell);
    nameX ??= cell.first.box.left;
  }
  final remainder = numbers.where((n) => n.role == null).singleOrNull;
  if (numbers.length == 3 &&
      numbers.any((n) => n.role == _Role.quantity) &&
      numbers.any((n) => n.role == _Role.unitPrice) &&
      remainder != null) {
    remainder.role = _Role.lineTotal;
  }
  return _SpatialRow(band, names.join(' '), nameX, numbers, unit)
    ..nameTokens.addAll(nameTokens)
    ..issues.addAll(issues);
}

/// Split observations without making a misplaced OCR glyph into a digit.
List<String> _numericWords(String text) {
  if (text.isEmpty) return const [];
  bool numeric(String word) =>
      _spatialMoney(word) != null ||
      _quantity(word) != null ||
      _uncertainDigits.hasMatch(word) ||
      _placeholder(word);
  if (numeric(text)) return [text];
  final words = text
      .split(_wordToken)
      .where((word) => !_currencyToken.hasMatch(word))
      .toList();
  return words.every(numeric) ? words : const [];
}

final _asciiCurrency = RegExp(r'^(?:\d{4,}|\d{1,3}(?:[., ]\d{3})+)\s*[dD]$');

int? _spatialMoney(String? text) {
  final typed = _zeroFractionMoney(text);
  if (typed != null) return typed;
  if (text != null && _asciiCurrency.hasMatch(text)) {
    return _money(text.substring(0, text.length - 1));
  }
  return _money(text);
}

void _joinWrappedNames(List<_SpatialRow> rows, double height, bool hasHeader) {
  final anchors =
      rows.where((row) => !row.used && row.numbers.isNotEmpty).toList();
  var nameStarts = anchors.map((row) => row.nameX).whereType<double>().toList();
  if (nameStarts.isEmpty && hasHeader) {
    nameStarts = rows
        .where((r) => !r.used)
        .map((r) => r.nameX)
        .whereType<double>()
        .toList();
  }
  if (anchors.isEmpty || nameStarts.isEmpty) {
    if (hasHeader) {
      for (final row in rows.where((row) => !row.used && row.name.isNotEmpty)) {
        row.standaloneName = true;
      }
    }
    return;
  }
  final nameColumn = medianLayoutValue(nameStarts);
  for (final row in rows) {
    final x = row.nameX;
    if (row.used ||
        row.numbers.isNotEmpty ||
        x == null ||
        (x - nameColumn).abs() > height * 1.8) continue;
    final parenthetical = row.name.startsWith('(');
    final startsModifier = row.name.startsWith('+');
    final possible = anchors.where((anchor) {
      final gap = row.band.y - anchor.band.y;
      final indentation = x - (anchor.nameX ?? nameColumn);
      return gap.abs() <= height * 1.75 &&
          (!parenthetical || gap > 0) &&
          (!startsModifier || gap < 0) &&
          (gap < 0 || parenthetical || indentation >= height * .16) &&
          !anchors.any((other) =>
              (anchor.band.y - other.band.y) * (row.band.y - other.band.y) < 0);
    }).toList()
      ..sort((a, b) => (a.band.y - row.band.y)
          .abs()
          .compareTo((b.band.y - row.band.y).abs()));
    if (possible.length > 1 &&
        ((possible[1].band.y - row.band.y).abs() -
                (possible[0].band.y - row.band.y).abs()) <
            height * .42) {
      for (final anchor in possible.take(2)) {
        anchor.issues.add('wrapped_name_ambiguous');
      }
      row.standaloneName = true;
    } else if (possible.isNotEmpty &&
        (!row.band.ambiguous ||
            parenthetical &&
                row.name.endsWith(')') &&
                possible.length == 1 &&
                (x - (possible.single.nameX ?? nameColumn)).abs() <=
                    height * .75)) {
      final winner = possible.first;
      winner.attach(row);
    } else if (hasHeader ||
        row.band.y > anchors.first.band.y && row.band.y < anchors.last.band.y) {
      row.standaloneName = true;
    }
  }
}

bool _productMatches(ExactQuantity quantity, int price, int total) {
  try {
    return quantity.lineTotalVnd(price) == total;
  } on FormatException {
    return false;
  } on RangeError {
    return false;
  }
}

void _identifyUnlabeledColumns(
    List<_SpatialRow> rows, ReceiptLayout layout, int? grandTotal) {
  final plain = rows
      .where((row) =>
          row.name.isNotEmpty &&
          row.numbers.isNotEmpty &&
          row.numbers.every((n) => n.role == null))
      .toList();
  if (plain.length < 2) return;
  final tolerance = math.max(layout.glyphHeight * 1.05, layout.width * .012);
  if (plain.length == rows.length &&
      grandTotal != null &&
      plain.every((row) =>
          row.numbers.length == 1 &&
          _spatialMoney(row.numbers.single.text) != null)) {
    final x = plain.map((row) => row.numbers.single.x).toList()..sort();
    final sum = plain.fold(
        BigInt.zero,
        (total, row) =>
            total + BigInt.from(_spatialMoney(row.numbers.single.text)!));
    if (x.last - x.first <= tolerance && sum == BigInt.from(grandTotal)) {
      for (final row in plain) {
        row.numbers.single.role = _Role.lineTotal;
      }
    }
    return;
  }

  final complete = plain.where((row) => row.numbers.length == 3).toList();
  if (complete.length < 2) return;
  final tracks = [
    for (var i = 0; i < 3; i++)
      medianLayoutValue(complete.map((row) => row.numbers[i].x).toList()),
  ];
  if (tracks[1] - tracks[0] < tolerance ||
      tracks[2] - tracks[1] < tolerance ||
      complete.any((row) => row.numbers.indexed
          .any((pair) => (pair.$2.x - tracks[pair.$1]).abs() > tolerance)))
    return;
  final assignments = <(int, int, int, int)>[];
  for (var q = 0; q < 3; q++) {
    for (final p in [0, 1, 2].where((x) => x != q)) {
      final t = 3 - q - p;
      var consistent = 0, informative = 0;
      for (final row in complete) {
        final qty = _quantity(row.numbers[q].text);
        final price = _spatialMoney(row.numbers[p].text);
        final total = _spatialMoney(row.numbers[t].text);
        final qValue = qty == null ? null : double.tryParse(qty.value);
        if (qValue == null ||
            _thousandShape.hasMatch(row.numbers[q].text) ||
            qValue > 1000 ||
            price == null ||
            total == null ||
            price < qValue * 4 ||
            total < qValue * 4) continue;
        if (_productMatches(qty!, price, total)) {
          consistent++;
          if (price != total) informative++;
        }
      }
      if (consistent * 2 >= complete.length && informative > 0)
        assignments.add((q, p, t, consistent));
    }
  }
  assignments.sort((a, b) => b.$4.compareTo(a.$4));
  if (assignments.isEmpty ||
      assignments.length > 1 && assignments[0].$4 == assignments[1].$4) return;
  final (q, p, t, _) = assignments.first;
  final semantics = {q: _Role.quantity, p: _Role.unitPrice, t: _Role.lineTotal};
  for (final row in plain) {
    for (final number in row.numbers) {
      final eligible = tracks.indexed
          .where((track) => (track.$2 - number.x).abs() <= tolerance)
          .toList();
      if (eligible.length == 1) number.role = semantics[eligible.single.$1];
    }
  }
}
