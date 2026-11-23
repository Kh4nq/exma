class ApiError implements Exception {
  final int? statusCode;
  final String code, message;
  final Map<String, String> fieldErrors;
  final Map<String, dynamic> details;
  final String? requestId;
  const ApiError({
    this.statusCode,
    required this.code,
    required this.message,
    this.fieldErrors = const {},
    this.details = const {},
    this.requestId,
  });
}

class NetworkUncertainException implements Exception {
  final String idempotencyKey, endpoint, message;
  const NetworkUncertainException({
    required this.idempotencyKey,
    required this.endpoint,
    required this.message,
  });
}
