import 'package:exma_mobile/features/ocr/data/receipt_image_picker.dart';
import 'package:exma_mobile/features/smart_ai/domain/ocr.dart';
import 'package:exma_mobile/features/smart_ai/image/correcting_receipt_image_picker.dart';
import 'package:exma_mobile/features/smart_ai/receipt/ml_kit_ocr_engine.dart';
import 'package:exma_mobile/features/smart_ai/receipt/ocr_geometry.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../features/ocr/ocr_flow_test.dart' show FakePicker;

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = binding.defaultBinaryMessenger;
  final calls = <MethodCall>[];
  dynamic Function(MethodCall) respond = (_) => null;
  setUp(() {
    calls.clear();
    messenger.setMockMethodCallHandler(receiptMlKitChannel, (call) async {
      calls.add(call);
      return respond(call);
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(receiptMlKitChannel, null));

  test('accepted perspective returns a separate JPEG and retains the original',
      () async {
    respond = (call) => call.method == 'retainOriginal'
        ? 'original.png'
        : {
            'corrected': true,
            'path': 'edited.jpg',
            'reason': 'accepted',
          };
    final picker = CorrectingReceiptImagePicker(sourcePicker: FakePicker());
    expect(await picker.pickImage(ImageSource.gallery), 'edited.jpg');
    expect(
        calls.map((call) => call.method), ['retainOriginal', 'correctImage']);
    expect(calls.last.arguments, {'path': 'original.png'});
    expect(picker.lastSelection,
        (originalPath: 'original.png', ocrPath: 'edited.jpg', corrected: true));
  });

  test('ambiguous candidates keep original path and debug evidence', () async {
    respond = (call) => switch (call.method) {
          'retainOriginal' => 'original.jpg',
          'correctImage' => {
              'corrected': false,
              'path': null,
              'reason': 'ambiguous_candidates',
              'overlay_path': 'region.png',
            },
          _ => null,
        };
    final picker = CorrectingReceiptImagePicker(
        sourcePicker: FakePicker(), saveDebugOverlay: true);
    expect(await picker.pickImage(ImageSource.camera), 'original.jpg');
    expect(
        calls.last.arguments, {'path': 'original.jpg', 'debugOverlay': true});
    expect(picker.lastSelection?.corrected, isFalse);
    expect(picker.lastCorrection?['reason'], 'ambiguous_candidates');
    await picker.discard(picker.lastSelection!);
    expect(calls.last.arguments, {
      'paths': ['original.jpg', 'original.jpg', 'region.png']
    });
    expect(picker.lastSelection, isNull);
  });

  test(
      'cancelling acquisition leaves no correction and does not call native code',
      () async {
    final picker =
        CorrectingReceiptImagePicker(sourcePicker: FakePicker(path: null));
    expect(await picker.pickImage(ImageSource.gallery), isNull);
    expect(calls, isEmpty);
    expect(picker.lastCorrection, isNull);
  });

  test('null or stale native decisions still reach OCR via the original',
      () async {
    for (final reply in [
      null,
      'old-channel-response.jpg',
      {'corrected': true, 'path': 'original.jpg'}
    ]) {
      respond =
          (call) => call.method == 'retainOriginal' ? 'original.jpg' : reply;
      final picker = CorrectingReceiptImagePicker(sourcePicker: FakePicker());
      expect(await picker.pickImage(ImageSource.camera), 'original.jpg');
      expect(picker.lastSelection?.corrected, isFalse);
      expect(picker.lastCorrection?['corrected'], isFalse);
    }
  });

  test('image processing error falls back to the retained input', () async {
    respond = (call) {
      if (call.method == 'retainOriginal') return 'original.jpg';
      throw PlatformException(code: 'invalid_image');
    };
    final picker = CorrectingReceiptImagePicker(sourcePicker: FakePicker());
    expect(await picker.pickImage(ImageSource.camera), 'original.jpg');
    expect(picker.lastSelection?.corrected, isFalse);
    expect(picker.lastCorrection?['reason'], 'invalid_image');
  });

  test('applied originals survive cleanup while corrected copies are discarded',
      () async {
    respond = (call) => call.method == 'retainOriginal'
        ? 'original.jpg'
        : {'corrected': true, 'path': 'corrected.jpg'};
    final picker = CorrectingReceiptImagePicker(sourcePicker: FakePicker());
    await picker.pickImage(ImageSource.gallery);
    await picker.discard(picker.lastSelection!, keepOriginal: true);
    expect(calls.last.arguments, {
      'paths': ['corrected.jpg']
    });
    expect(picker.lastSelection, isNull);
  });

  test('missing native registration and empty input fail without mock text',
      () async {
    const engine = MlKitOcrEngine();
    expect((await engine.recognizeImage(' ')).errorCode,
        OcrErrorCode.imageUnreadable);
    expect(calls, isEmpty);
    messenger.setMockMethodCallHandler(receiptMlKitChannel, null);
    final raw = await engine.recognizeImage('local.jpg');
    expect(raw.errorCode, OcrErrorCode.engineUnavailable);
    expect(raw.lines, isEmpty);
    expect(raw.success, isFalse);
  });

  test('native Latin output and failures map to HD05', () async {
    const engine = MlKitOcrEngine();
    respond = (_) => {
          'text': 'Cơm\nPhở',
          'lines': ['Cơm', 'Phở']
        };
    final ok = await engine.recognizeImage('edited.jpg');
    expect(calls.single.method, 'recognizeLatin');
    expect(ok.success, isTrue);
    expect(ok.fullText, 'Cơm\nPhở');
    expect(ok.lines, ['Cơm', 'Phở']);
    expect(ok.elapsedMs, greaterThanOrEqualTo(0));
    respond = (_) => {'text': '', 'lines': []};
    expect((await engine.recognizeImage('blank.jpg')).errorCode,
        OcrErrorCode.noTextDetected);
    for (final (nativeCode, code) in [
      ('permission_denied', OcrErrorCode.permissionDenied),
      ('invalid_image', OcrErrorCode.imageUnreadable),
      ('engine_unavailable', OcrErrorCode.engineUnavailable),
      ('unexpected', OcrErrorCode.unknown),
    ]) {
      respond = (_) => throw PlatformException(code: nativeCode);
      expect((await engine.recognizeImage('edited.jpg')).errorCode, code);
    }
  });

  test('retains the ML Kit tree, bitmap size, corners and SDK confidence',
      () async {
    const engine = MlKitOcrEngine();
    final region = {
      'text': 'Phở',
      'box': [5, 9, 29, 21],
      'corners': [
        [5, 9],
        [29, 9],
        [29, 21],
        [5, 21]
      ]
    };
    respond = (_) => {
          'text': 'Phở\n2',
          'lines': ['Phở', '2'],
          'layout': {
            'width': 120,
            'height': 200,
            'blocks': [
              {
                ...region,
                'lines': [
                  {
                    ...region,
                    'confidence': .91,
                    'elements': [region]
                  },
                ]
              },
            ]
          },
        };
    final raw =
        await engine.recognizeImage('edited.jpg') as PositionedOcrResult;
    expect(raw.fullText, 'Phở\n2');
    expect(raw.lines, ['Phở', '2']);
    expect((raw.geometry.width, raw.geometry.height), (120, 200));
    final block = raw.geometry.blocks.single;
    expect(block.confidence, isNull);
    expect(block.children.single.confidence, .91);
    expect(
        block.children.single.children.single.corners.first, (x: 5.0, y: 9.0));
    expect(block.children.single.children.single.box?.right, 29);
    respond = (_) => {
          'text': 'Phở',
          'lines': ['Phở'],
          'layout': {'width': -1}
        };
    expect(await engine.recognizeImage('edited.jpg'),
        isNot(isA<PositionedOcrResult>()));
  });
}
