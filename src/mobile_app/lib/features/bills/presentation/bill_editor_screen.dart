import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../../core/session/session_state.dart';
import '../../../shared/currency_format.dart';
import '../../groups/application/group_providers.dart';
import '../../ocr/application/ocr_review_controller.dart';
import '../../ocr/data/receipt_image_memory_store.dart';
import '../../ocr/application/ocr_providers.dart';
import '../../smart_ai/image/correcting_receipt_image_picker.dart';
import '../../ocr/presentation/receipt_image_screen.dart';
import '../../smart_ai/domain/suggestions.dart';
import '../application/bill_refresh.dart';
import '../application/bill_editor_controller.dart';
import '../application/bill_providers.dart';
import '../domain/bill_repository.dart';
import 'bill_item_dialog.dart';
import 'bill_widgets.dart';
import 'pending_draft_exit.dart';
import 'quick_split_screen.dart';

class BillEditorScreen extends ConsumerStatefulWidget {
  final (BillDetail, String)? duplicate;
  final String draftId;
  final String? initialScope;
  final String? initialGroupId;
  final String? initialParticipantId;
  final String? initialParticipantName;
  final bool autoStartOcr;

  const BillEditorScreen({
    super.key,
    this.duplicate,
    this.draftId = 'new',
    this.initialScope,
    this.initialGroupId,
    this.initialParticipantId,
    this.initialParticipantName,
    this.autoStartOcr = false,
  });

  @override
  ConsumerState<BillEditorScreen> createState() => _BillEditorScreenState();
}

class _BillEditorScreenState extends ConsumerState<BillEditorScreen> {
  final form = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _merchantCtrl = TextEditingController();
  final _dateCtrl = TextEditingController();
  final _rateCtrl = TextEditingController();
  final _rateFocusNode = FocusNode();
  bool _guestParticipantsLoaded = false;
  bool _seededInitialQuery = false;
  bool _didAutoStartOcr = false;
  bool _discardDialogOpen = false;
  bool _imageExitDialogOpen = false;
  String? _lastSyncedIsoDate;
  late (AppMode, String?, String, bool) _lastSessionIdentity;
  int _sessionGeneration = 0;

  (AppMode, String?, String, bool) _sessionKeyOf(SessionState s) =>
      (s.mode, s.userId, s.scopeNamespace, s.sessionExpired);

  void _trackSessionTransition(SessionState next) {
    final nextKey = _sessionKeyOf(next);
    if (nextKey != _lastSessionIdentity) {
      _lastSessionIdentity = nextKey;
      _sessionGeneration++;
    }
  }

  AutoDisposeChangeNotifierProvider<BillEditorController> get _editorProvider =>
      widget.duplicate == null
          ? billEditorProvider(widget.draftId)
          : duplicateEditorProvider(widget.duplicate!);

  @override
  void initState() {
    super.initState();
    _lastSessionIdentity = _sessionKeyOf(ref.read(billSessionProvider));
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _merchantCtrl.dispose();
    _dateCtrl.dispose();
    _rateCtrl.dispose();
    _rateFocusNode.dispose();
    super.dispose();
  }

  void _syncControllers(BillEditorController c) {
    if (_titleCtrl.text != c.title) {
      _titleCtrl.text = c.title;
    }
    if (_merchantCtrl.text != c.merchantName) {
      _merchantCtrl.text = c.merchantName;
    }
    if (_lastSyncedIsoDate != c.purchaseDate) {
      _lastSyncedIsoDate = c.purchaseDate;
      final formatted = parseFlexibleDateToIso(c.purchaseDate) != null
          ? formatDateVi(c.purchaseDate)
          : c.purchaseDate;
      if (_dateCtrl.text != formatted) {
        _dateCtrl.text = formatted;
      }
    }
    if (c.currencyCode == 'VND') {
      if (_rateCtrl.text != '1') {
        _rateCtrl.text = '1';
      }
    } else if (!_rateFocusNode.hasFocus &&
        parseVndInput(_rateCtrl.text) != c.exchangeRateToVnd) {
      _rateCtrl.text = c.exchangeRateToVnd.toString();
    }
  }

  void _setQuickDate(BillEditorController c, DateTime target) {
    final yyyy = target.year.toString().padLeft(4, '0');
    final mm = target.month.toString().padLeft(2, '0');
    final dd = target.day.toString().padLeft(2, '0');
    final formatted = '$yyyy-$mm-$dd';
    _lastSyncedIsoDate = formatted;
    _dateCtrl.text = formatDateInputVi(target);
    c.purchaseDate = formatted;
    c.purchaseDateEdited = true;
    c.changed();
  }

  Future<void> _hydrateGuestParticipantsIfNeeded(BillEditorController c) async {
    if (_guestParticipantsLoaded ||
        !c.session.isGuest ||
        ref.read(demoModeProvider)) {
      return;
    }
    _guestParticipantsLoaded = true;
    try {
      final names =
          await ref.read(guestBillRepositoryProvider).listParticipantNames();
      if (!mounted) return;
      final loaded = [
        for (final entry in names.entries)
          if (entry.key != c.ownerId) BillParticipant(entry.key, entry.value),
      ];
      if (loaded.isNotEmpty) {
        ref.read(addedParticipantsProvider.notifier).upsertAll(loaded);
        c.updateParticipants(loaded);
      }
    } catch (_) {
      // Non-fatal in pure mock widget tests without sqflite initialized.
    }
  }

  Future<void> _pickPurchaseDate(BillEditorController c) async {
    final picked = await pickBillDate(context, c.purchaseDate);
    if (picked == null || !mounted) return;
    _setQuickDate(c, picked);
  }

