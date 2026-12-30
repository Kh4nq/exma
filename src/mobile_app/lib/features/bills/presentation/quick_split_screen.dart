import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/domain/vi_text_normalizer.dart';
import '../../../core/session/session_state.dart';
import '../../ocr/application/ocr_providers.dart';
import '../../ocr/application/ocr_review_controller.dart';
import '../../ocr/data/receipt_image_memory_store.dart';
import '../../ocr/presentation/receipt_image_screen.dart';
import '../../smart_ai/image/correcting_receipt_image_picker.dart';
import '../../smart_ai/application/ai_quick_parser_provider.dart';
import '../../smart_ai/domain/quick_expense.dart';
import '../application/bill_editor_controller.dart';
import '../application/bill_providers.dart';
import '../application/bill_refresh.dart';
import '../domain/bill_repository.dart';
import 'bill_item_dialog.dart';
import 'bill_widgets.dart';
import 'pending_draft_exit.dart';

/// Keep receipts in memory and bind the scanner result to its source account.
typedef QuickOcrInput = ({String namespace, OcrApplyPayload payload});

class QuickSplitScreen extends ConsumerStatefulWidget {
  const QuickSplitScreen({super.key, this.initialScope, this.ocr});
  final QuickOcrInput? ocr;
  final String? initialScope;

  @override
  ConsumerState<QuickSplitScreen> createState() => _QuickSplitRouterShellState();
}

class _QuickSplitRouterShellState extends ConsumerState<QuickSplitScreen> {
  late final (AppMode, String?, String, bool) _initialSessionKey;
  bool _ocrInvalidated = false;

  (AppMode, String?, String, bool) _keyOf(SessionState s) =>
      (s.mode, s.userId, s.scopeNamespace, s.sessionExpired);

  void _checkSessionTransition(SessionState next) {
    if (_ocrInvalidated) return;
    if (_keyOf(next) != _initialSessionKey) {
      if (mounted) {
        setState(() => _ocrInvalidated = true);
      } else {
        _ocrInvalidated = true;
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _initialSessionKey = _keyOf(ref.read(billSessionProvider));
  }

  @override
  void didUpdateWidget(covariant QuickSplitScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.ocr, widget.ocr)) {
      _ocrInvalidated = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Listen to both sessionProvider (synchronous A -> logout -> A) and
    // billSessionProvider (tests overriding billSessionProvider directly).
    ref.listen<SessionState>(
      sessionProvider,
      (_, next) => _checkSessionTransition(next),
    );
    ref.listen<SessionState>(
      billSessionProvider,
      (_, next) => _checkSessionTransition(next),
    );
    final session = ref.watch(billSessionProvider);
    final matchesInitial = _keyOf(session) == _initialSessionKey;
    final allowOcr = !_ocrInvalidated &&
        matchesInitial &&
        widget.ocr?.namespace == session.scopeNamespace &&
        !session.sessionExpired;
    return _QuickEntry(
      key: ValueKey((
        session.mode,
        session.userId,
        session.sessionExpired,
        _ocrInvalidated,
      )),
      initialScope: widget.initialScope,
      ocr: allowOcr ? widget.ocr?.payload : null,
    );
  }
}

class _QuickEntry extends ConsumerStatefulWidget {
  const _QuickEntry({super.key, this.initialScope, this.ocr});
  final OcrApplyPayload? ocr;
  final String? initialScope;
  @override
  ConsumerState<_QuickEntry> createState() => _QuickSplitScreenState();
}

enum _Mode { equal, lend, percent }

class _QuickSplitScreenState extends ConsumerState<_QuickEntry> {
  final title = TextEditingController(), amount = TextEditingController();
  final selected = <String>{};
  final percentages = <String, String>{};
  final touched = <String>{};
  bool get manuallySelected => touched.contains('people');
  var mode = _Mode.equal;
  String sentence = '';
  String discount = '', fee = '';
  String? warning, missingPayer;
  final unresolved = <String>{};
  var category = ItemCategory.uncategorized;

