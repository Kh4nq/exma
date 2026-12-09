import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import '../../bills/application/bill_providers.dart';
import '../data/receipt_image_memory_store.dart';
import '../domain/ocr_contracts.dart';
import '../data/mock_ocr_service.dart';
import '../data/receipt_image_picker.dart';

// Kept alive after leaving the scanner so logout/account changes clear previews.
final receiptImageMemorySessionProvider = Provider<void>((ref) {
  ref.listen(billSessionProvider, (_, session) {
    ReceiptImageMemoryStore.activateSession(
        '${session.mode.name}:${session.userId}');
  }, fireImmediately: true);
  ref.onDispose(ReceiptImageMemoryStore.clear);
});

final mockOcrScenarioProvider =
    StateProvider<MockOcrScenario>((ref) => MockOcrScenario.clear);
final mockOcrServiceProvider = Provider(
    (ref) => MockOcrService(scenario: ref.watch(mockOcrScenarioProvider)));
final ocrEngineProvider =
    Provider<OcrEngine>((ref) => ref.watch(mockOcrServiceProvider));
final receiptParserProvider =
    Provider<ReceiptParser>((ref) => ref.watch(mockOcrServiceProvider));
final receiptImagePickerProvider =
    Provider<ReceiptImagePicker>((ref) => DeviceReceiptImagePicker());
final isMockOcrProvider = Provider<bool>((ref) => true);
final receiptPhotoOcrSupportedProvider = Provider<bool>((ref) =>
    ref.watch(isMockOcrProvider) ||
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android);
