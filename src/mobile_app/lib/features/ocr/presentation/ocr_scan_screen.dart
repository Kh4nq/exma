import 'dart:async';

import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../../groups/application/group_providers.dart' show groupsListProvider;
import '../../smart_ai/image/correcting_receipt_image_picker.dart';
import '../../smart_ai/receipt/vietnamese_receipt_parser.dart';
import '../application/ocr_providers.dart';
import '../application/ocr_batch_controller.dart';
import 'ocr_batch_screen.dart';
import '../application/ocr_review_controller.dart';
import '../data/receipt_image_picker.dart';
import '../data/receipt_image_memory_store.dart';
import '../../smart_ai/corrections/correction_memory.dart';
import '../domain/ocr_contracts.dart';
import '../domain/receipt_currency.dart';
import 'ocr_review_screen.dart';
import 'receipt_image_screen.dart';

class OcrScanScreen extends ConsumerStatefulWidget {
  const OcrScanScreen({
    super.key,
    this.memoryScope,
    this.allowBatch = false,
    this.allowQuickTotal = false,
  });
  final CorrectionScope? memoryScope;
  final bool allowBatch;

  /// Only callers that can consume a total-only result may opt in.
  final bool allowQuickTotal;
  @override
  ConsumerState<OcrScanScreen> createState() => _OcrScanScreenState();
}

class _OcrScanScreenState extends ConsumerState<OcrScanScreen> {
  final _pasteCtrl = TextEditingController();
  bool busy = false;
  bool _showPasteBox = false;
  String? error;
  String? _lastPickedPath;
  OcrReviewController? review;
  CorrectingReceiptImagePicker? _selectionPicker;
  ReceiptImageSelection? _selection;
  bool _applied = false;

  ({String? scope, String? groupId}) _initialScopeFromMemoryScope() {
    final session = ref.read(billSessionProvider);
    final memory = widget.memoryScope;
    if (memory == null || memory.namespace != session.scopeNamespace) {
      return (scope: 'PERSONAL', groupId: null);
    }
    final ctx = memory.context.trim();
    if (ctx == 'PERSONAL' || ctx == 'DIRECT') {
      return (scope: ctx, groupId: null);
    }
    if (session.isAuthenticated &&
        !session.sessionExpired &&
        ctx.startsWith('GROUP:')) {
      final groupId = ctx.substring('GROUP:'.length).trim();
      return (scope: 'GROUP', groupId: groupId.isEmpty ? null : groupId);
    }
    return (scope: 'PERSONAL', groupId: null);
  }

  List<BillParticipant> _directParticipantsForSession(
    SessionState session,
    List<BillParticipant> raw,
  ) {
    final selfId = session.userId ?? (session.isGuest ? 'guest_0001' : null);
    if (selfId == null || selfId.trim().isEmpty) return raw;
    if (raw.any((p) => p.id == selfId)) return raw;
    final selfName = (session.displayName ?? '').trim().isNotEmpty
        ? session.displayName!.trim()
        : 'Bạn';
    return [BillParticipant(selfId, selfName), ...raw];
  }

  List<String>? _batchPaths;

  bool get _canBatch =>
      widget.allowBatch &&
      widget.memoryScope != null &&
      widget.memoryScope ==
          correctionScope(ref.read(billSessionProvider), 'PERSONAL', null) &&
      _lastPickedPath == null &&
      _pasteCtrl.text.trim().isEmpty &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      ref.read(receiptPhotoOcrSupportedProvider) &&
      !ref.read(isMockOcrProvider);