  bool fromReceipt = false;
  VoidCallback? releaseReceipt;

  @override
  void initState() {
    super.initState();
    final c = ref.read(quickEditorProvider);
    final payload = widget.ocr;
    if (payload == null) {
      c.applyInitialQuery(initialScope: widget.initialScope);
      selected.add(c.ownerId);
      return;
    }
    final path = payload.imagePath?.trim();
    if (path != null && path.isNotEmpty) {
      final picker = ref.read(receiptImagePickerProvider);
      var released = false;
      releaseReceipt = () {
        if (released ||
            c.busy ||
            c.uncertain != null ||
            c.attachedImagePath == path) {
          return;
        }
        released = true;
        ReceiptImageMemoryStore.releasePickedBytes(path);
        if (picker is CorrectingReceiptImagePicker)
          unawaited(picker.discardCopy(path));
      };
    }
    fromReceipt = c.seedQuickTotal(payload);
    if (!fromReceipt) {
      releaseReceipt?.call();
      releaseReceipt = null;
      selected.add(c.ownerId);
      c.error = 'Chưa áp dụng OCR. Kiểm tra tổng tiền và quyền truy cập nhóm.';
      return;
    }
    title.text = c.title;
    amount.text = payload.printedTotalVnd.toString();
    if (c.scope == 'GROUP') {
      selected.addAll(c.allowedParticipants.map((p) => p.id));
    } else {
      selected.add(c.ownerId);
    }
    refresh(c, notify: false);
  }

  bool _discardFailedReceiptImage(BillEditorController c) {
    final removed = c.clearFailedPendingImage();
    if (removed == null) return false;
    if (removed != c.attachedImagePath) releaseReceipt?.call();
    releaseReceipt = null;
    return true;
  }

  bool _hasUnresolvedImageFailure(BillEditorController c) =>
      c.saved != null && c.imageError != null && c.pendingImagePath != null;

  bool _needsExitDecision(BillEditorController c) =>
      _hasUnresolvedImageFailure(c) ||
      (c.saved != null && c.hasUnsavedChanges);

  bool _exitDialogOpen = false;

  Future<void> _handleSavedDraftExit(
    BillEditorController c, {
    VoidCallback? onProceed,
  }) async {
    if (_exitDialogOpen || c.busy || c.disposed) return;
    _exitDialogOpen = true;
    final draftId = c.saved!.id;
    final pending = c.pendingImagePath;
    bool isCurrent() =>
        mounted &&
        !c.disposed &&
        c.saved?.id == draftId &&
        c.pendingImagePath == pending;
    final fallbackRoute =
        c.session.mode == AppMode.guestOffline ? '/guest-home' : '/home';
    final action = pending == null
        ? 'continue'
        : await showDialog<String>(
            context: context,
            barrierDismissible: false,
            builder: (dialog) => AlertDialog(
              key: const Key('quick-unattached-image-dialog'),
              title: const Text('Ảnh hóa đơn chưa được lưu'),
              content: const Text(
                'Bản nháp đã được lưu nhưng ảnh hóa đơn chưa gắn thành công. '
                'Bạn có thể ở lại, thử lưu lại ảnh, hoặc bỏ ảnh và thoát.',
              ),
              actions: [
                TextButton(
                  key: const Key('quick-image-stay'),
                  onPressed: () => Navigator.pop(dialog, 'stay'),
                  child: const Text('Ở lại'),
                ),
                OutlinedButton(
                  key: const Key('quick-image-dialog-retry'),
                  onPressed: () => Navigator.pop(dialog, 'retry'),
                  child: const Text('Thử lưu ảnh lại'),
                ),
                FilledButton(
                  key: const Key('quick-image-discard-and-exit'),
                  onPressed: () => Navigator.pop(dialog, 'discard'),
                  child: const Text('Bỏ ảnh và thoát'),
                ),
              ],
            ),
          );
    _exitDialogOpen = false;
    if (!isCurrent()) return;
    if (action == 'retry') {
      await c.retryAttachImage();
      if (!mounted || c.disposed) return;
      return;
    }
    if (action == 'discard' || action == 'continue') {
      _exitDialogOpen = true;
      try {
        final leave = await resolveDraftEditsBeforeExit(
          context,
          ref,
          c,
          isCurrent: isCurrent,
          validationError: problem(c),
        );
        if (!leave || !isCurrent()) return;
      } finally {
        _exitDialogOpen = false;
      }
      if (pending != null && !_discardFailedReceiptImage(c)) return;
      if (onProceed != null) {
        onProceed();
      } else if (context.canPop()) {
        context.pop();
      } else {
        context.go(fallbackRoute);
      }
    }
  }

