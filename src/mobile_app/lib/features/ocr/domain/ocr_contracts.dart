enum OcrErrorCode {
  permissionDenied,
  imageUnreadable,
  noTextDetected,
  engineUnavailable,
  unknown,
}

enum OcrParseStatus {
  readyForReview,
  partialReviewRequired,
  failedNoItems,
}

enum ReviewReason {
  missingName,
  missingQuantity,
  missingUnitPrice,
  nonIntegerLineTotal,
  priceLowConfidence,
  totalMismatch,
}

class OcrRawResult {
  final bool success;
  final String fullText;
  final List<String> lines;
  final int elapsedMs;
  final OcrErrorCode? errorCode;
  final String? errorMessage;

  const OcrRawResult({
    required this.success,
    required this.fullText,
    required this.lines,
    required this.elapsedMs,
    this.errorCode,
    this.errorMessage,
  });
}

class ParsedReceiptItem {
  final String? name;
  final String unit; // Mặc định "phần"
  final String? quantity; // Chuỗi thập phân; null nếu thiếu (CẤM điền "0")
  final int? unitPriceVnd; // VND nguyên; null nếu thiếu (CẤM điền 0)
  final int? lineTotalVnd; // VND nguyên; null nếu chưa tính được
  final String suggestedCategoryCode; // Enum CategoryCode trong HD01
  final bool needsReview;
  final List<ReviewReason> reviewReasons;
  final String rawLine;

  const ParsedReceiptItem({
    required this.name,
    required this.unit,
    required this.quantity,
    required this.unitPriceVnd,
    required this.lineTotalVnd,
    required this.suggestedCategoryCode,
    required this.needsReview,
    required this.reviewReasons,
    required this.rawLine,
  });
}

class OcrParseResult {
  final String schemaVersion; // "1.0.0"
  final OcrParseStatus status;
  final String? merchantGuess;
  final String? purchaseDateGuess; // YYYY-MM-DD
  final int? printedTotalVnd;
  final int computedTotalVnd;
  final int? discrepancyVnd;
  final List<ParsedReceiptItem> items;

  const OcrParseResult({
    required this.schemaVersion,
    required this.status,
    this.merchantGuess,
    this.purchaseDateGuess,
    this.printedTotalVnd,
    required this.computedTotalVnd,
    this.discrepancyVnd,
    required this.items,
  });
}

abstract class OcrEngine {
  Future<OcrRawResult> recognizeImage(String localFilePath);
}

abstract class ReceiptParser {
  OcrParseResult parse(OcrRawResult raw);
}
