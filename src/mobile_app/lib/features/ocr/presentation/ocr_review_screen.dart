import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/domain/bill_repository.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../../smart_ai/corrections/correction_hints.dart';
import '../../smart_ai/corrections/correction_memory.dart';
import '../../smart_ai/domain/suggestions.dart';
import '../application/ocr_review_controller.dart';
import '../domain/ocr_contracts.dart';
import 'ocr_beneficiary_suggestions.dart';
import 'ocr_edit_line_screen.dart';
import 'receipt_image_screen.dart';

String _reviewReasonLabel(ReviewReason reason) => switch (reason) {
      ReviewReason.missingName => 'Thiếu tên món',
      ReviewReason.missingQuantity => 'Thiếu số lượng',
      ReviewReason.missingUnitPrice => 'Thiếu đơn giá',
      ReviewReason.nonIntegerLineTotal => 'Thành tiền chưa nguyên VND',
      ReviewReason.priceLowConfidence => 'Đơn giá mờ / độ tin cậy thấp',
      ReviewReason.totalMismatch => 'Chưa khớp tổng in trên hóa đơn',
    };

class OcrReviewScreen extends StatefulWidget {
  final OcrReviewController controller;
  final CorrectionScope? memoryScope;
  final VoidCallback onCancel;
  final VoidCallback? onRetake;
  final VoidCallback? onApply;
  final VoidCallback? onSaveDraft;
  final bool allowScopeSelection;
  final List<BillGroup> availableGroups;
  final List<BillParticipant> availableParticipants;
  final String? beneficiaryScopeNamespace;
  final BeneficiarySuggester? beneficiarySuggester;
  final bool beneficiaryAccessPending;
  final CorrectionScope? Function(String? scope, String? groupId)?
      resolveMemoryScope;
  final ValueChanged<OcrApplyPayload>? onQuickTotal;
  final bool allowQuickTotal;

  const OcrReviewScreen({
    super.key,
    required this.controller,
    this.memoryScope,
    required this.onCancel,
    this.onRetake,
    this.onApply,
    this.onSaveDraft,
    this.allowScopeSelection = false,
    this.availableGroups = const [],
    this.availableParticipants = const [],
    this.beneficiaryScopeNamespace,
    this.beneficiarySuggester,
    this.beneficiaryAccessPending = false,
    this.resolveMemoryScope,
    this.onQuickTotal,
    this.allowQuickTotal = false,
  });

  @override
  State<OcrReviewScreen> createState() => _OcrReviewScreenState();
}

class _OcrReviewScreenState extends State<OcrReviewScreen> {
  static final _asciiSpacesOnly = RegExp(r'^ +$');
  int _controllerGeneration = 0;
  bool _quickTotalLocked = false;
  bool _applyLocked = false;
  bool _wasCurrentRoute = true;

  @override
  void initState() {
    super.initState();
    if (!widget.controller.isDisposed) {
      widget.controller.addListener(_onControllerChanged);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isCurrent = ModalRoute.of(context)?.isCurrent ?? true;
    if (isCurrent && !_wasCurrentRoute) {
      _quickTotalLocked = false;
      _applyLocked = false;
    }
    _wasCurrentRoute = isCurrent;
  }

  @override
  void didUpdateWidget(covariant OcrReviewScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      if (!oldWidget.controller.isDisposed) {
        oldWidget.controller.removeListener(_onControllerChanged);
      }
      _controllerGeneration++;
      _quickTotalLocked = false;
      _applyLocked = false;
      if (!widget.controller.isDisposed) {
        widget.controller.addListener(_onControllerChanged);
      }
      if (mounted) {
        _hideSnackBar(context);
      }
    }
  }

  @override
  void dispose() {
    if (!widget.controller.isDisposed) {
      widget.controller.removeListener(_onControllerChanged);
    }
    super.dispose();
  }

  void _onControllerChanged() {
    _quickTotalLocked = false;
    _applyLocked = false;
  }