  @override
  void dispose() {
    releaseReceipt?.call();
    title.dispose();
    amount.dispose();
    super.dispose();
  }

  void suggest(BillEditorController c, String text) {
    if (c.locked) return;
    sentence = text;
    final result =
        ref.read(quickExpenseParserProvider).parse(text, knownPeople: [
      for (final p in c.participants)
        if (p.id != c.ownerId) p.name
    ], knownGroups: [
      for (final g in c.groups) g.name
    ]);
    final loan = result.splitHint == QuickExpenseSplitHint.payerLendsAll;
    if (!touched.contains('title')) {
      title.text = result.title ?? (loan ? 'Khoản vay' : '');
      category = ItemCategory.fromJson(result.categoryCode);
    }
    if (!touched.contains('amount'))
      amount.text = result.totalAmountVnd?.toString() ?? '';
    if (!touched.contains('mode')) mode = loan ? _Mode.lend : _Mode.equal;

    final reasons = result.ambiguityReasons;
    final ambiguousPerson =
        reasons.contains(QuickExpenseAmbiguity.ambiguousPersonMatch);
    final groupHint = result.groupNameHint;
    final isGroup = groupHint != null ||
        reasons.contains(QuickExpenseAmbiguity.ambiguousGroupMatch);
    final shared = loan ||
        ambiguousPerson ||
        result.participantNameHints.isNotEmpty ||
        result.payerNameHint != null ||
        result.intent == QuickExpenseIntent.splitExpense ||
        result.intent == QuickExpenseIntent.customSplit ||
        result.intent == QuickExpenseIntent.lendOrBorrow;
    if (!touched.contains('scope')) {
      final matches = c.groups.where((g) =>
          groupHint != null &&
          normalizeVietnameseText(g.name) ==
              normalizeVietnameseText(groupHint));
      c.scope = isGroup && c.session.mode == AppMode.authenticated
          ? 'GROUP'
          : shared || isGroup
              ? 'DIRECT'
              : 'PERSONAL';
      c.groupId =
          c.scope == 'GROUP' && matches.length == 1 ? matches.single.id : null;
    }
    String? resolve(String hint) {
      final matches = c.allowedParticipants.where((p) =>
          p.id != c.ownerId &&
          normalizeVietnameseText(p.name) == normalizeVietnameseText(hint));
      return matches.length == 1 ? matches.single.id : null;
    }

    if (!manuallySelected) {
      selected.clear();
      unresolved.clear();
      if (c.scope == 'GROUP' && result.participantNameHints.isEmpty && !loan) {
        selected.addAll(c.allowedParticipants.map((p) => p.id));
      } else {
        if (c.scope == 'PERSONAL' || result.includeCurrentUserInParticipants)
          selected.add(c.ownerId);
        if (c.scope != 'PERSONAL') {
          for (final hint in result.participantNameHints) {
            final id = resolve(hint);
            if (id == null) {
              unresolved.add(hint);
            } else {
              selected.add(id);
            }
          }
          if (ambiguousPerson ||
              reasons.contains(QuickExpenseAmbiguity.participantCountMismatch))
            unresolved.add('người hưởng');
        }
      }
    }
    if (!touched.contains('payer')) {
      final hint = c.scope == 'PERSONAL' ? null : result.payerNameHint;
      c.payerId = hint == null ? null : resolve(hint);
      missingPayer = c.payerId == null ? hint : null;
    }
    warning = text.trim().isNotEmpty &&
            (result.splitHint == QuickExpenseSplitHint.custom ||
                reasons.contains(QuickExpenseAmbiguity.ambiguousIntent) ||
                reasons.contains(QuickExpenseAmbiguity.inputTruncated))
        ? 'Kiểm tra lại người hưởng và cách chia.'
        : null;
    refresh(c);
  }