  Future<void> _openOcrScanner(
    BillEditorController c, {
    bool autoTitleIfEmpty = false,
  }) async {
    if (c.currencyCode != 'VND') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'OCR chỉ hỗ trợ hóa đơn VND. Hãy nhập tay đơn giá ngoại tệ.')),
      );
      return;
    }
    final scope = c.memoryScope;
    // Finishing a batch replaces the editor with the vault.
    final allowBatch = widget.draftId == 'new' &&
        !c.locked &&
        c.saved == null &&
        c.scope == 'PERSONAL' &&
        c.title.trim().isEmpty &&
        c.merchantName.trim().isEmpty &&
        !c.purchaseDateEdited &&
        c.items.isEmpty &&
        c.pendingImagePath == null &&
        c.attachedImagePath == null;
    final allowQuickTotal = widget.draftId == 'new' &&
        !c.locked &&
        c.saved == null &&
        c.currencyCode == 'VND' &&
        c.title.trim().isEmpty &&
        c.merchantName.trim().isEmpty &&
        !c.purchaseDateEdited &&
        c.items.isEmpty &&
        c.discountVnd == 0 &&
        c.extraFeeVnd == 0 &&
        c.payerId == null &&
        c.pendingImagePath == null &&
        c.attachedImagePath == null;
    final picker = ref.read(receiptImagePickerProvider);
    final expectedSessionGen = _sessionGeneration;
    final previousPendingImage = c.pendingImagePath?.trim();
    final initialAttachedImage = c.attachedImagePath?.trim();
    final result = await context.push<Object?>(
        '/bills/${widget.draftId}/ocr${allowQuickTotal ? '?quickTotal=1' : ''}',
        extra: (memoryScope: scope, allowBatch: allowBatch));
    if (result == null) return;
    Future<void> releaseRejectedPath(String? rawPath) async {
      final path = rawPath?.trim();
      if (path == null || path.isEmpty) return;
      final retainedByDraft = !c.disposed &&
          (path == c.pendingImagePath?.trim() ||
              path == c.attachedImagePath?.trim());
      if (!retainedByDraft) {
        ReceiptImageMemoryStore.releasePickedBytes(path);
        if (picker is CorrectingReceiptImagePicker) {
          await picker.discardCopy(path);
        }
      }
    }
    if (!mounted) {
      if (result is OcrApplyPayload) {
        await releaseRejectedPath(result.imagePath);
      }
      return;
    }
    if (result is OcrApplyPayload && result.quickTotalOnly) {
      final liveSession = ref.read(billSessionProvider);
      final stillFreshDraft = mounted &&
          !c.disposed &&
          !c.locked &&
          allowQuickTotal &&
          _sessionGeneration == expectedSessionGen &&
          c.saved == null &&
          c.currencyCode == 'VND' &&
          c.title.trim().isEmpty &&
          c.merchantName.trim().isEmpty &&
          !c.purchaseDateEdited &&
          c.items.isEmpty &&
          c.discountVnd == 0 &&
          c.extraFeeVnd == 0 &&
          c.payerId == null &&
          c.pendingImagePath == null &&
          c.attachedImagePath == null;
      final validSession = !liveSession.sessionExpired &&
          scope != null &&
          liveSession.scopeNamespace == scope.namespace &&
          (liveSession.isAuthenticated || liveSession.isGuest);
      final canTransfer =
          stillFreshDraft && validSession && c.canSeedQuickTotal(result);
      if (!canTransfer) {
        await releaseRejectedPath(result.imagePath);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Không thể chuyển sang chia nhanh. Kiểm tra phiên đăng nhập, tổng tiền hoặc quyền nhóm.',
            ),
          ),
        );
        return;
      }
      final QuickOcrInput input = (
        namespace: liveSession.scopeNamespace,
        payload: result,
      );
      context.pushReplacement('/bills/quick', extra: input);
      return;
    }
    var allowExistingScopeChange = false;
    var declinedScopeChange = false;
    if (mounted &&
        _sessionGeneration == expectedSessionGen &&
        scope == c.memoryScope &&
        result is OcrApplyPayload &&
        c.ocrChangesExistingScope(result)) {
      allowExistingScopeChange = await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              key: const Key('ocr-existing-scope-dialog'),
              title: const Text('Đổi phạm vi của cả nháp?'),
              content: const Text(
                'Phạm vi chọn trong OCR sẽ áp dụng cho cả món cũ và món vừa quét. '
                'Người hưởng không thuộc phạm vi mới sẽ bị loại. Việc này có thể thay đổi tỷ lệ chia và phần tiền của các món đã có. '
                'Phạm vi Cá nhân sẽ gán tất cả món cho bạn.',
              ),
              actions: [
                TextButton(
                  key: const Key('ocr-keep-draft'),
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Giữ nguyên nháp'),
                ),
                FilledButton(
                  key: const Key('ocr-change-draft-scope'),
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text('Đổi phạm vi và thêm món'),
                ),
              ],
            ),
          ) ??
          false;
      declinedScopeChange = !allowExistingScopeChange;
    }
    if (!mounted) {
      if (result is OcrApplyPayload) {
        await releaseRejectedPath(result.imagePath);
      }
      return;
    }
    final applied = !declinedScopeChange &&
        _sessionGeneration == expectedSessionGen &&
        scope == c.memoryScope &&
        switch (result) {
          OcrApplyPayload p => c.applyOcrPayload(p,
              expectedScope: scope,
              allowExistingScopeChange: allowExistingScopeChange),
          List<BillItemInput> items => c.appendOcrItems(items),
          _ => false,
        };
    if (!applied) {
      if (result is OcrApplyPayload) {
        await releaseRejectedPath(result.imagePath);
      }
      if (!mounted || declinedScopeChange) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Nháp đã thay đổi trạng thái. Chưa áp dụng kết quả OCR.',
          ),
        ),
      );
      return;
    }
    // Release replaced previous pending image once (never touching attached image).
    final newPending = c.pendingImagePath?.trim();
    if (previousPendingImage != null &&
        previousPendingImage.isNotEmpty &&
        previousPendingImage != newPending &&
        previousPendingImage != initialAttachedImage &&
        previousPendingImage != c.attachedImagePath?.trim()) {
      ReceiptImageMemoryStore.releasePickedBytes(previousPendingImage);
      if (picker is CorrectingReceiptImagePicker) {
        await picker.discardCopy(previousPendingImage);
      }
    }
    if (!mounted || c.disposed) return;
    if (autoTitleIfEmpty && c.title.trim().isEmpty) {
      c.title = c.merchantName.trim().isNotEmpty
          ? 'Hóa đơn ${c.merchantName.trim()}'
          : 'Hóa đơn mới';
      c.changed();
    }
    _syncControllers(c);
  }

  void _navigateToConfirmedBill(String billId) {
    final matches =
        GoRouter.of(context).routerDelegate.currentConfiguration.matches;
    final prevLoc = matches.length >= 2
        ? matches[matches.length - 2].matchedLocation
        : null;
    if (prevLoc == '/bills/$billId' && context.canPop()) {
      context.pop();
      return;
    }
    if (context.canPop()) {
      context.pushReplacement('/bills/$billId');
    } else {
      context.go('/bills/$billId');
    }
  }

  Future<void> submit(BillEditorController c, bool confirm) async {
    await c.submit(confirm: confirm);
    if (!mounted || c.disposed) return;
    if (c.confirmed != null) {
      invalidateBillViews(
        ref,
        confirmed: true,
        billId: c.confirmed!.id,
      );
      _navigateToConfirmedBill(c.confirmed!.id);
    } else if (c.saved != null) {
      invalidateBillViews(
        ref,
        confirmed: false,
        billId: c.saved!.id,
      );
      if (c.uncertain == null && c.error == null && c.imageError == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã lưu bản nháp')),
        );
      }
    }
  }

  bool _hasUnresolvedImageFailure(BillEditorController c) =>
      c.saved != null && c.imageError != null && c.pendingImagePath != null;

  Future<void> _handleExitWithUnattachedImage(BillEditorController c) async {
    if (_imageExitDialogOpen || c.busy || c.disposed) return;
    _imageExitDialogOpen = true;
    final generation = _sessionGeneration;
    final draftId = c.saved!.id;
    final pending = c.pendingImagePath;
    bool isCurrent() =>
        mounted &&
        !c.disposed &&
        generation == _sessionGeneration &&
        c.saved?.id == draftId &&
        c.pendingImagePath == pending;
    final picker = ref.read(receiptImagePickerProvider);
    final action = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        key: const Key('bill-unattached-image-dialog'),
        title: const Text('Ảnh hóa đơn chưa được lưu'),
        content: const Text(
          'Bản nháp đã được lưu nhưng ảnh hóa đơn chưa gắn thành công. '
          'Bạn có thể ở lại, thử lưu lại ảnh, hoặc bỏ ảnh và thoát.',
        ),
        actions: [
          TextButton(
            key: const Key('bill-image-stay'),
            onPressed: () => Navigator.pop(ctx, 'stay'),
            child: const Text('Ở lại'),
          ),
          OutlinedButton(
            key: const Key('bill-image-dialog-retry'),
            onPressed: () => Navigator.pop(ctx, 'retry'),
            child: const Text('Thử lưu ảnh lại'),
          ),
          FilledButton(
            key: const Key('bill-image-discard-and-exit'),
            onPressed: () => Navigator.pop(ctx, 'discard'),
            child: const Text('Bỏ ảnh và thoát'),
          ),
        ],
      ),
    );
    _imageExitDialogOpen = false;
    if (!isCurrent()) return;
    if (action == 'retry') {
      if (c.loadFailed) {
        await c.load(draftId);
        if (!isCurrent() || c.loadFailed) return;
      }
      await c.retryAttachImage();
      if (!mounted || c.disposed) return;
      return;
    }
    if (action == 'discard') {
      _imageExitDialogOpen = true;
      try {
        final leave = await resolveDraftEditsBeforeExit(
          context,
          ref,
          c,
          isCurrent: isCurrent,
        );
        if (!leave || !isCurrent()) return;
      } finally {
        _imageExitDialogOpen = false;
      }
      final removed = c.clearFailedPendingImage()?.trim();
      if (removed == null) return;
      if (removed.isNotEmpty && removed != c.attachedImagePath?.trim()) {
        ReceiptImageMemoryStore.releasePickedBytes(removed);
        if (picker is CorrectingReceiptImagePicker) {
          await picker.discardCopy(removed);
        }
      }
      if (!mounted || c.disposed || generation != _sessionGeneration) return;
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/bills');
      }
    }
  }

  Future<void> _confirmDiscardAndPop() async {
    if (_discardDialogOpen) return;
    _discardDialogOpen = true;
    final picker = ref.read(receiptImagePickerProvider);
    final c = ref.read(_editorProvider);
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Thoát không lưu?'),
        content: const Text(
          'Các thay đổi chưa lưu trên hóa đơn này sẽ bị mất nếu bạn thoát ngay.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Ở lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Thoát'),
          ),
        ],
      ),
    );
    _discardDialogOpen = false;
    if (leave == true && mounted) {
      final unattachedPath = c.disposed ? null : c.pendingImagePath?.trim();
      if (!c.disposed &&
          c.saved == null &&
          unattachedPath != null &&
          unattachedPath.isNotEmpty &&
          unattachedPath != c.attachedImagePath?.trim()) {
        ReceiptImageMemoryStore.releasePickedBytes(unattachedPath);
        if (picker is CorrectingReceiptImagePicker) {
          await picker.discardCopy(unattachedPath);
        }
      }
      if (!mounted) return;
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/bills');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<SessionState>(
      sessionProvider,
      (_, next) => _trackSessionTransition(next),
    );
    ref.listen<SessionState>(
      billSessionProvider,
      (_, next) => _trackSessionTransition(next),
    );
    final c = ref.watch(_editorProvider);
    if (widget.draftId == 'new' &&
        !_seededInitialQuery &&
        (widget.initialScope != null ||
            widget.initialGroupId != null ||
            widget.initialParticipantId != null)) {
      _seededInitialQuery = true;
      c.applyInitialQuery(
        initialScope: widget.initialScope,
        initialGroupId: widget.initialGroupId,
        initialParticipantId: widget.initialParticipantId,
        initialParticipantName: widget.initialParticipantName,
      );
    }
    _syncControllers(c);
    if (c.session.isGuest && !_guestParticipantsLoaded) {
      Future.microtask(() => _hydrateGuestParticipantsIfNeeded(c));
    }

    if (c.loading) {
      return PopScope(
        canPop: !_hasUnresolvedImageFailure(c),
        child: const Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }
    if (widget.draftId == 'new' &&
        widget.autoStartOcr &&
        !_didAutoStartOcr &&
        !c.loadFailed) {
      _didAutoStartOcr = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _openOcrScanner(c, autoTitleIfEmpty: true);
        }
      });
    }
    if (c.loadFailed) {
      final unresolved = _hasUnresolvedImageFailure(c);
      return PopScope(
        canPop: !unresolved,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && unresolved) _handleExitWithUnattachedImage(c);
        },
        child: BillPage(
          title: 'Không mở được bản nháp',
          onBack: unresolved ? () => _handleExitWithUnattachedImage(c) : null,
          children: [
            Text(c.error ?? 'Không tải được dữ liệu'),
            FilledButton(
              onPressed: () => c.load(c.saved?.id ?? widget.draftId),
              child: const Text('Tải lại bản nháp'),
            ),
          ],
        ),
      );
    }
    if (c.uncertain != null) {
      return PopScope(
        canPop: false,
        child: BillPage(
          title: 'Chưa rõ kết quả xác nhận',
          children: [
            billCard(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.hourglass_top_rounded,
                    size: 48,
                    color: Color(0xFF4A582C),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Yêu cầu có thể đã được ghi nhận. Hãy kiểm tra trạng thái trước khi thực hiện tiếp.',
                  ),
                  if (c.error != null) Text(c.error!),
                ],
              ),
            ),
          ],
          bottom: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton(
                onPressed: c.busy
                    ? null
                    : () async {
                        await c.checkStatus();
                        if (!context.mounted) return;
                        if (c.confirmed != null) {
                          invalidateBillViews(
                            ref,
                            confirmed: true,
                            billId: c.confirmed!.id,
                          );
                          _navigateToConfirmedBill(c.confirmed!.id);
                        } else if (c.uncertain == null && c.saved != null) {
                          invalidateBillViews(
                            ref,
                            confirmed: false,
                            billId: c.saved!.id,
                          );
                        }
                      },
                child: Text(c.busy ? 'Đang kiểm tra…' : 'Kiểm tra trạng thái'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                key: const Key('editor-dismiss-uncertain'),
                onPressed: c.busy ? null : c.dismissUncertain,
                child: const Text('Quay lại kiểm tra sau'),
              ),
            ],
          ),
        ),
      );
    }

    final safeGroupId =
        c.groups.any((g) => g.id == c.groupId) ? c.groupId : null;
    final dateText = _dateCtrl.text.trim();
    final dateHelper =
        dateText.isNotEmpty && parseFlexibleDateToIso(dateText) == null
            ? 'Định dạng dd/MM/yyyy'
            : null;

    final unresolvedImage = _hasUnresolvedImageFailure(c);
    final hasMeaningfulUnsaved = c.saved == null
        ? (c.title.trim().isNotEmpty ||
            c.merchantName.trim().isNotEmpty ||
            c.items.isNotEmpty ||
            c.discountVnd != 0 ||
            c.extraFeeVnd != 0 ||
            c.effectivePayerId != c.ownerId ||
            c.pendingImagePath != null)
        : c.hasUnsavedChanges;

    return PopScope(
      canPop: !c.busy && c.step == 0 && !unresolvedImage && !hasMeaningfulUnsaved,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || c.busy) return;
        if (unresolvedImage) {
          _handleExitWithUnattachedImage(c);
          return;
        }
        if (c.step > 0) {
          setState(() => c.step--);
          return;
        }
        if (hasMeaningfulUnsaved) {
          _confirmDiscardAndPop();
        }
      },
      child: BillPage(
        title: widget.draftId == 'new' ? 'Thêm hóa đơn' : 'Sửa bản nháp',
        onBack: unresolvedImage
            ? () {
                if (!c.busy) _handleExitWithUnattachedImage(c);
              }
            : c.step > 0
                ? () {
                    if (!c.busy) setState(() => c.step--);
                  }
                : hasMeaningfulUnsaved
                    ? () {
                        if (!c.busy) _confirmDiscardAndPop();
                      }
                    : null,
        actions: [
          TextButton(
            key: const Key('save-draft'),
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: c.locked
                ? null
                : () {
                    if (c.step == 0 &&
                        !(form.currentState?.validate() ?? false)) return;
                    submit(c, false);
                  },
            child: const Text('Lưu bản nháp'),
          ),
        ],
        bottom: Row(
          children: [
            Expanded(
              child: FilledButton(
                key: const Key('next-step'),
                onPressed: c.locked
                    ? null
                    : c.step == 2
                        ? (c.canConfirm ? () => submit(c, true) : null)
                        : () {
                            if (c.step == 0 &&
                                !(form.currentState?.validate() ?? false)) {
                              return;
                            }
                            if (c.step == 0 &&
                                c.scope == 'GROUP' &&
                                safeGroupId == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text(
                                          'Vui lòng tạo hoặc chọn nhóm trước khi tiếp tục.')));

                              return;
                            }
                            setState(() => c.step++);
                          },
                child: Text(
                  c.busy
                      ? 'Đang lưu…'
                      : c.step == 2
                          ? 'Chốt hóa đơn'
                          : 'Tiếp tục',
                ),
              ),
            ),
          ],
        ),
        children: [
          Text(
            'Bước ${c.step + 1}/3 — ${[
              'Thông tin hóa đơn',
              'Món & người hưởng',
              'Xem lại phần chia',
            ][c.step]}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: ExmaColors.olive,
            ),
          ),
          const SizedBox(height: 10),
          ExmaStepProgressBar(currentStep: c.step, totalSteps: 3),
          const SizedBox(height: 16),
          if (c.imageError != null)
            ExmaCalloutCard(
              backgroundColor: ExmaColors.dangerBg,
              borderColor: const Color(0xFFF3C8C2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    c.imageError!,
                    style: const TextStyle(
                      color: ExmaColors.dangerInk,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (c.saved != null && c.pendingImagePath != null)
                    Wrap(
                      spacing: 8,
                      children: [
                        OutlinedButton(
                          key: const Key('bill-retry-image'),
                          onPressed: c.busy ? null : () => c.retryAttachImage(),
                          child: const Text('Thử lưu ảnh lại'),
                        ),
                        TextButton(
                          key: const Key('bill-discard-failed-image'),
                          onPressed: c.busy
                              ? null
                              : () async {
                                  final removed =
                                      c.clearFailedPendingImage()?.trim();
                                  if (removed != null &&
                                      removed.isNotEmpty &&
                                      removed != c.attachedImagePath?.trim()) {
                                    ReceiptImageMemoryStore.releasePickedBytes(
                                      removed,
                                    );
                                    final picker =
                                        ref.read(receiptImagePickerProvider);
                                    if (picker is CorrectingReceiptImagePicker) {
                                      await picker.discardCopy(removed);
                                    }
                                  }
                                },
                          child: const Text('Bỏ ảnh này'),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          if ((c.pendingImagePath ?? c.attachedImagePath) != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  key: const Key('bill-view-receipt'),
                  icon: const Icon(Icons.image_outlined, size: 18),
                  label: const Text('Xem ảnh hóa đơn gốc'),
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => ReceiptImageScreen(
                        path: c.pendingImagePath ?? c.attachedImagePath!,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (c.error != null)
            ExmaCalloutCard(
              backgroundColor: ExmaColors.dangerBg,
              borderColor: const Color(0xFFF3C8C2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    c.error!,
                    style: const TextStyle(
                      color: ExmaColors.dangerInk,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (c.hasVersionConflict &&
                      (widget.draftId != 'new' || c.saved != null)) ...[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      key: const Key('editor-reload-conflict'),
                      onPressed: c.busy
                          ? null
                          : () => c.load(
                                c.saved?.id ?? widget.draftId,
                              ),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Tải lại bản mới nhất'),
                    ),
                  ],
                ],
              ),
            ),
          AbsorbPointer(
            absorbing: c.locked,
            child: switch (c.step) {
              0 => Form(
                  key: form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ExmaSecondaryPillButton(
                        key: const Key('step0-scan-receipt'),
                        onPressed: c.locked
                            ? null
                            : () => _openOcrScanner(c, autoTitleIfEmpty: true),
                        icon: const Icon(Icons.document_scanner_outlined),
                        child: const Text('Quét hóa đơn tự điền'),
                      ),
                      const SizedBox(height: 12),
                      ExmaFieldCard(
                        child: TextFormField(
                          key: const Key('bill-title'),
                          controller: _titleCtrl,
                          decoration: exmaEmbeddedDecoration(
                            labelText: 'Tên hóa đơn',
                            hintText: 'Ví dụ: Bữa tối quán B',
                          ),
                          validator: (v) => (v ?? '').trim().isEmpty
                              ? 'Nhập tên hóa đơn'
                              : null,
                          onChanged: (v) {
                            c.title = v;
                            c.changed();
                          },
                        ),
                      ),
                      ExmaFieldCard(
                        child: TextFormField(
                          key: const Key('bill-merchant'),
                          controller: _merchantCtrl,
                          decoration: exmaEmbeddedDecoration(
                            labelText: 'Cửa hàng (không bắt buộc)',
                            hintText: 'Ví dụ: Highlands Coffee',
                          ),
                          onChanged: (v) {
                            c.merchantName = v;
                            c.changed();
                          },
                        ),
                      ),
                      ExmaFieldCard(
                        child: TextFormField(
                          key: const Key('bill-date'),
                          controller: _dateCtrl,
                          decoration: exmaEmbeddedDecoration(
                            labelText: 'Ngày mua',
                            hintText: '07/11/2026',
                            helperText: dateHelper,
                            suffixIcon: IconButton(
                              key: const Key('pick-bill-date'),
                              tooltip: 'Chọn ngày mua',
                              onPressed:
                                  c.locked ? null : () => _pickPurchaseDate(c),
                              icon: const Icon(
                                Icons.calendar_today_outlined,
                                size: 20,
                              ),
                            ),
                          ),
                          validator: (v) =>
                              parseFlexibleDateToIso(v ?? '') != null
                                  ? null
                                  : 'Ngày không hợp lệ (dd/MM/yyyy)',
                          onChanged: (v) {
                            final iso = parseFlexibleDateToIso(v);
                            final next = iso ?? v.trim();
                            _lastSyncedIsoDate = next;
                            c.purchaseDate = next;
                            c.purchaseDateEdited = true;
                            c.changed();
                          },
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          ActionChip(
                            label: const Text('Hôm nay'),
                            onPressed: c.locked
                                ? null
                                : () => _setQuickDate(c, DateTime.now()),
                          ),
                          ActionChip(
                            label: const Text('Hôm qua'),
                            onPressed: c.locked
                                ? null
                                : () => _setQuickDate(
                                      c,
                                      DateTime.now().subtract(
                                        const Duration(days: 1),
                                      ),
                                    ),
                          ),
                          ActionChip(
                            label: const Text('Chọn lịch'),
                            onPressed:
                                c.locked ? null : () => _pickPurchaseDate(c),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ExpansionTile(
                          key: const Key('currency-options'),
                          initiallyExpanded: c.currencyCode != 'VND',
                          maintainState: true,
                          tilePadding: EdgeInsets.zero,
                          title: Text('Tiền tệ · ${c.currencyCode}'),
                          children: [
                            ExmaFieldCard(
                              child: DropdownButtonFormField<String>(
                                key: const Key('bill-currency'),
                                initialValue: supportedCurrencies.any(
                                        (cur) => cur.code == c.currencyCode)
                                    ? c.currencyCode
                                    : 'VND',
                                isExpanded: true,
                                decoration: exmaEmbeddedDecoration(
                                    labelText: 'Tiền tệ'),
                                items: [
                                  for (final cur in supportedCurrencies)
                                    DropdownMenuItem(
                                      value: cur.code,
                                      child: Text('${cur.code} — ${cur.label}'),
                                    ),
                                ],
                                onChanged: c.locked
                                    ? null
                                    : (v) {
                                        if (v == null) return;
                                        final cur = currencyByCode(v);
                                        c.setCurrency(
                                          v,
                                          defaultRate: cur.defaultRateVnd,
                                        );
                                        _rateCtrl.text =
                                            c.exchangeRateToVnd.toString();
                                      },
                              ),
                            ),
                            if (c.items.isNotEmpty)
                              const Text(
                                  'Đổi tiền tệ hoặc tỷ giá giữ nguyên đơn giá VND đã lưu. Hãy kiểm tra lại từng món.'),
                            if (c.currencyCode != 'VND') ...[
                              const SizedBox(height: 8),
                              ExmaFieldCard(
                                child: TextFormField(
                                  key: const Key('bill-exchange-rate'),
                                  controller: _rateCtrl,
                                  focusNode: _rateFocusNode,
                                  enabled: !c.locked,
                                  keyboardType: TextInputType.number,
                                  decoration: exmaEmbeddedDecoration(
                                    labelText:
                                        'Tỷ giá cố định (1 ${c.currencyCode} = ? đ)',
                                    helperText:
                                        'Số tiền trên món và công nợ sẽ lưu theo VNĐ với tỷ giá này',
                                  ),
                                  validator: (v) {
                                    if (c.currencyCode == 'VND') return null;
                                    final parsed = parseVndInput(v ?? '');
                                    if (parsed == null || parsed < 1) {
                                      return 'Nhập tỷ giá >= 1 đ';
                                    }
                                    return null;
                                  },
                                  onChanged: (v) {
                                    final parsed = parseVndInput(v);
                                    if (parsed != null && parsed >= 1) {
                                      c.setExchangeRate(parsed);
                                    }
                                  },
                                ),
                              ),
                            ],
                          ]),
                      const ExmaSectionLabel('PHẠM VI CHIA HÓA ĐƠN'),
                      const SizedBox(height: 2),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final s in ['PERSONAL', 'DIRECT', 'GROUP'])
                            ChoiceChip(
                              label: Text(scopeLabel(s)),
                              selected: c.scope == s,
                              onSelected: (_) => c.setScope(
                                s,
                                group: s == 'GROUP'
                                    ? (c.groupId ?? c.groups.firstOrNull?.id)
                                    : null,
                              ),
                            ),
                        ],
                      ),
                      if (c.scope == 'DIRECT') ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final p in c.allowedParticipants)
                              Chip(label: Text(p.name)),
                          ],
                        ),
                        DirectParticipantAdder(editor: c),
                      ],
                      if (c.scope == 'GROUP') ...[
                        const SizedBox(height: 8),
                        if (c.groups.isEmpty)
                          billCard(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text(
                                  'Bạn chưa tham gia nhóm nào. Tạo nhóm mới để chia hóa đơn nhóm.',
                                ),
                                const SizedBox(height: 10),
                                ExmaSecondaryPillButton(
                                  key: const Key('editor-create-group-cta'),
                                  onPressed: c.locked
                                      ? null
                                      : () async {
                                          await context.push('/groups/new');
                                          if (mounted) {
                                            ref.invalidate(groupsListProvider);
                                          }
                                        },
                                  icon: const Icon(Icons.group_add_outlined),
                                  child: const Text('Tạo nhóm mới'),
                                ),
                              ],
                            ),
                          )
                        else
                          ExmaFieldCard(
                            child: DropdownButtonFormField<String>(
                              key: ValueKey('${c.groups.length}-$safeGroupId'),
                              initialValue: safeGroupId,
                              isExpanded: true,
                              decoration:
                                  exmaEmbeddedDecoration(labelText: 'Nhóm'),
                              items: [
                                for (final g in c.groups)
                                  DropdownMenuItem(
                                    value: g.id,
                                    child: Text(
                                      g.name,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: (v) => c.setScope('GROUP', group: v),
                              validator: (v) => v == null ? 'Chọn nhóm' : null,
                            ),
                          ),
                      ],
                      _BillAdjustments(
                          key: ValueKey((
                            c.session.scopeNamespace,
                            c.saved?.id,
                            c.saved?.version
                          )),
                          editor: c),
                    ],
                  ),
                ),
              1 => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Thêm món rồi chọn người sử dụng. Có thể lưu nháp khi chưa gán đủ phần.',
                    ),
                    const SizedBox(height: 8),
                    if (c.scope == 'DIRECT') DirectParticipantAdder(editor: c),
                    if (c.scope == 'GROUP' && !c.session.isGuest) ...[
                      ExmaSecondaryPillButton(
                        key: const Key('editor-open-claims'),
                        onPressed: c.locked ||
                                c.items.isEmpty ||
                                c.groupId == null
                            ? null
                            : () async {
                                if (c.saved == null || c.hasUnsavedChanges) {
                                  if (c.title.trim().isEmpty) {
                                    setState(() => c.step = 0);
                                    form.currentState?.validate();
                                    return;
                                  }
                                  await submit(c, false);
                                  if (!context.mounted ||
                                      c.error != null ||
                                      c.uncertain != null ||
                                      c.saved == null) {
                                    return;
                                  }
                                }
                                if (context.mounted) {
                                  await context.push(
                                    '/bills/${c.saved!.id}/claims',
                                  );
                                  if (mounted) {
                                    await c.load(c.saved!.id);
                                  }
                                }
                              },
                        icon: const Icon(Icons.playlist_add_check_outlined),
                        child: const Text(
                          'Gửi yêu cầu chọn món / Duyệt phần nhóm',
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    OutlinedButton.icon(
                      key: const Key('scan-receipt'),
                      onPressed: c.locked ? null : () => _openOcrScanner(c),
                      icon: const Icon(Icons.document_scanner_outlined),
                      label: const Text('Quét hóa đơn'),
                    ),
                    if (c.scope != 'PERSONAL' &&
                        c.items.isNotEmpty &&
                        c.allowedParticipants.length > 1)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          key: const Key('assign-all-items-equally'),
                          onPressed: c.locked
                              ? null
                              : c.assignAllItemsToAllParticipants,
                          icon: const Icon(Icons.done_all_rounded, size: 18),
                          label: Text(
                            'Chia đều cho tất cả (${c.allowedParticipants.length} người)',
                          ),
                        ),
                      ),
                    if (c.scope != 'PERSONAL' && c.items.isNotEmpty)
                      _BatchSuggestions(editor: c, key: ObjectKey(c)),
                    for (var i = 0; i < c.items.length; i++)
                      Card(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: c.locked
                              ? null
                              : () => showDialog<void>(
                                    context: context,
                                    builder: (_) => BillItemDialog(
                                      editor: c,
                                      index: i,
                                    ),
                                  ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const ExmaBadgeIcon(
                                      Icons.restaurant_rounded,
                                      size: 38,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        c.items[i].name,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Sửa ${c.items[i].name}',
                                      onPressed: () => showDialog<void>(
                                        context: context,
                                        builder: (_) => BillItemDialog(
                                          editor: c,
                                          index: i,
                                        ),
                                      ),
                                      icon: const Icon(Icons.edit_outlined),
                                    ),
                                    IconButton(
                                      tooltip: 'Xóa ${c.items[i].name}',
                                      onPressed: c.locked
                                          ? null
                                          : () {
                                              final undo = c.removeItem(i);
                                              if (undo == null) return;
                                              ScaffoldMessenger.of(context)
                                                ..removeCurrentSnackBar()
                                                ..showSnackBar(SnackBar(
                                                    content: const Text(
                                                        'Đã xóa món'),
                                                    action: SnackBarAction(
                                                        label: 'Hoàn tác',
                                                        onPressed: undo)));
                                            },
                                      icon: const Icon(Icons.delete_outline),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '${c.items[i].quantity} ${c.items[i].unit} × ${formatVnd(c.items[i].unitPriceVnd)}',
                                ),
                                amountRow(
                                  categoryLabel(c.items[i].categoryCode),
                                  c.items[i].lineTotalVnd,
                                ),
                                Text(
                                  c.items[i].beneficiaryIds.isEmpty
                                      ? 'Chưa gán người hưởng'
                                      : [
                                          for (final bid
                                              in c.items[i].beneficiaryIds)
                                            if (c.items[i].splitMode ==
                                                    'PERCENT' &&
                                                c.items[i].beneficiaryWeights[
                                                        bid] !=
                                                    null)
                                              '${c.nameOf(bid)} (${c.items[i].beneficiaryWeights[bid]}%)'
                                            else if (c.items[i].splitMode ==
                                                    'RATIO' &&
                                                c.items[i].beneficiaryWeights[
                                                        bid] !=
                                                    null)
                                              '${c.nameOf(bid)} (${c.items[i].beneficiaryWeights[bid]} phần)'
                                            else
                                              c.nameOf(bid),
                                        ].join(', '),
                                  style: TextStyle(
                                    color: c.items[i].beneficiaryIds.isEmpty
                                        ? ExmaColors.dangerInk
                                        : ExmaColors.olive,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (c.scope != 'PERSONAL' &&
                                    c.items[i].splitMode == 'EQUAL')
                                  _InlinePeople(editor: c, index: i),
                                if (c.items[i].splitMode != 'EQUAL')
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      c.items[i].splitMode == 'PERCENT'
                                          ? 'Kiểu chia: Theo phần trăm (%)'
                                          : 'Kiểu chia: Theo tỷ lệ',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: ExmaColors.mutedInk,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 6),
                    OutlinedButton.icon(
                      key: const Key('add-item'),
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (_) => BillItemDialog(editor: c),
                      ),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Thêm món'),
                    ),
                    const SizedBox(height: 6),
                    ExmaCalloutCard(
                      child: amountRow('Tổng hóa đơn', c.total),
                    ),
                  ],
                ),
              _ => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    billCard(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            c.title,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Người ứng: ${c.nameOf(c.effectivePayerId)} • ${scopeLabel(c.scope)}',
                          ),
                          if (c.currencyCode != 'VND') ...[
                            const SizedBox(height: 4),
                            Text(
                              'Tiền tệ gốc: ${c.currencyCode} (1 ${c.currencyCode} = ${formatVnd(c.exchangeRateToVnd)}) • ~${formatForeignApprox(c.total, c.currencyCode, c.exchangeRateToVnd)}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: ExmaColors.olive,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          const Divider(height: 18),
                          if (c.discountVnd != 0 || c.extraFeeVnd != 0) ...[
                            amountRow('Tạm tính', c.subtotal),
                            amountRow('Giảm giá', -c.discountVnd),
                            amountRow('VAT/phí', c.extraFeeVnd),
                          ],
                          amountRow('Tổng hóa đơn', c.total),
                        ],
                      ),
                    ),
                    billCard(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Phần sử dụng',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          for (final e in c.consumed.entries)
                            amountRow(c.nameOf(e.key), e.value),
                          const Divider(),
                          amountRow(
                            'Phần tự dùng • không tạo tự nợ',
                            c.consumed[c.effectivePayerId] ?? 0,
                          ),
                        ],
                      ),
                    ),
                    billCard(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Khoản cần trả cho ${c.nameOf(c.effectivePayerId)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          if (c.consumed.entries
                              .where(
                                (e) =>
                                    e.key != c.effectivePayerId && e.value > 0,
                              )
                              .isEmpty)
                            const Text('Không phát sinh nợ'),
                          for (final e in c.consumed.entries.where(
                            (e) => e.key != c.effectivePayerId && e.value > 0,
                          ))
                            amountRow(
                              '${c.nameOf(e.key)} trả ${c.nameOf(c.effectivePayerId)}',
                              e.value,
                            ),
                        ],
                      ),
                    ),
                    if (c.hasBlockingOpenClaims)
                      ExmaCalloutCard(
                        backgroundColor: ExmaColors.dangerBg,
                        borderColor: const Color(0xFFF3C8C2),
                        child: Column(
                          key: const Key('editor-open-claims-warning'),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              c.hasPendingClaimSubmissions &&
                                      c.saved?.claimStatus !=
                                          BillClaimStatus.collecting
                                  ? 'Vẫn còn đề nghị khai phần đang chờ duyệt. Vui lòng duyệt hoặc từ chối trước khi chốt hóa đơn.'
                                  : 'Đợt khai phần nhóm vẫn đang mở. Vui lòng đóng thu thập khai phần trước khi chốt hóa đơn.',
                              style: const TextStyle(
                                color: ExmaColors.dangerInk,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 10),
                            ExmaSecondaryPillButton(
                              key: const Key('step2-open-claims'),
                              onPressed: c.locked || c.saved == null
                                  ? null
                                  : () async {
                                      if (c.hasUnsavedChanges) {
                                        await submit(c, false);
                                        if (!context.mounted ||
                                            c.error != null ||
                                            c.uncertain != null ||
                                            c.saved == null) {
                                          return;
                                        }
                                      }
                                      final billId = c.saved!.id;
                                      await context.push(
                                        '/bills/$billId/claims',
                                      );
                                      if (mounted) {
                                        await c.load(billId);
                                      }
                                    },
                              icon: const Icon(
                                Icons.playlist_add_check_outlined,
                              ),
                              child: Text(
                                c.hasPendingClaimSubmissions &&
                                        c.saved?.claimStatus !=
                                            BillClaimStatus.collecting
                                    ? 'Mở trang khai phần để duyệt'
                                    : 'Mở trang khai phần để đóng',
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (c.total < 0)
                      const Text('Giảm giá vượt quá tổng tiền và phí.',
                          style: TextStyle(color: ExmaColors.dangerInk))
                    else if (c.scope == 'GROUP' && safeGroupId == null)
                      const Text(
                          'Nhóm không còn khả dụng. Quay lại chọn nhóm khác.',
                          style: TextStyle(color: ExmaColors.dangerInk))
                    else if (!c.canConfirm)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'Cần ít nhất một món và mỗi món có người hưởng hợp lệ; tổng phần chia phải khớp tổng hóa đơn.',
                          style: TextStyle(color: ExmaColors.dangerInk),
                        ),
                      ),
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                        'Trường hợp phép chia lẻ 1 đ, hệ thống tự động phân bổ cố định để tổng phần chia luôn khớp đúng tổng hóa đơn.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: ExmaColors.mutedInk,
                        ),
                      ),
                    ),
                  ],
                ),
            },
          ),
        ],
      ),
    );
  }
}

