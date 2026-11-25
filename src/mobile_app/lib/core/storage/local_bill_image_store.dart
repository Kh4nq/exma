/// Local bill image mapping contract isolated by scopeNamespace (HD02 §5).
abstract class LocalBillImageStore {
  Future<void> attachImage({
    required String scopeNamespace,
    required String billId,
    required String localFilePath,
  });

  Future<String?> getImagePath({
    required String scopeNamespace,
    required String billId,
  });

  Future<void> removeImage({
    required String scopeNamespace,
    required String billId,
  });
}