  void chooseScope(BillEditorController c, String scope, [BillGroup? group]) {
    // A scope choice is not an explicit choice of people or payer.
    touched.add('scope');
    touched.removeAll(['people', 'payer']);
    c.items = [];
    c.setScope(scope, group: group?.id);
    selected.clear();
    if (scope == 'GROUP') {
      selected.addAll(c.allowedParticipants.map((p) => p.id));
    } else {
      selected.add(c.ownerId);
    }
    c.payerId = null;
    missingPayer = null;
    unresolved.clear();
    mode = _Mode.equal;
    refresh(c);
  }

  void select(BillEditorController c, BillParticipant p, bool add) {
    touched.addAll(['scope', 'people']);
    if (add) {
      selected.add(p.id);
      unresolved.removeWhere((name) =>
          normalizeVietnameseText(name) == normalizeVietnameseText(p.name) ||
          name == 'người hưởng');
    } else {
      selected.remove(p.id);
    }
    refresh(c);
  }

  List<String> beneficiaries(BillEditorController c) => [
        for (final id in selected)
          if (c.scope == 'PERSONAL' ||
              mode != _Mode.lend ||
              id != c.effectivePayerId)
            id
      ];

  // Only explicit edits or parser suggestions change the request. The editor
  // owns both the preview calculation and the immutable snapshot used on retry.
  void refresh(BillEditorController c, {bool notify = true}) {
    if (c.locked) return;
    c.title = title.text.trim();
    c.items = [];
    final price = parseVndInput(amount.text);
    c.discountVnd = discount.isEmpty ? 0 : parseVndInput(discount) ?? -1;
    c.extraFeeVnd = fee.isEmpty ? 0 : parseVndInput(fee) ?? -1;
    final ids = beneficiaries(c);
    final percent = c.scope != 'PERSONAL' && mode == _Mode.percent;
    final weights = {
      for (final id in ids) id: int.tryParse(percentages[id] ?? '') ?? 0
    };
    if (price != null &&
        price <= 1000000000000 &&
        c.title.isNotEmpty &&
        c.title.length <= 200 &&
        c.discountVnd >= 0 &&
        c.extraFeeVnd >= 0 &&
        ids.isNotEmpty &&
        (!percent ||
            (weights.values.every((v) => v > 0 && v <= 100) &&
                weights.values.fold(0, (a, b) => a + b) == 100))) {
      c.items = [
        BillItemInput(
            name: c.title,
            unit: 'phần',
            quantity: ExactQuantity.parse('1'),
            unitPriceVnd: price,
            categoryCode: category,
            beneficiaryIds: ids,
            splitMode: percent ? 'PERCENT' : 'EQUAL',
            beneficiaryWeights: percent ? weights : const {})
      ];
    }
    if (notify) c.changed();
  }

  Map<String, int> nameCounts(List<BillParticipant> people) {
    final counts = <String, int>{};
    for (final p in people) {
      final key = normalizeVietnameseText(p.name);
      counts[key] = (counts[key] ?? 0) + 1;
    }
    return counts;
  }

