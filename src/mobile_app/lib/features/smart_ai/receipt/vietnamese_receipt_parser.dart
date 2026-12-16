import 'dart:math' as math;

import '../../../shared/exact_quantity.dart';
import '../domain/ocr.dart';
import '../domain/suggestions.dart';
import '../text/normalize_vietnamese.dart';
import 'ocr_geometry.dart';
import 'receipt_layout.dart';
import 'receipt_scope.dart';

part 'layout_receipt_parser.dart';
part 'receipt_table_columns.dart';
part 'receipt_boundary.dart';
part 'receipt_item_grouping.dart';
part 'receipt_numeric_inference.dart';
part 'receipt_observation_refinement.dart';

enum ReceiptNoteKind { adjustment, payment, unparsed, conflictingMetadata }

typedef ReceiptNote = ({ReceiptNoteKind kind, String rawLine});

/// Receipt-level evidence for the AI harness. The FE receives the HD05 result.
typedef ReceiptParseDetails = (OcrParseResult result, List<ReceiptNote> notes);

class VietnameseReceiptParser implements ReceiptParser {
  const VietnameseReceiptParser({this.classifier});

  final CategoryClassifier? classifier;

  @override
  OcrParseResult parse(OcrRawResult raw) => parseWithDetails(raw).$1;

