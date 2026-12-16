import 'package:flutter/foundation.dart';
import '../../bills/domain/bill_repository.dart';
import '../../smart_ai/corrections/correction_memory.dart';
import '../domain/ocr_contracts.dart';
import '../domain/receipt_currency.dart';

/// Snapshot of a deleted OCR review row so Undo SnackBar restores item,
/// original provenance, currency verification state, and exact list index.
typedef RemovedOcrLine = ({
  int index,
  ParsedReceiptItem item,
  ParsedReceiptItem original,
  bool currencyVerified,
});

/// Validated OCR output including line items, header guesses, local image path,
/// and Sprint 4 v2.1 scope / quick-total hints.
class OcrApplyPayload {
  final List<BillItemInput> items;
  final Map<int, LineEdit> edits;
  final String? merchantGuess;
  final String? purchaseDateGuess;
  final String? imagePath;
  final String? preferredScope;
  final String? preferredGroupId;
  final bool quickTotalOnly;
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

String? _normalizeScope(String? scope) {
  final trimmed = scope?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  if (trimmed == 'PERSONAL' || trimmed == 'DIRECT' || trimmed == 'GROUP') {
    return trimmed;
  }
  throw ArgumentError.value(scope, 'scope', 'Unsupported OCR scope');
}

String? _normalizeGroupId(String? groupId) {
  final trimmed = groupId?.trim();
  return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
}

class OcrReviewController extends ChangeNotifier {
  final OcrParseResult source;
  final String? imagePath;
  final List<ParsedReceiptItem> _originals;
  final bool ambiguousCurrency;
  final List<bool> _currencyVerified;
  List<ParsedReceiptItem> _items;
  String? _preferredScope;
  String? _preferredGroupId;
  bool _disposed = false;

  OcrReviewController(
    this.source, {
    this.imagePath,
    this.ambiguousCurrency = false,
    String? initialScope,
    String? initialGroupId,
  })  : _originals = List.of(source.items),
        _items = List.of(source.items),
        _currencyVerified =
            List<bool>.filled(source.items.length, false, growable: true),
        _preferredScope = _normalizeScope(initialScope),
        _preferredGroupId = _normalizeScope(initialScope) == 'GROUP'
            ? _normalizeGroupId(initialGroupId)
            : null;

  bool get isDisposed => _disposed;
  List<ParsedReceiptItem> get items => List.unmodifiable(_items);
  String? get preferredScope => _preferredScope;
  String? get preferredGroupId => _preferredGroupId;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void setPreferredScope(String scope, {String? groupId}) {
    if (_disposed) return;
    final normalized = _normalizeScope(scope)!;
    final normalizedGroup =
        normalized == 'GROUP' ? _normalizeGroupId(groupId) : null;
    if (_preferredScope == normalized &&
        _preferredGroupId == normalizedGroup) {
      return;
    }
    _preferredScope = normalized;
    _preferredGroupId = normalizedGroup;
    notifyListeners();
  }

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

  /// Positive VND total usable for the v2.1 quick-total shortcut when line
  /// items are blurry or incomplete.
  int? get quickTotalVnd {
    final printed = source.printedTotalVnd;
    if (printed != null && printed > 0) return printed;
    final computed = checkedTotal;
    if (computed != null && computed > 0) return computed;
    return null;
  }

  bool get canQuickTotal => !ambiguousCurrency && quickTotalVnd != null;

  BillItemInput? validatedItem(ParsedReceiptItem i) {
    try {
      // Require a manual edit or removal of suspect original lines. Edited
      // items retain rawLine for provenance but are new objects.
      final idx = _items.indexOf(i);
      final unverifiedAmbiguous = ambiguousCurrency &&
          receiptCurrency(i.rawLine) != ReceiptCurrency.unmarked &&
          (idx >= 0 ? !_currencyVerified[idx] : _originals.contains(i));
      if (unverifiedAmbiguous ||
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
        preferredScope: _preferredScope,
        preferredGroupId: _preferredGroupId,
        quickTotalOnly: false,
        printedTotalVnd: source.printedTotalVnd,
      );

  OcrApplyPayload toQuickTotalPayload() {
    final total = quickTotalVnd;
    if (ambiguousCurrency || total == null || total <= 0) {
      throw StateError('Chưa có tổng tiền VND hợp lệ để chia nhanh');
    }
    return OcrApplyPayload(
      items: const [],
      edits: const {},
      merchantGuess: source.merchantGuess,
      purchaseDateGuess: source.purchaseDateGuess,
      imagePath: imagePath,
      preferredScope: _preferredScope,
      preferredGroupId: _preferredGroupId,
      quickTotalOnly: true,
      printedTotalVnd: total,
    );
  }

  void update(int index, BillItemInput input) {
    if (_disposed) return;
    final old = _items[index];
    _currencyVerified[index] = true;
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

  /// Applies a confirmed Correction Memory name suggestion ONLY on explicit
  /// user tap. Monetary fields and currency verification remain untouched.
  void applyMemoryName(int index, String suggestedName) {
    if (_disposed || index < 0 || index >= _items.length) return;
    final trimmed = suggestedName.trim();
    if (trimmed.isEmpty) return;
    final old = _items[index];
    final nextReasons = List<ReviewReason>.unmodifiable(
      old.reviewReasons.where((r) => r != ReviewReason.missingName),
    );
    final nextNeedsReview = old.reviewReasons.contains(ReviewReason.missingName)
        ? nextReasons.isNotEmpty
        : old.needsReview;
    _items = List.of(_items)
      ..[index] = ParsedReceiptItem(
        name: trimmed,
        unit: old.unit,
        quantity: old.quantity,
        unitPriceVnd: old.unitPriceVnd,
        lineTotalVnd: old.lineTotalVnd,
        suggestedCategoryCode: old.suggestedCategoryCode,
        needsReview: nextNeedsReview,
        reviewReasons: nextReasons,
        rawLine: old.rawLine,
      );
    notifyListeners();
  }

  /// Applies a confirmed Correction Memory category suggestion ONLY on
  /// explicit user tap. Monetary fields and review flags remain untouched.
  void applyMemoryCategory(int index, ItemCategory suggestedCategory) {
    if (_disposed || index < 0 || index >= _items.length) return;
    final old = _items[index];
    if (old.suggestedCategoryCode == suggestedCategory.jsonValue) return;
    _items = List.of(_items)
      ..[index] = ParsedReceiptItem(
        name: old.name,
        unit: old.unit,
        quantity: old.quantity,
        unitPriceVnd: old.unitPriceVnd,
        lineTotalVnd: old.lineTotalVnd,
        suggestedCategoryCode: suggestedCategory.jsonValue,
        needsReview: old.needsReview,
        reviewReasons: old.reviewReasons,
        rawLine: old.rawLine,
      );
    notifyListeners();
  }

  RemovedOcrLine remove(int index) {
    final original = _originals.removeAt(index);
    final verified = _currencyVerified.removeAt(index);
    final nextItems = List.of(_items);
    final item = nextItems.removeAt(index);
    _items = nextItems;
    notifyListeners();
    return (
      index: index,
      item: item,
      original: original,
      currencyVerified: verified,
    );
  }

  void restore(RemovedOcrLine removed) {
    if (_disposed) return;
    final insertAt = removed.index.clamp(0, _items.length);
    _originals.insert(insertAt, removed.original);
    _currencyVerified.insert(insertAt, removed.currencyVerified);
    _items = List.of(_items)..insert(insertAt, removed.item);
    notifyListeners();
  }
}