  Future<void> _editLine(
    BuildContext context,
    int index,
    CorrectionScope? activeScope,
  ) async {
    final capturedController = widget.controller;
    final capturedGeneration = _controllerGeneration;
    if (capturedController.isDisposed ||
        index < 0 ||
        index >= capturedController.items.length) {
      return;
    }
    final item = capturedController.items[index];
    final edited = await Navigator.push<BillItemInput>(
      context,
      MaterialPageRoute(
        builder: (_) => OcrEditLineScreen(
          item: item,
          memoryScope: activeScope,
        ),
      ),
    );
    if (edited != null &&
        mounted &&
        identical(capturedController, widget.controller) &&
        capturedGeneration == _controllerGeneration &&
        !capturedController.isDisposed) {
      // Undo can reinsert an earlier row while the editor is open.
      final current = capturedController.items.indexOf(item);
      if (current >= 0) capturedController.update(current, edited);
    }
  }

  void _deleteLine(BuildContext context, int index) {
    final capturedController = widget.controller;
    final capturedGeneration = _controllerGeneration;
    if (capturedController.isDisposed ||
        index < 0 ||
        index >= capturedController.items.length) {
      return;
    }
    final removed = capturedController.remove(index);
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    final label = (removed.item.name ?? '').trim().isNotEmpty
        ? removed.item.name!.trim()
        : 'dòng ${index + 1}';
    var undone = false;
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 4),
        content: Text('Đã xóa "$label"'),
        action: SnackBarAction(
          label: 'Hoàn tác',
          onPressed: () {
            if (undone ||
                !mounted ||
                !identical(capturedController, widget.controller) ||
                capturedGeneration != _controllerGeneration ||
                capturedController.isDisposed) {
              return;
            }
            undone = true;
            capturedController.restore(removed);
          },
        ),
      ),
    );
  }

  void _hideSnackBar(BuildContext context) {
    ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
  }

  bool _hasGroup(String? id) =>
      id != null && widget.availableGroups.any((g) => g.id == id);

  Widget _buildScopeSelector(BuildContext context, OcrReviewController c) {
    final currentScope = c.preferredScope;
    final hasGroups = widget.availableGroups.isNotEmpty;
    final groupSelected =
        currentScope == 'GROUP' && _hasGroup(c.preferredGroupId);

    return ExmaCalloutCard(
      key: const Key('ocr-scope-selector'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Phạm vi hóa đơn',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ChoiceChip(
                key: const Key('ocr-scope-personal'),
                materialTapTargetSize: MaterialTapTargetSize.padded,
                label: const Text('Cá nhân'),
                selected: currentScope == 'PERSONAL',
                onSelected: (_) {
                  _hideSnackBar(context);
                  c.setPreferredScope('PERSONAL');
                },
              ),
              ChoiceChip(
                key: const Key('ocr-scope-direct'),
                materialTapTargetSize: MaterialTapTargetSize.padded,
                label: const Text('Trực tiếp'),
                selected: currentScope == 'DIRECT',
                onSelected: (_) {
                  _hideSnackBar(context);
                  c.setPreferredScope('DIRECT');
                },
              ),
              if (hasGroups)
                ChoiceChip(
                  key: const Key('ocr-scope-group'),
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  label: const Text('Nhóm'),
                  selected: groupSelected,
                  onSelected: (_) {
                    _hideSnackBar(context);
                    c.setPreferredScope('GROUP',
                        groupId: groupSelected
                            ? c.preferredGroupId
                            : widget.availableGroups.first.id);
                  },
                ),
            ],
          ),
          if (currentScope == 'GROUP' && !groupSelected)
            const Text('Nhóm đã chọn chưa khả dụng. Hãy chọn lại phạm vi.'),
          if (groupSelected) ...[
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              key: const Key('ocr-scope-group-dropdown'),
              initialValue: c.preferredGroupId,
              isExpanded: true,
              decoration: exmaEmbeddedDecoration(labelText: 'Chọn nhóm'),
              items: [
                for (final g in widget.availableGroups)
                  DropdownMenuItem(value: g.id, child: Text(g.name)),
              ],
              onChanged: (groupId) {
                if (groupId != null) {
                  _hideSnackBar(context);
                  c.setPreferredScope('GROUP', groupId: groupId);
                }
              },
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final capturedController = widget.controller;
    final capturedGeneration = _controllerGeneration;
    return ListenableBuilder(
      listenable: capturedController,
      builder: (context, _) {
        final c = capturedController;
        final discrepancy = c.items.isEmpty ? null : c.discrepancyVnd;
        final hasImagePath =
            c.imagePath != null && c.imagePath!.trim().isNotEmpty;
        final selectedGroup = c.preferredScope == 'GROUP'
            ? widget.availableGroups
                .where((g) => g.id == c.preferredGroupId)
                .firstOrNull
            : null;
        final scopeValid = !widget.allowScopeSelection ||
            c.preferredScope != 'GROUP' ||
            selectedGroup != null;
        final requestedMemoryScope = !scopeValid
            ? null
            : widget.resolveMemoryScope == null
                ? widget.memoryScope
                : widget.resolveMemoryScope!(
                    c.preferredScope, c.preferredGroupId);
        final expectedContext = c.preferredScope == 'GROUP'
            ? 'GROUP:${c.preferredGroupId}'
            : c.preferredScope;
        final matchingMemory = expectedContext == null ||
            requestedMemoryScope?.context == expectedContext;
        final effectiveNamespace =
            widget.beneficiaryScopeNamespace ?? requestedMemoryScope?.namespace;
        final scopedParticipants = (!scopeValid ||
                widget.onSaveDraft != null ||
                c.preferredScope == null ||
                c.preferredScope == 'PERSONAL')
            ? const <BillParticipant>[]
            : c.preferredScope == 'GROUP'
                ? (selectedGroup?.members ?? const <BillParticipant>[])
                : widget.availableParticipants;
        final accessPending =
            widget.beneficiaryAccessPending && c.preferredScope != 'PERSONAL';
        final batchEnabled = !accessPending &&
            scopeValid &&
            widget.onSaveDraft == null &&
            (c.preferredScope == 'DIRECT' || c.preferredScope == 'GROUP') &&
            (effectiveNamespace ?? '').trim().isNotEmpty &&
            scopedParticipants.isNotEmpty;
        final canPopRoute = GoRouter.maybeOf(context)?.canPop() ??
            Navigator.of(context).canPop();
        final singleVnd = widget.onSaveDraft == null && !c.ambiguousCurrency;
        final showQuickTotal = singleVnd &&
            (widget.onQuickTotal != null ||
                (widget.allowQuickTotal && canPopRoute));

        void submit(
          OcrApplyPayload Function() buildPayload, {
          required bool quickTotal,
        }) {
          // Block duplicate presses before/without route pop, and reject
          // stale callbacks after controller replacement or disposal.
          final alreadyLocked = quickTotal ? _quickTotalLocked : _applyLocked;
          if (!mounted ||
              !identical(c, widget.controller) ||
              capturedGeneration != _controllerGeneration ||
              alreadyLocked ||
              c.isDisposed ||
              ModalRoute.of(context)?.isCurrent == false) {
            return;
          }
          if (quickTotal ? !c.canQuickTotal : !c.canApply) return;
          final payload = buildPayload();
          if (quickTotal) {
            _quickTotalLocked = true;
          } else {
            _applyLocked = true;
          }
          _hideSnackBar(context);
          try {
            widget.onApply?.call();
            if (payload.quickTotalOnly && widget.onQuickTotal != null) {
              widget.onQuickTotal!(payload);
            } else if (GoRouter.maybeOf(context) != null) {
              context.pop<OcrApplyPayload>(payload);
            } else {
              Navigator.of(context).pop<OcrApplyPayload>(payload);
            }
          } catch (_) {
            if (quickTotal) {
              _quickTotalLocked = false;
            } else {
              _applyLocked = false;
            }
            rethrow;
          }
          if (mounted &&
              (quickTotal ? _quickTotalLocked : _applyLocked) &&
              identical(c, widget.controller) &&
              capturedGeneration == _controllerGeneration &&
              ModalRoute.of(context)?.isCurrent != false) {
            setState(() {});
          }
        }

        return OcrBeneficiaryBatchScope(
          enabled: batchEnabled,
          scopeNamespace: effectiveNamespace,
          scope: c.preferredScope,
          groupId: c.preferredScope == 'GROUP' ? selectedGroup?.id : null,
          allowedParticipants: scopedParticipants,
          itemNames: [
            for (final item in c.items) (item.name ?? '').trim(),
          ],
          categoryCodes: [
            for (final item in c.items) item.suggestedCategoryCode,
          ],
          suggesterOverride: widget.beneficiarySuggester,
          builder: (context, beneficiarySuggestions, activeAllowedIds,
              confirmAccess) {
            final canUseScope = !accessPending &&
                scopeValid &&
                (!batchEnabled || activeAllowedIds.isNotEmpty);
            final activeMemoryScope = canUseScope &&
                    matchingMemory &&
                    requestedMemoryScope?.namespace == effectiveNamespace
                ? requestedMemoryScope
                : null;
            if (!accessPending) {
              c.reconcileBeneficiaries(effectiveNamespace, activeAllowedIds);
            }
            final nameById = <String, String>{
              for (final p in scopedParticipants)
                if (p.id.trim().isNotEmpty) p.id.trim(): p.name.trim(),
            };
            final allowedForPayload =
                (c.preferredScope == 'PERSONAL' || c.preferredScope == null)
                    ? null
                    : activeAllowedIds;

            final applyButton = FilledButton(
              key: const Key('ocr-apply'),
              onPressed: widget.onSaveDraft != null
                  ? (c.canApply && !_applyLocked
                      ? () {
                          if (!mounted ||
                              !identical(c, widget.controller) ||
                              capturedGeneration != _controllerGeneration ||
                              _applyLocked ||
                              c.isDisposed) {
                            return;
                          }
                          _hideSnackBar(context);
                          widget.onSaveDraft!();
                        }
                      : null)
                  : canUseScope && c.canApply && canPopRoute && !_applyLocked
                      ? () => submit(
                            () => c.toApplyPayload(
                              allowedParticipantIds: allowedForPayload,
                            ),
                            quickTotal: false,
                          )
                      : null,
              child: Text(widget.onSaveDraft == null
                  ? 'Xác nhận tiền VND và đưa vào nháp'
                  : 'Xác nhận VND và lưu nháp cá nhân'),
            );

            return BillPage(
              title: 'Kiểm tra hóa đơn',
              actions: [
                TextButton(
                    onPressed: () {
                      _quickTotalLocked = false;
                      _applyLocked = false;
                      _hideSnackBar(context);
                      widget.onCancel();
                    },
                    child: Text(
                        widget.onSaveDraft == null ? 'Hủy OCR' : 'Hàng đợi')),
              ],
              children: [
                Text(
                  c.source.merchantGuess ?? 'Hóa đơn vừa quét',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                if (c.source.purchaseDateGuess != null)
                  Text('Ngày hóa đơn: ${c.source.purchaseDateGuess}'),
                if (c.ambiguousCurrency)
                  const ExmaCalloutCard(
                    child: Text(
                      'Có ký hiệu chưa rõ loại tiền. Đối chiếu số tiền với bản gốc. Nếu là ngoại tệ, hãy hủy OCR và nhập tay.',
                    ),
                  ),
                if (c.items.isNotEmpty)
                  const Text(
                    'Chỉ áp dụng nếu tiền trên hóa đơn là VND. Kiểm tra từng dòng trước khi đưa vào nháp. Hóa đơn chưa được chốt.',
                  )
                else if (showQuickTotal)
                  const Text(
                    'Chỉ áp dụng nếu tiền trên hóa đơn là VND. Kiểm tra tổng tiền trước khi chia nhanh. Hóa đơn chưa được chốt.',
                  ),
                if (accessPending)
                  const Text(
                      'Chưa xác minh được người hưởng. Hãy thử lại từ nháp hoặc chọn phạm vi Cá nhân.'),
                if (!accessPending &&
                    c.items.isNotEmpty &&
                    c.preferredScope == 'DIRECT' &&
                    widget.availableParticipants.length <= 1)
                  const Text(
                      'Bạn có thể gán thêm người hưởng trong nháp sau khi kiểm tra các dòng OCR.'),
                if (widget.allowScopeSelection &&
                    widget.onSaveDraft == null &&
                    (showQuickTotal || c.source.items.isNotEmpty)) ...[
                  const SizedBox(height: 10),
                  _buildScopeSelector(context, c),
                ],
                if (widget.onRetake != null || hasImagePath) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (hasImagePath)
                        OutlinedButton.icon(
                          key: const Key('ocr-view-original'),
                          onPressed: () => Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) =>
                                  ReceiptImageScreen(path: c.imagePath!),
                            ),
                          ),
                          icon: const Icon(Icons.image_outlined, size: 18),
                          label: const Text('Xem ảnh hóa đơn gốc'),
                        ),
                      if (widget.onRetake != null)
                        OutlinedButton.icon(
                          key: const Key('ocr-retake'),
                          onPressed: () {
                            _quickTotalLocked = false;
                            _applyLocked = false;
                            _hideSnackBar(context);
                            widget.onRetake!();
                          },
                          icon:
                              const Icon(Icons.camera_alt_outlined, size: 18),
                          label:
                              const Text('Thử chụp lại hoặc chọn ảnh khác'),
                        ),
                    ],
                  ),
                ],
                if (showQuickTotal ||
                    (singleVnd && c.source.items.isEmpty)) ...[
                  const SizedBox(height: 12),
                  KeyedSubtree(
                    key: ObjectKey(c),
                    child: TextFormField(
                      key: const Key('ocr-quick-total-input'),
                      initialValue: c.quickTotalText,
                      onChanged: c.editQuickTotal,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        labelText: showQuickTotal
                            ? 'Tổng để chia nhanh (VND)'
                            : 'Tổng để nhập tay (VND)',
                        helperText: c.source.printedTotalVnd == null
                            ? 'Chưa rõ tổng in. Hãy đối chiếu với hóa đơn.'
                            : 'Tổng in đọc được là ${formatVnd(c.source.printedTotalVnd!)}.',
                        helperMaxLines: 2,
                        errorText: c.quickTotalText.isNotEmpty &&
                                !_asciiSpacesOnly.hasMatch(c.quickTotalText) &&
                                !c.canQuickTotal
                            ? 'Nhập số nguyên từ 1 đến 1.000.000.000.000 đ.'
                            : null,
                        errorMaxLines: 2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                  if (discrepancy != null && discrepancy != 0)
                    ExmaCalloutCard(
                      accentBar: true,
                      child: Text(
                        'Lệch ${formatVnd(discrepancy.abs())} — Tổng in ${formatVnd(c.source.printedTotalVnd!)} · Dòng đọc được ${formatVnd(c.computedTotalVnd)}',
                        key: const Key('ocr-discrepancy'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: ExmaColors.pastelInk,
                        ),
                      ),
                    ),
                  if (discrepancy == 0)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        'Tổng dòng đã khớp tổng in',
                        style: TextStyle(
                          color: ExmaColors.olive,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  for (var n = 0; n < c.items.length; n++)
                    Builder(
                      builder: (context) {
                        final rawSelected = c.beneficiaryIdsFor(n);
                        final selectedIds = activeAllowedIds.isNotEmpty &&
                                rawSelected.isNotEmpty &&
                                rawSelected.every(activeAllowedIds.contains)
                            ? rawSelected
                            : const <String>[];
                        final suggestion = beneficiarySuggestions[n];
                        final showSuggestion = suggestion != null &&
                            activeAllowedIds.isNotEmpty &&
                            suggestion.beneficiaryIds.isNotEmpty &&
                            suggestion.beneficiaryIds
                                .every(activeAllowedIds.contains) &&
                            !setEquals(
                              selectedIds.toSet(),
                              suggestion.beneficiaryIds.toSet(),
                            );
                        return Card(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () =>
                                _editLine(context, n, activeMemoryScope),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      const ExmaBadgeIcon(
                                        Icons.receipt_long_outlined,
                                        size: 38,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          c.items[n].name ?? 'Thiếu tên món',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Sửa dòng OCR ${n + 1}',
                                        onPressed: () => _editLine(
                                            context, n, activeMemoryScope),
                                        icon: const Icon(Icons.edit_outlined),
                                      ),
                                      IconButton(
                                        tooltip: 'Xóa dòng OCR ${n + 1}',
                                        onPressed: () =>
                                            _deleteLine(context, n),
                                        icon: const Icon(Icons.delete_outline),
                                      ),
                                    ],
                                  ),
                                  if (c.items[n].needsReview ||
                                      c.validatedItem(c.items[n]) == null) ...[
                                    const SizedBox(height: 6),
                                    const Align(
                                      alignment: Alignment.centerLeft,
                                      child: ExmaPillBadge(
                                        'Cần kiểm tra',
                                        backgroundColor: ExmaColors.dangerBg,
                                        textColor: ExmaColors.dangerInk,
                                      ),
                                    ),
                                    if (c.items[n].reviewReasons.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text(
                                          'Lý do: ${c.items[n].reviewReasons.map(_reviewReasonLabel).join(', ')}',
                                          style: const TextStyle(
                                            color: ExmaColors.dangerInk,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    if (c.items[n].rawLine.trim().isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          top: 2,
                                          bottom: 4,
                                        ),
                                        child: Text(
                                          'Dòng gốc: ${c.items[n].rawLine.trim()}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ),
                                  ],
                                  const SizedBox(height: 4),
                                  Text(
                                    'Số lượng: ${c.items[n].quantity ?? '—'} ${c.items[n].unit} · Đơn giá: ${c.items[n].unitPriceVnd == null ? '—' : formatVnd(c.items[n].unitPriceVnd!)}',
                                  ),
                                  Text(
                                    'Phân loại đề xuất: ${categoryLabel(ItemCategory.fromJson(c.items[n].suggestedCategoryCode))}',
                                  ),
                                  if (activeMemoryScope != null &&
                                      (c.items[n].name ?? '')
                                          .trim()
                                          .isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    CorrectionHints(
                                      keyPrefix: 'ocr-line-$n',
                                      scope: activeMemoryScope,
                                      name: c.items[n].name!,
                                      category: ItemCategory.fromJson(
                                        c.items[n].suggestedCategoryCode,
                                      ),
                                      onName: (suggested) =>
                                          c.applyMemoryName(n, suggested),
                                      onCategory: (suggested) =>
                                          c.applyMemoryCategory(n, suggested),
                                    ),
                                  ],
                                  if (selectedIds.isNotEmpty ||
                                      showSuggestion) ...[
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      children: [
                                        if (selectedIds.isNotEmpty)
                                          InputChip(
                                            key: Key(
                                                'ocr-line-$n-selected-beneficiaries'),
                                            avatar: const Icon(
                                              Icons.check_circle_outline,
                                              size: 16,
                                            ),
                                            materialTapTargetSize:
                                                MaterialTapTargetSize.padded,
                                            label: ConstrainedBox(
                                              constraints: const BoxConstraints(
                                                  maxWidth: 240),
                                              child: Text(
                                                'Người hưởng: ${formatBeneficiaryNames(selectedIds, nameById)}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            deleteButtonTooltipMessage:
                                                'Bỏ chọn người hưởng',
                                            onDeleted: () =>
                                                c.clearBeneficiaries(n),
                                          ),
                                        if (showSuggestion)
                                          ActionChip(
                                            key: Key(
                                                'ocr-line-$n-beneficiary-suggestion'),
                                            avatar: const Icon(
                                              Icons.group_outlined,
                                              size: 16,
                                            ),
                                            materialTapTargetSize:
                                                MaterialTapTargetSize.padded,
                                            tooltip: suggestion.reasonText,
                                            label: ConstrainedBox(
                                              constraints: const BoxConstraints(
                                                  maxWidth: 240),
                                              child: Text(
                                                'Gợi ý: ${formatBeneficiaryNames(suggestion.beneficiaryIds, nameById)}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            onPressed: () async {
                                              final item = c.items[n];
                                              final selectionRevision =
                                                  c.selectionRevision;
                                              if (confirmAccess != null &&
                                                  !await confirmAccess()) {
                                                return;
                                              }
                                              if (!mounted ||
                                                  !identical(
                                                      c, widget.controller) ||
                                                  capturedGeneration !=
                                                      _controllerGeneration ||
                                                  c.isDisposed ||
                                                  selectionRevision !=
                                                      c.selectionRevision ||
                                                  n >= c.items.length ||
                                                  !identical(
                                                      item, c.items[n])) {
                                                return;
                                              }
                                              c.applyBeneficiarySuggestion(
                                                n,
                                                suggestion.beneficiaryIds,
                                                allowedParticipantIds:
                                                    activeAllowedIds,
                                              );
                                            },
                                          ),
                                      ],
                                    ),
                                  ],
                                  if (c.totalFor(c.items[n]) != null)
                                    amountRow(
                                        'Thành tiền', c.totalFor(c.items[n])!),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  if (c.items.isEmpty)
                    Text(showQuickTotal
                        ? 'Không có dòng hàng. Kiểm tra tổng tiền trước khi chia nhanh.'
                        : c.source.items.isEmpty
                            ? 'Chưa đọc được món nào. Bạn có thể sao chép tổng rồi hủy OCR để nhập tay.'
                            : 'Không còn dòng hàng. Quay lại để chọn ảnh khác hoặc nhập tay.')
                  else if (c.checkedTotal == null)
                    const Text(
                        'Tổng vượt giới hạn. Hãy kiểm tra lại số lượng và đơn giá.')
                  else
                    ExmaCalloutCard(
                      child: amountRow('Tổng dòng đã đọc', c.computedTotalVnd),
                    ),
                  if (c.items.isNotEmpty && !c.canApply)
                    const Text(
                      'Sửa hoặc xóa các dòng Cần kiểm tra trước khi áp dụng.',
                    ),
                ],
                bottom: canUseScope && showQuickTotal
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          OutlinedButton.icon(
                            key: const Key('ocr-quick-total'),
                            onPressed: c.canQuickTotal && !_quickTotalLocked
                                ? () => submit(
                                      c.toQuickTotalPayload,
                                      quickTotal: true,
                                    )
                                : null,
                            icon: const Icon(Icons.bolt_outlined, size: 18),
                            label: Text(
                              c.canQuickTotal
                                  ? 'Chia nhanh ${formatVnd(c.quickTotalVnd!)}'
                                  : 'Nhập tổng để chia nhanh',
                            ),
                          ),
                          if (c.items.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            applyButton,
                          ],
                        ],
                      )
                    : c.source.items.isEmpty
                        ? null
                        : applyButton,
              );
            },
          );
        },
      );
  }
}