  ReceiptParseDetails parseWithDetails(OcrRawResult raw) {
    final items = <ParsedReceiptItem>[];
    final notes = <ReceiptNote>[];
    final totals = <int>{};
    final dates = <String>{};
    var computed = BigInt.zero;
    String? merchant;
    String? pending;
    var table = false;
    var footer = false;
    String? pendingTotalLabel;

    void note(ReceiptNoteKind kind, String rawLine) =>
        notes.add((kind: kind, rawLine: rawLine));

    void addItem(_Row row, String rawLine) {
      final reasons = <ReviewReason>{};
      final quantity = _quantity(row.quantity);
      final price = _money(row.price);
      if (row.name == null) reasons.add(ReviewReason.missingName);
      if (quantity == null) reasons.add(ReviewReason.missingQuantity);
      if (price == null) reasons.add(ReviewReason.missingUnitPrice);
      if (row.price != null && price == null && !_placeholder(row.price!)) {
        reasons.add(ReviewReason.priceLowConfidence);
      }
      int? lineTotal;
      if (quantity != null && price != null) {
        try {
          lineTotal = quantity.lineTotalVnd(price);
          final next = computed + BigInt.from(lineTotal);
          if (next > _maxVnd) throw RangeError('Receipt total exceeds int64');
          computed = next;
        } on FormatException {
          reasons.add(ReviewReason.nonIntegerLineTotal);
        } on RangeError {
          lineTotal = null;
          reasons.add(ReviewReason.priceLowConfidence);
        }
      }
      if (row.printed != null) {
        final printed = _money(row.printed);
        if (printed == null) {
          reasons.add(ReviewReason.priceLowConfidence);
        } else if (lineTotal != null && printed != lineTotal) {
          reasons.addAll(
              [ReviewReason.priceLowConfidence, ReviewReason.totalMismatch]);
        }
      }
      items.add(ParsedReceiptItem(
        name: row.name,
        unit: row.unit,
        quantity: quantity?.value,
        unitPriceVnd: price,
        lineTotalVnd: lineTotal,
        suggestedCategoryCode: row.name == null
            ? 'UNCATEGORIZED'
            : classifier?.classify(row.name!).categoryCode ?? 'UNCATEGORIZED',
        needsReview: reasons.isNotEmpty,
        reviewReasons: List.unmodifiable(reasons),
        rawLine: rawLine,
      ));
    }

    void flushPending() {
      final line = pending;
      pending = null;
      if (line != null) note(ReceiptNoteKind.unparsed, line);
    }

    void addTotal(int value, String rawLine) {
      totals.add(value);
      if (totals.length > 1) note(ReceiptNoteKind.conflictingMetadata, rawLine);
    }

    final text = raw.fullText.trim();
    final lines =
        text.isNotEmpty ? raw.fullText.split(RegExp(r'\r\n|\r|\n')) : raw.lines;
    if (raw.success && !(text.startsWith('{') && text.endsWith('}'))) {
      for (final source in lines) {
        final line = source.trim();
        if (line.isEmpty) {
          flushPending();
          continue;
        }
        final key = normalizeVietnameseText(line);
        final total = _totalPrefix.firstMatch(key);
        final date = _date.firstMatch(line);
        final merchantLabel = _merchantLabel.firstMatch(line);
        final previousTotalLabel = pendingTotalLabel;
        if (previousTotalLabel != null) {
          pendingTotalLabel = null;
          final value = _money(line);
          if (value != null) {
            addTotal(value, '$previousTotalLabel\n$line');
            continue;
          }
          note(ReceiptNoteKind.unparsed, previousTotalLabel);
        }
        if (total != null) {
          flushPending();
          footer = true;
          final value = _money(_amountSuffix.firstMatch(line)?[0]);
          if (value != null) {
            addTotal(value, line);
          } else if (total[0]!.trim() == key) {
            pendingTotalLabel = line;
          } else {
            note(ReceiptNoteKind.unparsed, line);
          }
        } else if (_adjustment.hasMatch(key) ||
            (_payment.hasMatch(key) && !_hasPricedItemRow(line))) {
          flushPending();
          note(
              _adjustment.hasMatch(key)
                  ? ReceiptNoteKind.adjustment
                  : ReceiptNoteKind.payment,
              line);
        } else if (footer) {
          note(ReceiptNoteKind.unparsed, line);
        } else if (_dateLabel.hasMatch(key) ||
            (date != null && _standaloneDate.hasMatch(line))) {
          flushPending();
          final value = _purchaseDate(date);
          if (value == null) {
            note(ReceiptNoteKind.unparsed, line);
          } else {
            dates.add(value);
            if (dates.length > 1)
              note(ReceiptNoteKind.conflictingMetadata, line);
          }
        } else if (merchantLabel != null ||
            (merchant == null &&
                !table &&
                !_isRow(line) &&
                _merchantPrefix.hasMatch(key))) {
          flushPending();
          merchant ??= merchantLabel?[1]?.trim() ?? line;
        } else if (_header.hasMatch(key)) {
          flushPending();
          table = true;
        } else if (_metadata.hasMatch(key) ||
            _isObviousNoiseLine(line, key) ||
            key.isEmpty && !_placeholder(line)) {
          flushPending();
        } else {
          final row = _parseRow(line);
          if (row != null &&
              row.name == null &&
              pending != null &&
              !line.contains('|') &&
              !line.contains('\t')) {
            final nameLine = pending!;
            pending = null;
            final merged = _parseRow('$nameLine $line');
            if (merged != null) {
              addItem(merged, '$nameLine\n$line');
              table = true;
              continue;
            }
            note(ReceiptNoteKind.unparsed, nameLine);
          }
          flushPending();
          if (row != null) {
            addItem(row, line);
            table = true;
          } else if (_itemName(line) != null && !_moneyLike.hasMatch(line)) {
            pending = line;
          } else {
            note(ReceiptNoteKind.unparsed, line);
          }
        }
      }
      flushPending();
      if (pendingTotalLabel != null) {
        note(ReceiptNoteKind.unparsed, pendingTotalLabel);
      }
    }

    final printed = totals.length == 1 ? totals.single : null;
    final discrepancy = printed == null ? null : printed - computed.toInt();
    final needsReview = items.any((item) => item.needsReview) ||
        (discrepancy != null && discrepancy != 0) ||
        notes.any((note) => note.kind != ReceiptNoteKind.payment);
    return (
      OcrParseResult(
        schemaVersion: '1.0.0',
        status: items.isEmpty
            ? OcrParseStatus.failedNoItems
            : needsReview
                ? OcrParseStatus.partialReviewRequired
                : OcrParseStatus.readyForReview,
        merchantGuess: merchant,
        purchaseDateGuess: dates.length == 1 ? dates.single : null,
        printedTotalVnd: printed,
        computedTotalVnd: computed.toInt(),
        discrepancyVnd: discrepancy,
        items: List.unmodifiable(items),
      ),
      List.unmodifiable(notes),
    );
  }
}

typedef _Row = ({
  String? name,
  String unit,
  String? quantity,
  String? price,
  String? printed,
});

final _maxVnd = BigInt.parse('9223372036854775807');
final _totalPrefix = RegExp(
    r'^(?:tong thanh toan|tong cong|tong tien|grand total|amount due|total|tong(?! (?:sl|so luong|mat hang|mon)(?: |$)))(?: |$)');
