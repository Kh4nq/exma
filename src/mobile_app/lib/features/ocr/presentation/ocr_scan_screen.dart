import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../../smart_ai/image/correcting_receipt_image_picker.dart';
import '../application/ocr_providers.dart';
import '../application/ocr_review_controller.dart';
import '../data/mock_ocr_service.dart';
import '../data/receipt_image_picker.dart';
import '../domain/ocr_contracts.dart';
import 'ocr_review_screen.dart';

class OcrScanScreen extends ConsumerStatefulWidget {
  const OcrScanScreen({super.key});
  @override
  ConsumerState<OcrScanScreen> createState() => _OcrScanScreenState();
}

class _OcrScanScreenState extends ConsumerState<OcrScanScreen> {
  bool busy = false;
  String? error;
  OcrReviewController? review;
  CorrectingReceiptImagePicker? _selectionPicker;
  ReceiptImageSelection? _selection;
  bool _applied = false;

  Future<void> _releaseSelection() async {
    final selection = _selection;
    final picker = _selectionPicker;
    _selection = null;
    _selectionPicker = null;
    if (selection != null && picker != null) {
      await picker.discard(selection, keepOriginal: _applied);
    }
  }

  Future<void> retake() async {
    review?.dispose();
    setState(() {
      review = null;
      error = null;
      busy = true;
    });
    await _releaseSelection();
    if (mounted) setState(() => busy = false);
  }

  @override
  void dispose() {
    unawaited(_releaseSelection());
    review?.dispose();
    super.dispose();
  }

  void cancel() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/bills/new');
    }
  }

  String message(OcrErrorCode? code) => switch (code) {
        OcrErrorCode.permissionDenied =>
          'Chưa có quyền camera hoặc thư viện. Bạn có thể cấp quyền hoặc chuyển sang nhập tay.',
        OcrErrorCode.imageUnreadable =>
          'Ảnh không đọc được. Chọn ảnh khác hoặc chuyển sang nhập tay.',
        OcrErrorCode.noTextDetected =>
          'Không tìm thấy văn bản trên ảnh. Chọn ảnh khác hoặc chuyển sang nhập tay.',
        OcrErrorCode.engineUnavailable =>
          'Chưa thể mở công cụ quét. Bạn có thể chuyển sang nhập tay.',
        _ => 'Không xử lý được ảnh. Thử lại hoặc chuyển sang nhập tay.',
      };

  Future<void> scan({ImageSource? source}) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    // Capture paired dependencies before awaiting native picker UI.
    final picker = ref.read(receiptImagePickerProvider),
        engine = ref.read(ocrEngineProvider),
        parser = ref.read(receiptParserProvider);
    try {
      final path =
          source == null ? 'mock://hd05' : await picker.pickImage(source);
      if (picker is CorrectingReceiptImagePicker) {
        _selectionPicker = picker;
        _selection = picker.lastSelection;
      }
      if (!mounted || path == null) return;
      final raw = await engine.recognizeImage(path);
      if (!mounted) return;
      if (!raw.success) {
        setState(() => error = message(raw.errorCode));
        return;
      }
      final result = parser.parse(raw);
      if (result.status == OcrParseStatus.failedNoItems ||
          result.items.isEmpty) {
        setState(() => error = 'Không xác định được dòng hàng để rà soát. '
            'Hãy chụp rõ một hóa đơn hoặc chuyển sang nhập tay.');
        return;
      }
      setState(() {
        review?.dispose();
        review = OcrReviewController(
          result,
          imagePath: source == null ? null : (_selection?.originalPath ?? path),
        );
      });
    } on PlatformException catch (e) {
      if (mounted) {
        setState(
          () => error = message(
            e.code.toLowerCase().contains('access') ||
                    e.code.toLowerCase().contains('denied')
                ? OcrErrorCode.permissionDenied
                : OcrErrorCode.imageUnreadable,
          ),
        );
      }
    } on MissingPluginException catch (_) {
      if (mounted) {
        setState(() => error = message(OcrErrorCode.engineUnavailable));
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = message(OcrErrorCode.imageUnreadable));
      }
    } finally {
      if (!mounted || review == null) await _releaseSelection();
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (review != null) {
      return OcrReviewScreen(
        controller: review!,
        onCancel: cancel,
        onRetake: retake,
        onApply: () => _applied = true,
      );
    }
    final mock = ref.watch(isMockOcrProvider);
    return BillPage(
      title: 'Quét hóa đơn',
      actions: [TextButton(onPressed: cancel, child: const Text('Hủy OCR'))],
      children: [
        billCard(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(
                child: ExmaBadgeIcon(
                  Icons.document_scanner_outlined,
                  size: 68,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Đưa hóa đơn vào khung hình',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              const Text(
                'Chụp rõ toàn bộ dòng hàng và tổng tiền. Bạn sẽ kiểm tra kết quả trước khi đưa vào nháp.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        if (mock) ...[
          const SizedBox(height: 4),
          ExmaCalloutCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Bản thử OCR dùng dữ liệu mẫu HD05; chưa nhận dạng ảnh thật.',
                ),
                const SizedBox(height: 8),
                ExmaFieldCard(
                  child: DropdownButtonFormField<MockOcrScenario>(
                    initialValue: ref.read(mockOcrScenarioProvider),
                    isExpanded: true,
                    decoration:
                        exmaEmbeddedDecoration(labelText: 'Kịch bản mẫu'),
                    items: [
                      for (final s in MockOcrScenario.values)
                        DropdownMenuItem(
                          value: s,
                          child: Text(
                            const [
                              'Ảnh chuẩn 360.000 đ',
                              'Lệch tổng 30.000 đ',
                              'Thiếu giá / số lượng',
                              'Không có văn bản',
                              'Lỗi quyền camera',
                              'Ảnh hỏng',
                            ][s.index],
                          ),
                        ),
                    ],
                    onChanged: busy
                        ? null
                        : (s) =>
                            ref.read(mockOcrScenarioProvider.notifier).state =
                                s!,
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: busy ? null : () => scan(),
                    child: const Text('Dùng ảnh mẫu'),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (busy)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator()),
          ),
        if (error != null)
          ExmaCalloutCard(
            backgroundColor: ExmaColors.dangerBg,
            borderColor: const Color(0xFFF3C8C2),
            child: Text(
              error!,
              style: const TextStyle(
                color: ExmaColors.dangerInk,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: busy ? null : () => scan(source: ImageSource.camera),
          icon: const Icon(Icons.camera_alt_outlined),
          label: const Text('Chụp ảnh'),
        ),
        const SizedBox(height: 10),
        ExmaSecondaryPillButton(
          onPressed: busy ? null : () => scan(source: ImageSource.gallery),
          icon: const Icon(Icons.photo_library_outlined),
          child: const Text('Chọn từ thư viện'),
        ),
      ],
      bottom: TextButton(
        onPressed: cancel,
        child: const Text('Chuyển sang nhập tay'),
      ),
    );
  }
}
