import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/ocr_contracts.dart';
import '../data/mock_ocr_service.dart';
import '../data/receipt_image_picker.dart';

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