class _BillAdjustments extends StatelessWidget {
  const _BillAdjustments({super.key, required this.editor});
  final BillEditorController editor;

  @override
  Widget build(BuildContext context) {
    final c = editor;
    final people = c.allowedParticipants;
    Widget money(String id, String label, int value, ValueChanged<int> update) {
      return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: TextFormField(
            key: ValueKey(id),
            enabled: !c.locked,
            initialValue: value == 0 ? '' : value.toString(),
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: label, hintText: '0'),
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: (raw) {
              final amount = parseVndInput(raw ?? '');
              if (raw == null || raw.trim().isEmpty) return null;
              return amount == null || amount > 1000000000000
                  ? 'Nhập số tiền VND hợp lệ'
                  : null;
            },
            onChanged: (raw) {
              final amount = raw.trim().isEmpty ? 0 : parseVndInput(raw);
              if (amount == null || amount > 1000000000000) return;
              update(amount);
              c.changed();
            },
          ));
    }

    return ExpansionTile(
      key: const Key('bill-adjustments'),
      initiallyExpanded: c.discountVnd != 0 || c.extraFeeVnd != 0,
      tilePadding: EdgeInsets.zero,
      maintainState: true,
      title: Text('Người ứng tiền: ${c.nameOf(c.effectivePayerId)}'),
      subtitle: Text(
          'Giảm ${formatVnd(c.discountVnd)} • VAT/phí ${formatVnd(c.extraFeeVnd)}'),
      children: [
        if (c.scope != 'PERSONAL')
          Wrap(spacing: 6, children: [
            for (final p in people)
              ChoiceChip(
                  key: ValueKey('payer-${p.id}'),
                  label: Text(p.name),
                  selected: p.id == c.effectivePayerId,
                  onSelected: c.locked
                      ? null
                      : (_) {
                          c.payerId = p.id;
                          c.changed();
                        }),
          ]),
        if (c.scope == 'DIRECT' && c.effectivePayerId != c.ownerId)
          const Text(
              'Người ứng khác chủ hóa đơn cần có phần hưởng trong ít nhất một món.'),
        const SizedBox(height: 12),
        money('bill-discount', 'Giảm giá (đ)', c.discountVnd,
            (v) => c.discountVnd = v),
        money(
            'bill-fee', 'VAT/phí (đ)', c.extraFeeVnd, (v) => c.extraFeeVnd = v),
      ],
    );
  }
}