  Future<void> _pickBatch() async {
    if (busy || !_canBatch) return;
    final generation = ReceiptImageMemoryStore.generation;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final paths = await ref.read(pickBatchProvider)();
      if (!mounted ||
          generation != ReceiptImageMemoryStore.generation ||
          !_canBatch) return;
      final unique = paths.where((p) => p.trim().isNotEmpty).toSet().toList();
      if (unique.length > OcrBatchController.limit) {
        error = 'Chọn tối đa ${OcrBatchController.limit} ảnh mỗi lượt.';
      } else if (unique.isNotEmpty) {
        _batchPaths = unique;
      }
    } catch (_) {
      if (mounted && generation == ReceiptImageMemoryStore.generation) {
        error = 'Không mở được danh sách ảnh. Vui lòng thử lại.';
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _releaseSelection() async {
    final selection = _selection;
    final picker = _selectionPicker;
    _selection = null;
    _selectionPicker = null;
    final path = _lastPickedPath;
    _lastPickedPath = null;
    if (!_applied && path != null) {
      ReceiptImageMemoryStore.releasePickedBytes(path);
    }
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
    try {
      await _releaseSelection();
    } catch (_) {
      // Best-effort cleanup before returning to picker options.
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    _pasteCtrl.dispose();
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
    final useMockSample = source == null && !ref.read(isMockOcrProvider);
    final picker = ref.read(receiptImagePickerProvider),
        engine = useMockSample
            ? ref.read(mockOcrServiceProvider)
            : ref.read(ocrEngineProvider),
        parser = useMockSample
            ? ref.read(mockOcrServiceProvider)
            : ref.read(receiptParserProvider);
    final generation = ReceiptImageMemoryStore.generation;
    try {
      final prevSelection = _selection;
      final prevPicker = _selectionPicker;
      final prevPath = _lastPickedPath;
      final path =
          source == null ? 'mock://hd05' : await picker.pickImage(source);
      if (path == null) {
        return;
      }
      if (!_applied && prevPath != null && prevPath != path) {
        ReceiptImageMemoryStore.releasePickedBytes(prevPath);
      }
      if (prevSelection != null && prevPicker != null) {
        await prevPicker.discard(prevSelection, keepOriginal: _applied);
      }
      _selection = null;
      _selectionPicker = null;
      _lastPickedPath = null;
      _applied = false;
      if (picker is CorrectingReceiptImagePicker) {
        _selectionPicker = picker;
        _selection = picker.lastSelection;
      }
      if (source != null) {
        _lastPickedPath = _selection?.originalPath ?? path;
      }
      if (!mounted || generation != ReceiptImageMemoryStore.generation) return;
      if (source != null && !ref.read(receiptPhotoOcrSupportedProvider)) {
        setState(() => _showPasteBox = true);
        return;
      }
      final raw = await engine.recognizeImage(path);
      if (!mounted || generation != ReceiptImageMemoryStore.generation) return;
      if (!raw.success) {
        if (raw.errorCode == OcrErrorCode.imageUnreadable) {
          _lastPickedPath = null;
        }
        setState(() {
          error = message(raw.errorCode);
          if (raw.errorCode == OcrErrorCode.engineUnavailable &&
              _lastPickedPath != null) {
            _showPasteBox = true;
          }
        });
        return;
      }
      final currency = receiptCurrency(raw.fullText);
      if (currency == ReceiptCurrency.foreign) {
        setState(() => error = foreignReceiptWarning);
        return;
      }
      final result = parser.parse(raw);
      _openReview(result, currency,
          emptyMessage: 'Không xác định được dòng hàng để rà soát. '
              'Hãy chụp rõ một hóa đơn hoặc chuyển sang nhập tay.');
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
      if (!mounted || generation != ReceiptImageMemoryStore.generation) {
        try {
          await _releaseSelection();
        } catch (_) {}
      }
      if (mounted) setState(() => busy = false);
    }
  }

  void _parsePastedText() {
    final text = _pasteCtrl.text.trim();
    if (text.isEmpty) {
      setState(
        () => error = 'Hãy dán nội dung hóa đơn trước khi tách dòng tự động.',
      );
      return;
    }
    final currency = receiptCurrency(text);
    if (currency == ReceiptCurrency.foreign) {
      setState(() => error = foreignReceiptWarning);
      return;
    }
    final rawLines = [
      for (final line in text.split('\n'))
        if (line.trim().isNotEmpty) line.trim(),
    ];
    final raw = OcrRawResult(
      success: true,
      fullText: text,
      lines: rawLines,
      elapsedMs: 1,
    );
    final parser = LayoutReceiptParser(
      classifier: ref.read(categoryClassifierProvider),
    );
    _openReview(parser.parse(raw), currency,
        emptyMessage: 'Chưa nhận diện được dòng món nào từ văn bản này. '
            'Bạn có thể ghi theo dạng "Tên món 2 x 30000 60000" hoặc chuyển sang nhập tay.');
  }

  void _openReview(OcrParseResult result, ReceiptCurrency currency,
      {required String emptyMessage}) {
    // failedNoItems describes row extraction, not the printed total.
    final hasRows = result.status != OcrParseStatus.failedNoItems &&
        result.items.isNotEmpty;
    final totalOnly = result.items.isEmpty &&
        currency == ReceiptCurrency.unmarked &&
        OcrReviewController.validQuickTotal(result.printedTotalVnd);
    if (!hasRows && !totalOnly) {
      setState(() => error = emptyMessage);
      return;
    }
    final initialScope = _initialScopeFromMemoryScope();
    setState(() {
      error = null;
      review?.dispose();
      review = OcrReviewController(
        result,
        ambiguousCurrency: currency == ReceiptCurrency.ambiguous,
        imagePath: _lastPickedPath,
        initialScope: initialScope.scope,
        initialGroupId: initialScope.groupId,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(receiptImageMemorySessionProvider);
    ref.listen(billSessionProvider, (previous, next) {
      if (previous?.mode == next.mode &&
          previous?.userId == next.userId &&
          previous?.sessionExpired == next.sessionExpired) return;
      final route = ModalRoute.of(context);
      setState(() {
        _batchPaths = null;
        _pasteCtrl.clear();
        error = null;
      });
      unawaited(retake());
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && route != null && route.isActive && !route.isCurrent) {
          Navigator.of(context).popUntil((r) => r == route || r.isFirst);
        }
      });
    });
    if (_batchPaths != null) {
      return OcrBatchScreen(
          paths: _batchPaths!,
          onClose: () => setState(() => _batchPaths = null));
    }
    if (review != null) {
      final session = ref.watch(billSessionProvider);
      final activeSession = !session.sessionExpired &&
          ((session.isAuthenticated &&
                  (session.userId ?? '').trim().isNotEmpty) ||
              session.isGuest);
      // The editor normally owns these subscriptions. Opening OCR directly
      // must not initialize network-backed group or vault providers.
      final container = ProviderScope.containerOf(context, listen: false);
      // valueOrNull in the bill providers can retain a previous account's
      // data during dependency reloads and after a failed refresh.
      final groupSnapshot = container.exists(groupsListProvider)
          ? ref.watch(groupsListProvider)
          : null;
      final groupsCurrent = groupSnapshot == null ||
          (!groupSnapshot.isLoading && !groupSnapshot.hasError &&
              groupSnapshot.asData != null);
      final groups = <BillGroup>[
        if (session.isAuthenticated &&
            !session.sessionExpired &&
            (session.userId ?? '').trim().isNotEmpty &&
            groupsCurrent &&
            container.exists(billGroupsProvider))
          for (final group in ref.watch(billGroupsProvider))
            if (group.id.trim().isNotEmpty &&
                group.members.any((member) => member.id == session.userId))
              group,
      ];
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) {
            retake();
          }
        },
        child: ListenableBuilder(
          listenable: review!,
          builder: (context, _) => Consumer(
            builder: (context, innerRef, _) {
              final billSnapshot = container.exists(unfilteredBillListProvider)
                  ? innerRef.watch(unfilteredBillListProvider)
                  : null;
              final billsCurrent = billSnapshot == null ||
                  (!billSnapshot.isLoading && !billSnapshot.hasError &&
                      billSnapshot.asData != null);
              final useKnownParticipants = session.isGuest ||
                  (groupsCurrent &&
                      container.exists(billParticipantsProvider) &&
                      billsCurrent);
              final directParticipants =
                  activeSession && review!.preferredScope == 'DIRECT'
                      ? _directParticipantsForSession(
                          session,
                          useKnownParticipants
                              ? innerRef.watch(billParticipantsProvider)
                              : innerRef.watch(addedParticipantsProvider),
                        )
                      : const <BillParticipant>[];
              return OcrReviewScreen(
                controller: review!,
                allowScopeSelection: true,
                availableGroups: groups,
                availableParticipants: directParticipants,
                beneficiaryAccessPending: activeSession &&
                    (review!.preferredScope == 'GROUP'
                        ? !groupsCurrent
                        : review!.preferredScope == 'DIRECT' &&
                            container.exists(billParticipantsProvider) &&
                            !useKnownParticipants),
                beneficiaryScopeNamespace:
                    activeSession ? session.scopeNamespace : null,
                resolveMemoryScope: (scope, groupId) => scope == null
                    ? null
                    : correctionScope(
                        ref.read(billSessionProvider),
                        scope,
                        groupId,
                      ),
                onCancel: cancel,
                onRetake: retake,
                onApply: () => _applied = true,
                allowQuickTotal: widget.allowQuickTotal && activeSession,
              );
            },
          ),
        ),
      );
    }
    final showSampleAction =
        ref.watch(isMockOcrProvider) || ref.watch(demoModeProvider);
    final photoSupported = ref.watch(receiptPhotoOcrSupportedProvider);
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
                  size: 52,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                photoSupported
                    ? 'Đưa hóa đơn vào khung hình'
                    : 'Nhập nội dung hóa đơn',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text(
                photoSupported
                    ? 'Chụp thẳng mặt hóa đơn, rõ tên món và cột thành tiền. Bạn luôn được kiểm tra lại từng dòng trước khi đưa vào nháp.'
                    : 'OCR ảnh chỉ hỗ trợ Android. Trên Web/Desktop, hãy dán nội dung hoặc nhập tay; chọn ảnh để đối chiếu.',
                textAlign: TextAlign.center,
              ),
              if (showSampleAction) ...[
                const SizedBox(height: 8),
                Center(
                  child: TextButton.icon(
                    onPressed: busy ? null : () => scan(),
                    icon: const Icon(Icons.auto_fix_high_outlined, size: 17),
                    label: const Text('Dùng ảnh mẫu'),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (_lastPickedPath != null && _lastPickedPath!.trim().isNotEmpty) ...[
          const SizedBox(height: 4),
          ExmaCalloutCard(
            accentBar: true,
            child: Row(
              children: [
                const ExmaBadgeIcon(
                  Icons.image_outlined,
                  backgroundColor: Colors.white,
                  size: 36,
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Đã giữ ảnh hóa đơn vừa chọn để đối chiếu.',
                    style: TextStyle(
                      color: ExmaColors.pastelInk,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) =>
                          ReceiptImageScreen(path: _lastPickedPath!),
                    ),
                  ),
                  child: const Text('Xem ảnh'),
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
        if (photoSupported)
          FilledButton.icon(
            onPressed: busy ? null : () => scan(source: ImageSource.camera),
            icon: const Icon(Icons.camera_alt_outlined),
            label: const Text('Chụp ảnh'),
          ),
        const SizedBox(height: 10),
        ExmaSecondaryPillButton(
          onPressed: busy ? null : () => scan(source: ImageSource.gallery),
          icon: const Icon(Icons.photo_library_outlined),
          child: Text(
              photoSupported ? 'Chọn từ thư viện' : 'Chọn ảnh để đối chiếu'),
        ),
        const SizedBox(height: 10),
        if (_canBatch)
          OutlinedButton.icon(
            key: const Key('ocr-batch'),
            onPressed: busy ? null : _pickBatch,
            icon: const Icon(Icons.collections_outlined),
            label: const Text('Chọn nhiều hóa đơn (tối đa 10 ảnh)'),
          ),
        if (photoSupported)
          OutlinedButton.icon(
            key: const Key('ocr-toggle-paste-text'),
            onPressed: busy
                ? null
                : () => setState(() => _showPasteBox = !_showPasteBox),
            icon: const Icon(Icons.article_outlined, size: 18),
            label: Text(
              _showPasteBox
                  ? 'Ẩn khung dán nội dung hóa đơn'
                  : 'Dán nội dung từ hóa đơn điện tử / tin nhắn',
            ),
          ),
        if (_showPasteBox || !photoSupported) ...[
          const SizedBox(height: 8),
          ExmaFieldCard(
            child: TextField(
              key: const Key('ocr-paste-text-field'),
              controller: _pasteCtrl,
              onChanged: (_) => setState(() {}),
              maxLines: 5,
              minLines: 4,
              decoration: exmaEmbeddedDecoration(
                labelText: 'Nội dung hóa đơn',
                hintText:
                    'Ví dụ:\nCà phê sữa 2 x 29000 58000\nBánh mì 1 x 25000 25000\nTổng cộng 83000',
              ),
            ),
          ),
          const SizedBox(height: 6),
          FilledButton.icon(
            key: const Key('ocr-parse-text-submit'),
            onPressed: busy ? null : _parsePastedText,
            icon: const Icon(Icons.playlist_add_check_rounded),
            label: const Text('Tách dòng tự động'),
          ),
        ],
      ],
      bottom: TextButton(
        onPressed: cancel,
        child: const Text('Chuyển sang nhập tay'),
      ),
    );
  }
}
