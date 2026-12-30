import 'package:flutter/foundation.dart';
import '../../bills/domain/bill_repository.dart';
import '../../smart_ai/corrections/correction_memory.dart';
import '../domain/ocr_contracts.dart';
import '../domain/receipt_currency.dart';

/// Validated OCR output including line items, header guesses, and local image path.
class OcrApplyPayload {
  final List<BillItemInput> items;
  final Map<int, LineEdit> edits;
  final String? merchantGuess;
  final String? purchaseDateGuess;
  final String? imagePath;
  final String? preferredScope;
  final String? preferredGroupId;
  final bool quickTotalOnly;

  /// For Quick Total this is the reviewed amount, never an extra line.
  /// For itemized drafts this remains the original OCR observation.
  final int? printedTotalVnd;

  const OcrApplyPayload({
    required this.items,
    this.edits = const {},
    this.merchantGuess,
    this.purchaseDateGuess,
    this.imagePath,
    this.preferredScope,
    this.preferredGroupId,
    this.quickTotalOnly = false,
    this.printedTotalVnd,
  });
}

class OcrReviewController extends ChangeNotifier {
  final OcrParseResult source;
  final String? imagePath;
  final List<ParsedReceiptItem> _originals;
  final bool ambiguousCurrency;
  List<ParsedReceiptItem> _items;
  OcrReviewController(this.source,
      {this.imagePath, this.ambiguousCurrency = false})
      : _originals = List.of(source.items),
        _items = List.of(source.items);
  List<ParsedReceiptItem> get items => List.unmodifiable(_items);
  int? totalFor(ParsedReceiptItem i) {
    try {
      if (i.quantity == null || i.unitPriceVnd == null) return null;
      return ExactQuantity.parse(i.quantity!).lineTotalVnd(i.unitPriceVnd!);
    } catch (_) {
      return null;
    }
  }

  int? get checkedTotal => checkedTotalVnd(_items.map((i) => totalFor(i) ?? 0));
  int get computedTotalVnd =>
      checkedTotal ?? (throw RangeError('Tổng hóa đơn vượt giới hạn'));
  int? get discrepancyVnd {
    final total = checkedTotal;
    return source.printedTotalVnd == null || total == null
        ? null
        : source.printedTotalVnd! - total;
  }

  BillItemInput? validatedItem(ParsedReceiptItem i) {
    try {
      // Require a manual edit or removal of suspect original lines. Edited
      // items retain rawLine for provenance but are new objects.
      if ((ambiguousCurrency &&
              _originals.contains(i) &&
              receiptCurrency(i.rawLine) != ReceiptCurrency.unmarked) ||
          i.needsReview ||
          i.name == null ||
          i.quantity == null ||
          i.unitPriceVnd == null ||
          i.unitPriceVnd! > 1000000000000 ||
          totalFor(i) != i.lineTotalVnd) {
        return null;
      }
      return BillItemInput(
          name: i.name!,
          unit: i.unit,
          unitPriceVnd: i.unitPriceVnd!,
          quantity: ExactQuantity.parse(i.quantity!),
          categoryCode: ItemCategory.fromJson(i.suggestedCategoryCode));
    } catch (_) {
      return null;
    }
  }

  bool get canApply =>
      _items.isNotEmpty &&
      checkedTotal != null &&
      _items.every((i) => validatedItem(i) != null);
  List<BillItemInput> toDraftItems() {
    if (!canApply) throw StateError('Cần kiểm tra các dòng OCR');
    return _items.map((i) => validatedItem(i)!).toList();
  }

  OcrApplyPayload toApplyPayload() => OcrApplyPayload(
        items: toDraftItems(),
        edits: {
          for (var i = 0; i < _items.length; i++)
            i: (
              ocrName: _originals[i].name,
              categoryEdited: _items[i].suggestedCategoryCode !=
                  _originals[i].suggestedCategoryCode
            ),
        },
        merchantGuess: source.merchantGuess,
        purchaseDateGuess: source.purchaseDateGuess,
        imagePath: imagePath,
      );

  void update(int index, BillItemInput input) {
    final old = _items[index];
    _items = List.of(_items)
      ..[index] = ParsedReceiptItem(
          name: input.name.trim(),
          unit: input.unit.trim(),
          quantity: input.quantity.toString(),
          unitPriceVnd: input.unitPriceVnd,
          lineTotalVnd: input.lineTotalVnd,
          suggestedCategoryCode: input.categoryCode.jsonValue,
          needsReview: false,
          reviewReasons: const [],
          rawLine: old.rawLine);
    notifyListeners();
  }

  void remove(int index) {
    _originals.removeAt(index);
    _items = List.of(_items)..removeAt(index);
    notifyListeners();
  }
}
