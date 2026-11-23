class DataEnvelope<T> {
  final T data;
  final bool isFromStaleCache;
  final DateTime? fetchedAt;
  const DataEnvelope({
    required this.data,
    this.isFromStaleCache = false,
    this.fetchedAt,
  });
}
