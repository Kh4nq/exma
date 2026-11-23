class ApiResponse<T> {
  final T data;
  final String requestId;
  final DateTime serverTime;
  const ApiResponse({
    required this.data,
    required this.requestId,
    required this.serverTime,
  });
  factory ApiResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) decode,
  ) {
    final meta = json['meta'] as Map<String, dynamic>;
    return ApiResponse(
      data: decode(json['data'] as Map<String, dynamic>),
      requestId: meta['request_id'] as String,
      serverTime: DateTime.parse(meta['server_time'] as String),
    );
  }
  Map<String, dynamic> toJson(Object? Function(T) encode) => {
        'data': encode(data),
        'meta': {
          'request_id': requestId,
          'server_time': serverTime.toUtc().toIso8601String().replaceFirst(
                '.000Z',
                'Z',
              ),
        },
      };
}