  String? problem(BillEditorController c) {
    if (c.scope == 'DIRECT') {
      final names = nameCounts(c.allowedParticipants);
      bool duplicate(String id) =>
          id != c.ownerId &&
          (names[normalizeVietnameseText(c.nameOf(id))] ?? 0) > 1;
      if (!manuallySelected && selected.any(duplicate))
        return 'Tên trùng. Chọn lại đúng người hưởng.';
      if (!touched.contains('payer') && duplicate(c.effectivePayerId))
        return 'Tên trùng. Chọn lại đúng người ứng.';
    }
    if (missingPayer != null)
      return 'Chọn người ứng tiền cho “$missingPayer” trong Tùy chọn.';
    if (unresolved.isNotEmpty)
      return 'Chọn đúng người hoặc thêm mới cho ${unresolved.join(", ")}.';
    if (c.scope == 'GROUP' && !c.groups.any((g) => g.id == c.groupId))
      return c.groups.isEmpty ? 'Chưa có nhóm để chia.' : 'Chọn nhóm để chia.';
    final ids = beneficiaries(c);
    if (c.scope == 'DIRECT' &&
        c.effectivePayerId != c.ownerId &&
        !ids.contains(c.effectivePayerId)) {
      return '${c.nameOf(c.effectivePayerId)} không có phần hưởng. Khi chia trực tiếp, người ứng phải là chủ hóa đơn hoặc có phần hưởng.';
    }
    if (c.scope == 'DIRECT' && !ids.any((id) => id != c.ownerId))
      return 'Chọn người hưởng hoặc thêm bạn.';
    if (ids.isEmpty) return 'Chọn ít nhất một người hưởng.';
    if (c.scope != 'PERSONAL' && mode == _Mode.percent) {
      final values = ids.map((id) => int.tryParse(percentages[id] ?? '') ?? 0);
      if (values.any((v) => v <= 0 || v > 100) ||
          values.fold<int>(0, (a, b) => a + b) != 100)
        return 'Mỗi phần phải dương và tổng tỷ lệ phải bằng 100%.';
    }
    if (c.discountVnd < 0 || c.extraFeeVnd < 0)
      return 'Nhập giảm giá và phí bằng số nguyên không âm.';
    if (c.items.isNotEmpty && c.total < 0)
      return 'Tổng sau giảm giá và phí không được âm.';
    if (c.discountVnd > 1000000000000 || c.extraFeeVnd > 1000000000000)
      return 'Giảm giá hoặc phí vượt giới hạn.';
    if (c.title.isEmpty || amount.text.isEmpty)
      return 'Nhập tiêu đề và tổng tiền.';
    if (c.items.isEmpty || !c.canConfirm)
      return 'Kiểm tra tiêu đề, số tiền và phần chia.';
    return warning;
  }