final _adjustment = RegExp(
    r'^(?:tam tinh|subtotal|giam gia|chiet khau|khuyen mai|discount|voucher|phu phi|phu thu|phi|vat|thue|service charge|tax)(?: |$)');
final _payment = RegExp(
    r'^(?:thanh toan|tien khach dua|khach dua|tien khach tra|khach tra|tien nhan|tien mat|chuyen khoan|tien thua|tien thoi(?: lai)?|tien tra lai|tra lai|tra khach|cash|change|payment|card)(?: |$)');
final _merchantPrefix =
    RegExp(r'^(?:quan|sieu thi|cua hang|nha hang|tap hoa|tiem)(?: |$)');
final _merchantLabel = RegExp(
    r'^(?:cửa hàng|cua hang|quán|quan|merchant|store)\s*:\s*(.+)$',
    caseSensitive: false);
final _dateLabel = RegExp(r'^(?:ngay mua|ngay lap|ngay|date)(?: |$)');
const _datePattern =
    r'(?:\d{4}[-/]\d{1,2}[-/]\d{1,2}|\d{1,2}[-/.]\d{1,2}[-/.]\d{4})';
final _date = RegExp('(?<![0-9])($_datePattern)(?![0-9])');
final _standaloneDate =
    RegExp('^$_datePattern(?:[ T]\\d{1,2}:\\d{2}(?::\\d{2})?)?\$');
final _header = RegExp(
    r'^(?:stt |ten )?(?:mat hang|hang hoa|mon|item|san pham|ten hang)\b.*\b(?:sl|so luong|qty)\b');
final _metadata = RegExp(
    r'^(?:hoa don|bien lai|receipt|dia chi|address|mst|ma so thue|sdt|tel|hotline|ma hd|so hd|thu ngan|gio|cam on|thank you|hen gap lai|tong (?:sl|so luong|mat hang|mon))(?: |$)');
final _knownUnit = {
  'phan',
  'ly',
  'chai',
  'lon',
  'hop',
  'goi',
  'tui',
  'cai',
  'kg',
  'g',
  'lit',
  'ml',
  'to',
  'bat',
  'dia',
  'mieng',
  'qua',
  'chiec',
  'bo',
  'luot',
  've',
  'dem',
  'thang',
  'gio',
  'cuon',
  'lo',
  'cap',
  'thung',
  'suat',
};
final _currency = RegExp(r'\s*(?:VND|VNĐ|[đ₫])$', caseSensitive: false);
final _vndDigits =
    RegExp(r'^(?:[0-9]+|[0-9]{1,3}([., ])[0-9]{3}(?:\1[0-9]{3})*)$');
const _amount =
    r'[-−]?[0-9OolI][0-9OolI.,]*(?: [0-9]{3})*(?:\s*(?:VND|VNĐ|[đ₫]))?|[?#_—–-]+';
final _amountSuffix =
    RegExp('(?<![0-9A-Za-z.,+-])(?:$_amount)\$', caseSensitive: false);
final _moneyLike = RegExp(r'^[0-9OolI][0-9OolI.,]*$');
final _emptyField = RegExp(r'^(?:[?#_—–-]+)?$');
final _quantityField = RegExp(r'^(?:[0-9OolI][0-9OolI.,]*|[?#_—–-]+)$');
final _explicit = RegExp(
  r'^(?:(.*?)\s+)?([0-9OolI][0-9OolI.,]*|[?#_—–-]+)\s*[xX×*]\s*(.*)$',
);
final _word = RegExp(r'[a-z]');

bool _placeholder(String value) => _emptyField.hasMatch(value);
bool _isRow(String line) => _parseRow(line) != null;

String? _itemName(String text) =>
    _word.hasMatch(normalizeVietnameseText(text)) && !_moneyLike.hasMatch(text)
        ? text.trim()
        : null;

_Row _row(String name, String? quantity, String? price, String? printed,
    {String? unit}) {
  final cleanName = name.trim();
  final lastWord = cleanName.split(RegExp(r'\s+')).last;
  final hasUnit = unit == null &&
      cleanName.length > lastWord.length &&
      _knownUnit.contains(normalizeVietnameseText(lastWord));
  return (
    name: _itemName(hasUnit
        ? cleanName.substring(0, cleanName.length - lastWord.length)
        : cleanName),
    unit: unit == null || unit.isEmpty || _placeholder(unit)
        ? hasUnit
            ? lastWord.toLowerCase()
            : 'phần'
        : unit,
    quantity: quantity,
    price: price,
    printed: printed,
  );
}

