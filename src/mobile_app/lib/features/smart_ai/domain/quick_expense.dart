/// Domain contract for AI12 natural Vietnamese quick expense parsing.
///
/// The parser runs offline on-device and produces [QuickExpenseParseResult]
/// solely to pre-fill `QuickSplitScreen` form fields. Consumers must never
/// auto-confirm a bill or overwrite user-edited fields without explicit review.
abstract final class QuickExpenseSplitHint {
  static const String equal = 'EQUAL';
  static const String payerLendsAll = 'PAYER_LENDS_ALL';
  static const String custom = 'CUSTOM';
}

enum QuickExpenseIntent {
  unknown,
  personalExpense,
  splitExpense,
  lendOrBorrow,
  customSplit,
  ambiguous,
}

abstract final class QuickExpenseAmbiguity {
  static const String inputTruncated = 'INPUT_TRUNCATED';
  static const String participantCountMismatch = 'PARTICIPANT_COUNT_MISMATCH';
  static const String emptyInput = 'EMPTY_INPUT';
  static const String missingAmount = 'MISSING_AMOUNT';
  static const String invalidAmount = 'INVALID_AMOUNT';
  static const String amountOutOfRange = 'AMOUNT_OUT_OF_RANGE';
  static const String conflictingAmounts = 'CONFLICTING_AMOUNTS';
  static const String ambiguousIntent = 'AMBIGUOUS_INTENT';
  static const String ambiguousPersonMatch = 'AMBIGUOUS_PERSON_MATCH';
  static const String ambiguousGroupMatch = 'AMBIGUOUS_GROUP_MATCH';
  static const String missingDescription = 'MISSING_DESCRIPTION';
}

class QuickExpenseItem {
  final String name;
  final int lineTotalVnd;
  final int quantity;
  final int? unitPriceVnd;
  final String categoryCode;
  final List<String> participantNameHints;

  const QuickExpenseItem({
    required this.name,
    required this.lineTotalVnd,
    this.quantity = 1,
    this.unitPriceVnd,
    this.categoryCode = 'UNCATEGORIZED',
    this.participantNameHints = const [],
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is QuickExpenseItem &&
        other.name == name &&
        other.lineTotalVnd == lineTotalVnd &&
        other.quantity == quantity &&
        other.unitPriceVnd == unitPriceVnd &&
        other.categoryCode == categoryCode &&
        _stringListEquals(other.participantNameHints, participantNameHints);
  }

  @override
  int get hashCode => Object.hash(
        name,
        lineTotalVnd,
        quantity,
        unitPriceVnd,
        categoryCode,
        Object.hashAll(participantNameHints),
      );

  @override
  String toString() =>
      'QuickExpenseItem(name: $name, lineTotalVnd: $lineTotalVnd, '
      'quantity: $quantity, unitPriceVnd: $unitPriceVnd, '
      'categoryCode: $categoryCode, '
      'participantNameHints: $participantNameHints)';
}

/// Structured output returned by [QuickExpenseParser.parse] to pre-fill
/// `QuickSplitScreen`. Never auto-confirms a bill.
///
/// [participantNameHints] contains explicitly mentioned participant names.
/// When [includeCurrentUserInParticipants] is `true`, the current user is
/// also part of the split implicitly (e.g., "Phở 120k chia đôi Mai" or
/// "Lẩu 480k chia Bình Chi").
class QuickExpenseParseResult {
  final String? title;
  final int? totalAmountVnd;
  final String? payerNameHint;
  final List<String> participantNameHints;
  final String? groupNameHint;
  final String? splitHint;
  final String categoryCode;
  final List<QuickExpenseItem> items;
  final double confidence;

  final QuickExpenseIntent intent;
  final bool payerIsCurrentUser;
  final bool includeCurrentUserInParticipants;
  final List<String> ambiguityReasons;

  const QuickExpenseParseResult({
    this.title,
    this.totalAmountVnd,
    this.payerNameHint,
    this.participantNameHints = const [],
    this.groupNameHint,
    this.splitHint,
    this.categoryCode = 'UNCATEGORIZED',
    this.items = const [],
    this.confidence = 0.0,
    this.intent = QuickExpenseIntent.unknown,
    this.payerIsCurrentUser = false,
    this.includeCurrentUserInParticipants = false,
    this.ambiguityReasons = const [],
  });

  bool get isAmbiguous => ambiguityReasons.isNotEmpty;

  /// A positive total alone may be partial or refer to an unsupported intent.
  /// FE14 must review [ambiguityReasons] regardless of [confidence], resolve
  /// name hints and confirm the split before saving, even when this is true.
  bool get hasSufficientFinancialData =>
      !isAmbiguous &&
      intent != QuickExpenseIntent.unknown &&
      intent != QuickExpenseIntent.ambiguous &&
      totalAmountVnd != null &&
      totalAmountVnd! > 0;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is QuickExpenseParseResult &&
        other.title == title &&
        other.totalAmountVnd == totalAmountVnd &&
        other.payerNameHint == payerNameHint &&
        _stringListEquals(other.participantNameHints, participantNameHints) &&
        other.groupNameHint == groupNameHint &&
        other.splitHint == splitHint &&
        other.categoryCode == categoryCode &&
        _itemListEquals(other.items, items) &&
        other.confidence == confidence &&
        other.intent == intent &&
        other.payerIsCurrentUser == payerIsCurrentUser &&
        other.includeCurrentUserInParticipants ==
            includeCurrentUserInParticipants &&
        _stringListEquals(other.ambiguityReasons, ambiguityReasons);
  }

  @override
  int get hashCode => Object.hash(
        title,
        totalAmountVnd,
        payerNameHint,
        Object.hashAll(participantNameHints),
        groupNameHint,
        splitHint,
        categoryCode,
        Object.hashAll(items),
        confidence,
        intent,
        payerIsCurrentUser,
        includeCurrentUserInParticipants,
        Object.hashAll(ambiguityReasons),
      );

  @override
  String toString() =>
      'QuickExpenseParseResult(title: $title, totalAmountVnd: $totalAmountVnd, '
      'payerNameHint: $payerNameHint, '
      'participantNameHints: $participantNameHints, '
      'groupNameHint: $groupNameHint, splitHint: $splitHint, '
      'categoryCode: $categoryCode, items: $items, confidence: $confidence, '
      'intent: $intent, payerIsCurrentUser: $payerIsCurrentUser, '
      'includeCurrentUserInParticipants: $includeCurrentUserInParticipants, '
      'ambiguityReasons: $ambiguityReasons)';
}

abstract class QuickExpenseParser {
  QuickExpenseParseResult parse(
    String input, {
    List<String> knownPeople = const [],
    List<String> knownGroups = const [],
  });
}

bool _stringListEquals(List<String> a, List<String> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _itemListEquals(List<QuickExpenseItem> a, List<QuickExpenseItem> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