  Future<void> openFullEditor(BillEditorController c) async {
    if (_needsExitDecision(c)) {
      await _handleSavedDraftExit(
        c,
        onProceed: () {
          if (!mounted || c.disposed) return;
          final savedId = c.saved?.id;
          context.pushReplacement(
            savedId != null
                ? '/bills/$savedId/edit'
                : '/bills/new?scope=${c.scope}',
          );
        },
      );
      return;
    }
    if (c.saved != null) {
      context.pushReplacement('/bills/${c.saved!.id}/edit');
      return;
    }
    if ([
          sentence,
          title.text,
          amount.text,
          discount,
          fee,
          ...percentages.values
        ].any((v) => v.trim().isNotEmpty) ||
        touched.isNotEmpty) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Mở hóa đơn chi tiết?'),
          content: const Text('Nội dung ghi nhanh chưa lưu sẽ bị xóa.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dialog, false),
                child: const Text('Tiếp tục ghi nhanh')),
            FilledButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: const Text('Bỏ và mở')),
          ],
        ),
      );
      if (discard != true || !mounted || c.disposed || c.locked) return;
    }
    context.pushReplacement('/bills/new?scope=${c.scope}');
  }

  Future<void> save(BillEditorController c) async {
    if (c.busy || c.disposed) return;
    FocusScope.of(context).unfocus();
    if (c.uncertain != null) {
      await c.checkStatus();
    } else if (problem(c) == null) {
      await c.submit(confirm: true);
    }
    if (!mounted || c.disposed || c.saved == null) return;
    invalidateBillViews(ref,
        confirmed: c.confirmed != null, billId: c.saved!.id);
    if (c.confirmed != null)
      context.pushReplacement('/bills/${c.confirmed!.id}');
  }

  @override
  Widget build(BuildContext context) {
    final c = ref.watch(quickEditorProvider);
    // Retry after cache delivery without modifying providers during build.
    ref.listen(quickEditorProvider.select((e) => (e.participants, e.groups)),
        (_, next) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted ||
            c.disposed ||
            c.locked ||
            c.saved != null ||
            c.groupId != null ||
            manuallySelected ||
            sentence.trim().isEmpty ||
            next != (c.participants, c.groups)) return;
        if (unresolved.isNotEmpty ||
            missingPayer != null ||
            c.scope == 'GROUP' ||
            !c.canConfirm) {
          suggest(c, sentence);
        }
      });
    });
    final people = c.allowedParticipants;
    final issue = problem(c);
    final retry = c.uncertain != null;
    final shared = c.scope != 'PERSONAL';
    final counts = nameCounts(people);
    String label(BillParticipant p) {
      if (p.id == c.ownerId) return c.ownerName;
      if (counts[normalizeVietnameseText(p.name)] == 1) return p.name;
      final suffix = p.id.length > 6 ? p.id.substring(p.id.length - 6) : p.id;
      return '${p.name} · $suffix';
    }

    final labels = {for (final p in people) p.id: label(p)};
    String name(String id) => labels[id] ?? c.nameOf(id);
    Widget field(String key, String labelText, ValueChanged<String> change,
            {TextEditingController? controller,
            String? hint,
            bool money = true,
            String? initial}) =>
        TextFormField(
            key: ValueKey(key),
            controller: controller,
            initialValue: initial,
            keyboardType: money ? TextInputType.number : TextInputType.text,
            textInputAction: TextInputAction.done,
            onChanged: change,
            decoration: InputDecoration(
                labelText: labelText,
                hintText: hint,
                filled: true,
                fillColor: Colors.white));
    Widget row(String text, int value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          Expanded(child: Text(text)),
          const SizedBox(width: 8),
          Flexible(
              child: Text(formatVnd(value),
                  style: const TextStyle(fontWeight: FontWeight.w700)))
        ]));
    const gap = SizedBox(height: 14);
    const heading = TextStyle(
        fontSize: 15, fontWeight: FontWeight.w700, color: ExmaColors.olive);
    final needsDecision = _needsExitDecision(c);
    return PopScope(
        canPop: !c.busy && !retry && !needsDecision,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop || c.busy || retry) return;
          if (_needsExitDecision(c)) {
            _handleSavedDraftExit(c);
          }
        },
        child: BillPage(
            title: 'Ghi nhanh',
            fallbackRoute: c.session.mode == AppMode.guestOffline
                ? '/guest-home'
                : '/home',
            onBack: needsDecision
                ? () {
                    if (!c.busy && !retry) {
                      _handleSavedDraftExit(c);
                    }
                  }
                : null,
            actions: [
              IconButton(
                  key: const Key('quick-full-editor'),
                  tooltip: 'Mở hóa đơn chi tiết',
                  onPressed: c.locked ? null : () => openFullEditor(c),
                  icon: const Icon(Icons.receipt_long_outlined))
            ],
            children: [
              AbsorbPointer(
                  absorbing: c.locked,
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        gap,
                        if (fromReceipt)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.receipt_long_outlined),
                            title: const Text('Tổng tiền từ hóa đơn'),
                            subtitle: Text(formatDateVi(c.purchaseDate)),
                            trailing: (c.pendingImagePath ??
                                        c.attachedImagePath) ==
                                    null
                                ? null
                                : IconButton(
                                    tooltip: 'Xem ảnh hóa đơn',
                                    icon: const Icon(Icons.image_outlined),
                                    onPressed: () => Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                            builder: (_) => ReceiptImageScreen(
                                                path: c.pendingImagePath ??
                                                    c.attachedImagePath!))),
                                  ),
                          )
                        else
                          field('quick-entry', 'Nhập một câu',
                              (v) => suggest(c, v),
                              hint: 'Lẩu 480k chia Bình Chi', money: false),
                        gap,
                        Row(children: [
                          Expanded(
                              child: field('quick-title', 'Tiêu đề', (v) {
                            touched.add('title');
                            refresh(c);
                          }, controller: title, money: false)),
                          const SizedBox(width: 10),
                          Expanded(
                              child:
                                  field('quick-amount', 'Tổng tiền (đ)', (v) {
                            touched.add('amount');
                            refresh(c);
                          }, controller: amount))
                        ]),
                        gap,
                        Wrap(spacing: 6, children: [
                          for (final s in [
                            'PERSONAL',
                            'DIRECT',
                            if (c.session.mode == AppMode.authenticated) 'GROUP'
                          ])
                            ChoiceChip(
                                label: Text(
                                    s == 'DIRECT' ? 'Bạn bè' : scopeLabel(s)),
                                selected: c.scope == s,
                                showCheckmark: false,
                                onSelected: (_) {
                                  if (c.scope != s) chooseScope(c, s);
                                })
                        ]),
                        if (c.scope == 'GROUP')
                          Wrap(spacing: 6, children: [
                            for (final g in c.groups)
                              ChoiceChip(
                                  label: Text(g.name),
                                  selected: c.groupId == g.id,
                                  onSelected: (_) {
                                    if (g.id != c.groupId)
                                      chooseScope(c, 'GROUP', g);
                                  })
                          ]),
                        if (shared) ...[
                          gap,
                          const Text('Người hưởng', style: heading),
                          Wrap(spacing: 6, children: [
                            for (final p in people)
                              if (mode != _Mode.lend ||
                                  p.id != c.effectivePayerId)
                                FilterChip(
                                    key: ValueKey('person-${p.id}'),
                                    label: Text(label(p)),
                                    selected: selected.contains(p.id),
                                    onSelected: (v) => select(c, p, v))
                          ]),
                          if (c.scope == 'DIRECT')
                            DirectParticipantAdder(
                                editor: c, onAdded: (p) => select(c, p, true)),
                          if (unresolved.isNotEmpty &&
                              selected.any((id) => id != c.ownerId))
                            TextButton(
                                onPressed: () {
                                  unresolved.clear();
                                  touched.addAll(['people', 'scope']);
                                  refresh(c);
                                },
                                child: const Text('Dùng danh sách đã chọn')),
                          gap,
                          const Text('Cách chia', style: heading),
                          Wrap(spacing: 6, children: [
                            for (final m in _Mode.values)
                              ChoiceChip(
                                  label: Text(
                                      ['Chia đều', 'Họ nợ hết', '%'][m.index]),
                                  showCheckmark: false,
                                  selected: mode == m,
                                  onSelected: (_) {
                                    mode = m;
                                    touched.add('mode');
                                    warning = null;
                                    refresh(c);
                                  })
                          ]),
                          if (mode == _Mode.percent)
                            for (final id in beneficiaries(c))
                              Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: field('percent-$id', '${name(id)} (%)',
                                      (v) {
                                    percentages[id] = v;
                                    refresh(c);
                                  }, initial: percentages[id])),
                        ],
                        ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            title: const Text('Tùy chọn', style: heading),
                            subtitle: Text(
                                '${name(c.effectivePayerId)} ứng • Giảm giá, VAT/phí'),
                            children: [
                              if (shared)
                                Wrap(spacing: 6, children: [
                                  for (final p in people)
                                    ChoiceChip(
                                        label: Text('${label(p)} ứng'),
                                        selected: c.effectivePayerId == p.id &&
                                            missingPayer == null,
                                        onSelected: (_) {
                                          touched.addAll(['payer', 'scope']);
                                          missingPayer = null;
                                          c.payerId = p.id;
                                          refresh(c);
                                        })
                                ]),
                              gap,
                              field('quick-discount', 'Giảm giá (đ)', (v) {
                                discount = v;
                                refresh(c);
                              }, initial: discount),
                              gap,
                              field('quick-fee', 'VAT/phí (đ)', (v) {
                                fee = v;
                                refresh(c);
                              }, initial: fee),
                              gap
                            ]),
                        if (warning != null)
                          TextButton(
                              onPressed: () {
                                warning = null;
                                refresh(c);
                              },
                              child: const Text('Đã kiểm tra cách chia')),
                        if (issue == null)
                          Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20)),
                              child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    const Text('Xem trước', style: heading),
                                    if (c.discountVnd > 0 ||
                                        c.extraFeeVnd > 0) ...[
                                      row('Tạm tính', c.subtotal),
                                      row('Giảm giá', -c.discountVnd),
                                      row('VAT/phí', c.extraFeeVnd)
                                    ],
                                    row('${name(c.effectivePayerId)} ứng',
                                        c.total),
                                    const Divider(),
                                    for (final e in c.consumed.entries)
                                      row(
                                          e.key == c.effectivePayerId
                                              ? 'Phần của ${name(e.key)}'
                                              : '${name(e.key)} trả ${name(c.effectivePayerId)}',
                                          e.value),
                                    if (!shared)
                                      const Text('Không phát sinh nợ'),
                                  ])),
                      ]))
            ],
            bottom: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (c.imageError != null)
                    ExmaCalloutCard(
                      key: const Key('quick-image-error'),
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
                                  key: const Key('quick-retry-image'),
                                  onPressed: c.busy
                                      ? null
                                      : () => c.retryAttachImage(),
                                  child: const Text('Thử lưu ảnh lại'),
                                ),
                                TextButton(
                                  key: const Key('quick-discard-failed-image'),
                                  onPressed: c.busy
                                      ? null
                                      : () => _discardFailedReceiptImage(c),
                                  child: const Text('Bỏ ảnh và tiếp tục'),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  if (!c.busy && (c.error != null || issue != null || retry))
                    Text(
                        c.error ??
                            (retry
                                ? 'Chưa rõ kết quả. Kiểm tra trước khi gửi lại.'
                                : issue!),
                        style: const TextStyle(color: ExmaColors.olive)),
                  if (retry && !c.busy)
                    TextButton(
                        onPressed: () {
                          invalidateBillViews(ref,
                              confirmed: true, billId: c.saved?.id);
                          context.go('/bills');
                        },
                        child: const Text('Về kho kiểm tra hóa đơn')),
                  if (c.saved != null &&
                      !c.locked &&
                      !(c.imageError != null && c.pendingImagePath != null))
                    TextButton(
                        onPressed: () => openFullEditor(c),
                        child: const Text('Mở bản nháp đã lưu')),
                  if (issue == null && !c.busy) row('Tổng cộng', c.total),
                  FilledButton(
                      key: const Key('quick-save'),
                      onPressed: !c.busy && (retry || issue == null)
                          ? () => save(c)
                          : null,
                      child: Text(c.busy
                          ? 'Đang lưu…'
                          : retry
                              ? 'Kiểm tra kết quả'
                              : 'Lưu & chốt ngay'))
                ])));
  }
}