_Row? _parseRow(String line) {
  final columns = line.split(RegExp(r'\||\t')).map((c) => c.trim()).toList();
  if (columns.length == 5 &&
      (_quantityField.hasMatch(columns[2]) || columns[2].isEmpty)) {
    return _row(columns[0], columns[2], columns[3],
        columns[4].isEmpty ? null : columns[4],
        unit: columns[1]);
  }
  if (columns.length == 4 &&
      (_quantityField.hasMatch(columns[1]) || columns[1].isEmpty)) {
    return _row(columns[0], columns[1], columns[2],
        columns[3].isEmpty ? null : columns[3]);
  }

  final multiplication = _explicit.firstMatch(line);
  if (multiplication != null) {
    final amounts = multiplication[3]!.trim().split(RegExp(r'\s{2,}'));
    final first = amounts.first;
    if (amounts.length == 2) {
      return _row(
          multiplication[1] ?? '', multiplication[2], first, amounts[1]);
    }
    if (_money(first) != null ||
        _placeholder(first) ||
        _moneyLike.hasMatch(first)) {
      return _row(multiplication[1] ?? '', multiplication[2], first, null);
    }
    final trailing = _amountSuffix.firstMatch(first);
    final before =
        trailing == null ? '' : first.substring(0, trailing.start).trim();
    return _row(multiplication[1] ?? '', multiplication[2],
        before.isEmpty ? first : before, before.isEmpty ? null : trailing![0]);
  }

  final amount = _amountSuffix.firstMatch(line);
  if (amount == null) return null;
  if (!_placeholder(amount[0]!) && !RegExp(r'[0-9]').hasMatch(amount[0]!)) {
    return null;
  }
  final beforeAmount = line.substring(0, amount.start).trimRight();
  if (beforeAmount.isEmpty) return null;
  final split = beforeAmount.lastIndexOf(RegExp(r'\s'));
  final lastToken = beforeAmount.substring(split + 1);
  final prefix = beforeAmount.substring(0, split + 1).trim();
  final earlierAmount = _amountSuffix.firstMatch(beforeAmount);
  if (earlierAmount != null && _money(earlierAmount[0]) != null) {
    final beforePrice =
        beforeAmount.substring(0, earlierAmount.start).trimRight();
    final boundary = beforePrice.lastIndexOf(RegExp(r'\s'));
    final possibleQuantity = beforePrice.substring(boundary + 1);
    if (_quantity(possibleQuantity) != null) {
      return _row(beforePrice.substring(0, boundary + 1), possibleQuantity,
          earlierAmount[0], amount[0]);
    }
  }
  if (_quantityField.hasMatch(lastToken)) {
    return _row(prefix, lastToken, amount[0], null);
  }
  if (_placeholder(amount[0]!) && _itemName(beforeAmount) != null) {
    return _row(beforeAmount, null, null, null);
  }
  // A single trailing amount is ambiguous between unit price and line total.
  return _itemName(beforeAmount) == null
      ? null
      : _row(beforeAmount, null, null, null);
}

int? _money(String? value) {
  if (value == null) return null;
  final digits = value.trim().replaceFirst(_currency, '').trim();
  if (!_vndDigits.hasMatch(digits)) return null;
  final integer = BigInt.parse(digits.replaceAll(RegExp(r'[., ]'), ''));
  return integer <= _maxVnd ? integer.toInt() : null;
}

ExactQuantity? _quantity(String? value) {
  try {
    return value == null
        ? null
        : ExactQuantity.parse(value.replaceAll(',', '.'));
  } on FormatException {
    return null;
  }
}

String? _purchaseDate(RegExpMatch? match) {
  if (match == null) return null;
  final parts = match[1]!.split(RegExp(r'[-/.]'));
  final iso = parts.first.length == 4;
  final year = int.parse(iso ? parts.first : parts.last);
  final month = int.parse(parts[1]);
  final day = int.parse(iso ? parts.last : parts.first);
  final date = DateTime.utc(year, month, day);
  if (year == 0 || date.year != year || date.month != month || date.day != day)
    return null;
  return date.toIso8601String().substring(0, 10);
}
