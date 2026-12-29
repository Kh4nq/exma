import 'package:flutter/foundation.dart' show ChangeNotifier, listEquals;
import '../../../shared/vnd_format.dart' show parseVndInput;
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
  List<String> beneficiaryIds,
  int accessRevision,
  String? scope,
  String? groupId,
});

/// Validated OCR output including line items, header guesses, local image path,
/// and Sprint 4 scope / quick-total hints.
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
  final List<List<String>> _beneficiaryIds;
  List<ParsedReceiptItem> _items;
  String? _preferredScope;
  String? _preferredGroupId;
  bool _disposed = false;
  int _accessRevision = 0;
  int _selectionRevision = 0;
  int get selectionRevision => _selectionRevision;
  int _scopeRevision = 0;
  final _revokedAt = <String, int>{};
  Set<String>? _allowedIds;
  String? _namespace;

  /// Reconcile with the current review build before rendering or exporting.
  /// Revoked choices must not reappear when access is granted again.
  void reconcileBeneficiaries(String? namespace, Set<String> allowedIds) {
    final changedAccount = _namespace != null && _namespace != namespace;
    if (changedAccount) {
      _selectionRevision++;
      _scopeRevision = ++_accessRevision;
    }
    for (final id in _allowedIds?.difference(allowedIds) ?? const <String>{}) {
      _revokedAt[id] = ++_accessRevision;
    }
    _namespace = namespace;
    _allowedIds = allowedIds;
    for (var i = 0; i < _beneficiaryIds.length; i++) {
      if (changedAccount || !_beneficiaryIds[i].every(allowedIds.contains)) {
        if (_beneficiaryIds[i].isNotEmpty) _selectionRevision++;
        _beneficiaryIds[i] = const [];
      }
    }
  }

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
        _beneficiaryIds = List<List<String>>.generate(
          source.items.length,
          (_) => const <String>[],
          growable: true,
        ),
        _preferredScope = _normalizeScope(initialScope),
        _preferredGroupId = _normalizeScope(initialScope) == 'GROUP'
            ? _normalizeGroupId(initialGroupId)
            : null;

  bool get isDisposed => _disposed;
  List<ParsedReceiptItem> get items => List.unmodifiable(_items);
  String? get preferredScope => _preferredScope;
  String? get preferredGroupId => _preferredGroupId;

  List<String> beneficiaryIdsFor(int index) {
    if (index < 0 || index >= _beneficiaryIds.length) return const <String>[];
    return List<String>.unmodifiable(_beneficiaryIds[index]);
  }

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
    if (_preferredScope == normalized && _preferredGroupId == normalizedGroup) {
      return;
    }
    _selectionRevision++;
    _scopeRevision = ++_accessRevision;
    _allowedIds = null;
    _preferredScope = normalized;
    _preferredGroupId = normalizedGroup;
    for (var i = 0; i < _beneficiaryIds.length; i++) {
      _beneficiaryIds[i] = const <String>[];
    }
    notifyListeners();
  }

  /// Applies user-confirmed beneficiary IDs ONLY on explicit user tap.
  /// Monetary fields, review flags, and currency verification remain untouched.
  void applyBeneficiarySuggestion(
    int index,
    List<String> beneficiaryIds, {
    required Set<String> allowedParticipantIds,
  }) {
    if (_disposed ||
        index < 0 ||
        index >= _beneficiaryIds.length ||
        _preferredScope == null ||
        _preferredScope == 'PERSONAL') {
      return;
    }
    final sanitized = <String>[];
    final seen = <String>{};
    for (final rawId in beneficiaryIds) {
      final trimmed = rawId.trim();
      if (trimmed.isEmpty ||
          !allowedParticipantIds.contains(trimmed) ||
          (_allowedIds != null && !_allowedIds!.contains(trimmed))) {
        // Reject partial subsets so split shares never silently shift.
        return;
      }
      if (seen.add(trimmed)) {
        sanitized.add(trimmed);
      }
    }
    if (sanitized.isEmpty) return;
    final next = List<String>.unmodifiable(sanitized);
    if (listEquals(_beneficiaryIds[index], next)) return;
    _selectionRevision++;
    _beneficiaryIds[index] = next;
    notifyListeners();
  }

  void clearBeneficiaries(int index) {
    if (_disposed || index < 0 || index >= _beneficiaryIds.length) return;
    if (_beneficiaryIds[index].isEmpty) return;
    _selectionRevision++;
    _beneficiaryIds[index] = const <String>[];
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

  // Quick Split represents the amount as one unit price. A partial row sum
  // must never fill in for missing, conflicting or explicitly cleared input.
  // Reject decimals/mixed separators (e.g. "0.500", "1,000.000") and control
  // or non-ASCII whitespace; accept plain digits or one consistent thousand
  // separator, optionally surrounded by ordinary ASCII spaces.
  static final _quickTotalFormat =
      RegExp(r'^ *(?:\d+|[1-9]\d{0,2}([., ])\d{3}(?:\1\d{3})*) *$');

  static bool validQuickTotal(int? value) =>
      value != null && value > 0 && value <= 1000000000000;

  static int? parseQuickTotalVnd(String raw) {
    if (!_quickTotalFormat.hasMatch(raw)) return null;
    final value = parseVndInput(raw.trim());
    return validQuickTotal(value) ? value : null;
  }

  String? _editedTotal;
  String get quickTotalText =>
      _editedTotal ?? source.printedTotalVnd?.toString() ?? '';

  void editQuickTotal(String value) {
    if (_disposed || ambiguousCurrency || value == _editedTotal) return;
    _editedTotal = value;
    notifyListeners();
  }

  int? get quickTotalVnd => parseQuickTotalVnd(quickTotalText);

  bool get canQuickTotal =>
      !_disposed && !ambiguousCurrency && quickTotalVnd != null;

  BillItemInput? validatedItem(
    ParsedReceiptItem i, {
    Set<String>? allowedParticipantIds,
  }) =>
      _validatedItemAt(
        _items.indexOf(i),
        i,
        allowedParticipantIds: allowedParticipantIds,
      );

  BillItemInput? _validatedItemAt(
    int idx,
    ParsedReceiptItem i, {
    Set<String>? allowedParticipantIds,
  }) {
    try {
      // Require a manual edit or removal of suspect original lines. Edited
      // items retain rawLine for provenance but are new objects.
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
      var beneficiaryIds = const <String>[];
      if (idx >= 0 &&
          idx < _beneficiaryIds.length &&
          _preferredScope != null &&
          _preferredScope != 'PERSONAL' &&
          _beneficiaryIds[idx].isNotEmpty) {
        final chosen = _beneficiaryIds[idx];
        if (allowedParticipantIds == null ||
            chosen.every(allowedParticipantIds.contains)) {
          beneficiaryIds = chosen;
        }
      }
      return BillItemInput(
          name: i.name!,
          unit: i.unit,
          unitPriceVnd: i.unitPriceVnd!,
          quantity: ExactQuantity.parse(i.quantity!),
          categoryCode: ItemCategory.fromJson(i.suggestedCategoryCode),
          beneficiaryIds: beneficiaryIds);
    } catch (_) {
      return null;
    }
  }

  bool get canApply =>
      _items.isNotEmpty &&
      checkedTotal != null &&
      Iterable.generate(_items.length)
          .every((idx) => _validatedItemAt(idx, _items[idx]) != null);

  List<BillItemInput> toDraftItems({Set<String>? allowedParticipantIds}) {
    if (!canApply) throw StateError('Cần kiểm tra các dòng OCR');
    return [
      for (var idx = 0; idx < _items.length; idx++)
        _validatedItemAt(
          idx,
          _items[idx],
          allowedParticipantIds: allowedParticipantIds,
        )!,
    ];
  }

  OcrApplyPayload toApplyPayload({Set<String>? allowedParticipantIds}) =>
      OcrApplyPayload(
        items: toDraftItems(allowedParticipantIds: allowedParticipantIds),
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
    if (_disposed || ambiguousCurrency || total == null) {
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
    final beneficiaries = _beneficiaryIds.removeAt(index);
    final nextItems = List.of(_items);
    final item = nextItems.removeAt(index);
    _items = nextItems;
    notifyListeners();
    return (
      index: index,
      item: item,
      original: original,
      currencyVerified: verified,
      beneficiaryIds: beneficiaries,
      accessRevision: _accessRevision,
      scope: _preferredScope,
      groupId: _preferredGroupId,
    );
  }

  void restore(RemovedOcrLine removed) {
    if (_disposed) return;
    final insertAt = removed.index.clamp(0, _items.length);
    _originals.insert(insertAt, removed.original);
    _currencyVerified.insert(insertAt, removed.currencyVerified);
    final sameScope = _preferredScope != null &&
        _preferredScope != 'PERSONAL' &&
        removed.accessRevision >= _scopeRevision &&
        removed.beneficiaryIds
            .every((id) => (_revokedAt[id] ?? 0) <= removed.accessRevision) &&
        removed.scope == _preferredScope &&
        removed.groupId == _preferredGroupId;
    _beneficiaryIds.insert(
      insertAt,
      sameScope ? removed.beneficiaryIds : const <String>[],
    );
    _items = List.of(_items)..insert(insertAt, removed.item);
    notifyListeners();
  }
}