class _InlinePeople extends StatelessWidget {
  const _InlinePeople({required this.editor, required this.index});
  final BillEditorController editor;
  final int index;

  @override
  Widget build(BuildContext context) {
    final ids = editor.items[index].beneficiaryIds;
    return Wrap(spacing: 6, children: [
      for (final p in editor.allowedParticipants)
        FilterChip(
          key: ValueKey('inline-$index-${p.id}'),
          avatar: ExmaAvatar(p.name, size: 22, illustrated: false),
          label: Text(p.name),
          selected: ids.contains(p.id),
          onSelected: editor.locked
              ? null
              : (add) => editor.assignEqual(
                  index,
                  add
                      ? [...ids, p.id]
                      : ids.where((id) => id != p.id).toList()),
        ),
    ]);
  }
}

class _BatchSuggestions extends ConsumerStatefulWidget {
  const _BatchSuggestions({super.key, required this.editor});
  final BillEditorController editor;
  @override
  ConsumerState<_BatchSuggestions> createState() => _BatchSuggestionsState();
}

class _BatchSuggestionsState extends ConsumerState<_BatchSuggestions> {
  bool loading = false;
  String? message;
  final suggestions = <BillItemInput, List<String>>{};

  Future<void> suggest(BatchBeneficiarySuggester source) async {
    final c = widget.editor;
    final items = c.items;
    final scope = (c.scope, c.groupId);
    final allowed = c.allowedParticipants.map((p) => p.id).toList();
    setState(() {
      loading = true;
      suggestions.clear();
      message = null;
    });
    try {
      final result = await source.suggestBatch(
        itemNames: [for (final i in items) i.name],
        categoryCodes: [for (final i in items) i.categoryCode.jsonValue],
        scopeNamespace: c.session.scopeNamespace,
        groupId: c.groupId,
        allowedParticipantIds: allowed,
      );
      if (!mounted ||
          c.disposed ||
          c.locked ||
          scope != (c.scope, c.groupId) ||
          !identical(items, c.items) ||
          !identical(source, ref.read(beneficiarySuggesterProvider)) ||
          !setEquals(
              allowed.toSet(), c.allowedParticipants.map((p) => p.id).toSet()))
        return;
      for (final (i, item) in items.indexed) {
        final ids = result[i]?.beneficiaryIds;
        if (item.splitMode == 'EQUAL' &&
            item.beneficiaryIds.isEmpty &&
            ids != null &&
            ids.isNotEmpty &&
            ids.toSet().length == ids.length &&
            ids.every(allowed.contains)) {
          suggestions[item] = ids;
        }
      }
      if (suggestions.isEmpty) message = 'Chưa có gợi ý phù hợp trong lịch sử.';
    } catch (_) {
      message = 'Chưa đọc được lịch sử. Bạn vẫn có thể chọn từng người.';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.editor;
    ref.listen(beneficiarySuggesterProvider, (_, next) {
      suggestions.clear();
      message = null;
    });
    final source = ref.watch(beneficiarySuggesterProvider);
    if (source is! BatchBeneficiarySuggester ||
        !c.items.any((i) => i.beneficiaryIds.isEmpty && i.splitMode == 'EQUAL'))
      return const SizedBox.shrink();
    final allowed = c.allowedParticipants.map((p) => p.id).toSet();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextButton.icon(
          key: const Key('suggest-items'),
          icon: const Icon(Icons.history),
          onPressed: c.locked || loading ? null : () => suggest(source),
          label:
              Text(loading ? 'Đang đọc lịch sử…' : 'Gợi ý cho món chưa chia')),
      if (message != null) Text(message!),
      for (final (i, item) in c.items.indexed)
        if (suggestions[item] case final ids? when ids.every(allowed.contains))
          OutlinedButton(
              key: ValueKey('apply-suggestion-$i'),
              onPressed: c.locked ? null : () => c.assignEqual(i, ids),
              child: Text(
                  'Chia ${item.name} cho ${ids.map(c.nameOf).join(", ")}')),
    ]);
  }
}
