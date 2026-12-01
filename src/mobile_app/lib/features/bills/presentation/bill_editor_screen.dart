import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../groups/application/group_providers.dart';
import '../../ocr/application/ocr_review_controller.dart';
import '../../settlement/application/settlement_providers.dart';
import '../application/bill_editor_controller.dart';
import '../application/bill_providers.dart';
import '../domain/bill_repository.dart';
import 'bill_item_dialog.dart';
import 'bill_widgets.dart';

class BillEditorScreen extends ConsumerStatefulWidget {
  final String draftId;
  final String? initialScope;
  final String? initialGroupId;

  const BillEditorScreen({
    super.key,
    this.draftId = 'new',
    this.initialScope,
    this.initialGroupId,
  });

  @override
  ConsumerState<BillEditorScreen> createState() => _BillEditorScreenState();
}

class _BillEditorScreenState extends ConsumerState<BillEditorScreen> {
  final form = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _merchantCtrl = TextEditingController();
  final _dateCtrl = TextEditingController();
  bool _guestParticipantsLoaded = false;
  bool _seededInitialQuery = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _merchantCtrl.dispose();
    _dateCtrl.dispose();
    super.dispose();
  }

  void _syncControllers(BillEditorController c) {
    if (_titleCtrl.text != c.title) {
      _titleCtrl.text = c.title;
    }
    if (_merchantCtrl.text != c.merchantName) {
      _merchantCtrl.text = c.merchantName;
    }
    if (_dateCtrl.text != c.purchaseDate) {
      _dateCtrl.text = c.purchaseDate;
    }
  }

  void _setQuickDate(BillEditorController c, DateTime target) {
    final yyyy = target.year.toString().padLeft(4, '0');
    final mm = target.month.toString().padLeft(2, '0');
    final dd = target.day.toString().padLeft(2, '0');
    final formatted = '$yyyy-$mm-$dd';
    _dateCtrl.text = formatted;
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
    final parsed = DateTime.tryParse(c.purchaseDate.trim());
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: parsed ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
    );
    if (picked == null || !mounted) return;
    _setQuickDate(c, picked);
  }

  Future<void> _openOcrScanner(
    BillEditorController c, {
    bool autoTitleIfEmpty = false,
  }) async {
    final result = await context.push<Object?>('/bills/${widget.draftId}/ocr');
    if (!mounted || result == null) return;
    final applied = switch (result) {
      OcrApplyPayload p => c.applyOcrPayload(p),
      List<BillItemInput> items => c.appendOcrItems(items),
      _ => false,
    };
    if (!applied) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Nháp đã thay đổi trạng thái. Chưa áp dụng kết quả OCR.',
          ),
        ),
      );
      return;
    }
    if (autoTitleIfEmpty && c.title.trim().isEmpty) {
      c.title = c.merchantName.trim().isNotEmpty
          ? 'Hóa đơn ${c.merchantName.trim()}'
          : 'Hóa đơn mới';
      c.changed();
    }
    _syncControllers(c);
  }

  void _navigateToConfirmedBill(String billId) {
    if (context.canPop()) {
      context.pushReplacement('/bills/$billId');
    } else {
      context.go('/bills/$billId');
    }
  }

  Future<void> submit(BillEditorController c, bool confirm) async {
    await c.submit(confirm: confirm);
    if (!mounted) return;
    if (c.confirmed != null) {
      ref.invalidate(billListProvider);
      ref.invalidate(unfilteredBillListProvider);
      ref.invalidate(myPersonalDebtsProvider);
      ref.invalidate(debtsSummaryProvider);
      _navigateToConfirmedBill(c.confirmed!.id);
    } else if (c.uncertain == null && c.error == null && c.saved != null) {
      ref.invalidate(billListProvider);
      ref.invalidate(unfilteredBillListProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã lưu bản nháp')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = ref.watch(billEditorProvider(widget.draftId));
    if (widget.draftId == 'new' &&
        !_seededInitialQuery &&
        (widget.initialScope != null || widget.initialGroupId != null)) {
      _seededInitialQuery = true;
      c.applyInitialQuery(
        initialScope: widget.initialScope,
        initialGroupId: widget.initialGroupId,
      );
    }
    _syncControllers(c);
    if (c.session.isGuest && !_guestParticipantsLoaded) {
      Future.microtask(() => _hydrateGuestParticipantsIfNeeded(c));
    }

    if (c.loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (c.loadFailed) {
      return BillPage(
        title: 'Không mở được bản nháp',
        children: [
          Text(c.error ?? 'Không tải được dữ liệu'),
          FilledButton(
            onPressed: () => c.load(widget.draftId),
            child: const Text('Tải lại bản nháp'),
          ),
        ],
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
          bottom: FilledButton(
            onPressed: c.busy
                ? null
                : () async {
                    await c.checkStatus();
                    if (!context.mounted) return;
                    if (c.confirmed != null) {
                      ref.invalidate(billListProvider);
                      ref.invalidate(unfilteredBillListProvider);
                      _navigateToConfirmedBill(c.confirmed!.id);
                    }
                  },
            child: Text(c.busy ? 'Đang kiểm tra…' : 'Kiểm tra trạng thái'),
          ),
        ),
      );
    }

    final safeGroupId =
        c.groups.any((g) => g.id == c.groupId) ? c.groupId : null;
    final dateHelper = RegExp(r'^\d{4}-\d{2}-\d{2}$')
            .hasMatch(c.purchaseDate.trim())
        ? 'Hiển thị: ${formatDateVi(c.purchaseDate.trim())}'
        : null;

    return PopScope(
      canPop: !c.busy,
      child: BillPage(
        title: widget.draftId == 'new' ? 'Thêm hóa đơn' : 'Sửa bản nháp',
        bottom: Row(
          children: [
            if (c.step > 0)
              TextButton(
                onPressed: c.locked ? null : () => setState(() => c.step--),
                child: const Text('Quay lại'),
              ),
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
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: (c.step + 1) / 3,
            minHeight: 5,
            borderRadius: BorderRadius.circular(10),
          ),
          const SizedBox(height: 18),
          if (c.error != null)
            Padding(
              padding: const EdgeInsets.all(10),
              child: Text(
                c.error!,
                style: const TextStyle(color: Colors.red),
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
                      OutlinedButton.icon(
                        key: const Key('step0-scan-receipt'),
                        onPressed: c.locked
                            ? null
                            : () => _openOcrScanner(c, autoTitleIfEmpty: true),
                        icon: const Icon(Icons.document_scanner_outlined),
                        label: const Text('Quét hóa đơn tự điền'),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        key: const Key('bill-title'),
                        controller: _titleCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Tên hóa đơn',
                        ),
                        validator: (v) => (v ?? '').trim().isEmpty
                            ? 'Nhập tên hóa đơn'
                            : null,
                        onChanged: (v) {
                          c.title = v;
                          c.changed();
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        key: const Key('bill-merchant'),
                        controller: _merchantCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Cửa hàng (không bắt buộc)',
                        ),
                        onChanged: (v) {
                          c.merchantName = v;
                          c.changed();
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        key: const Key('bill-date'),
                        controller: _dateCtrl,
                        decoration: InputDecoration(
                          labelText: 'Ngày mua (YYYY-MM-DD)',
                          helperText: dateHelper,
                          suffixIcon: IconButton(
                            key: const Key('pick-bill-date'),
                            tooltip: 'Chọn ngày mua',
                            onPressed: c.locked
                                ? null
                                : () => _pickPurchaseDate(c),
                            icon: const Icon(Icons.calendar_today_outlined),
                          ),
                        ),
                        validator: (v) => v != null &&
                                RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(v) &&
                                DateTime.tryParse(v)
                                        ?.toIso8601String()
                                        .substring(0, 10) ==
                                    v
                            ? null
                            : 'Ngày không hợp lệ',
                        onChanged: (v) {
                          c.purchaseDate = v;
                          c.purchaseDateEdited = true;
                          c.changed();
                        },
                      ),
                      const SizedBox(height: 6),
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
                      billCard(
                        Row(
                          children: [
                            const Icon(Icons.lock_outline),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Người ứng: ${c.ownerName}\nChủ hóa đơn ứng toàn bộ trong MVP',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Text(
                        'Phạm vi',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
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
                                FilledButton.tonalIcon(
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
                                  label: const Text('Tạo nhóm mới'),
                                ),
                              ],
                            ),
                          )
                        else
                          DropdownButtonFormField<String>(
                            key: ValueKey('${c.groups.length}-$safeGroupId'),
                            initialValue: safeGroupId,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Nhóm',
                            ),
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
                      ],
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
                    if (c.scope == 'DIRECT')
                      DirectParticipantAdder(editor: c),
                    if (c.scope == 'GROUP' && !c.session.isGuest) ...[
                      FilledButton.tonalIcon(
                        key: const Key('editor-open-claims'),
                        onPressed: c.locked ||
                                c.items.isEmpty ||
                                c.groupId == null
                            ? null
                            : () async {
                                if (c.saved == null) {
                                  if (c.title.trim().isEmpty) {
                                    setState(() => c.step = 0);
                                    form.currentState?.validate();
                                    return;
                                  }
                                  await submit(c, false);
                                  if (!context.mounted || c.saved == null) {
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
                        label: const Text(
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
                    for (var i = 0; i < c.items.length; i++)
                      Card(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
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
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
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
                                      onPressed: () => c.removeItem(i),
                                      icon: const Icon(Icons.delete_outline),
                                    ),
                                  ],
                                ),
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
                                      : c.items[i].beneficiaryIds
                                          .map(c.nameOf)
                                          .join(', '),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    OutlinedButton.icon(
                      key: const Key('add-item'),
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (_) => BillItemDialog(editor: c),
                      ),
                      icon: const Icon(Icons.add),
                      label: const Text('Thêm món'),
                    ),
                    amountRow('Tổng hóa đơn', c.total),
                  ],
                ),
              _ => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    billCard(
                      Column(
                        children: [
                          Text(
                            c.title,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          amountRow('Tổng hóa đơn', c.total),
                          Text(
                            'Người ứng: ${c.ownerName} • ${scopeLabel(c.scope)}',
                          ),
                        ],
                      ),
                    ),
                    billCard(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Phần sử dụng',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          for (final e in c.consumed.entries)
                            amountRow(c.nameOf(e.key), e.value),
                          const Divider(),
                          amountRow(
                            'Phần tự dùng • không tạo tự nợ',
                            c.consumed[c.ownerId] ?? 0,
                          ),
                        ],
                      ),
                    ),
                    billCard(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Khoản cần trả cho ${c.ownerName}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (c.consumed.entries
                              .where(
                                (e) => e.key != c.ownerId && e.value > 0,
                              )
                              .isEmpty)
                            const Text('Không phát sinh nợ'),
                          for (final e in c.consumed.entries.where(
                            (e) => e.key != c.ownerId && e.value > 0,
                          ))
                            amountRow(
                              '${c.nameOf(e.key)} trả ${c.ownerName}',
                              e.value,
                            ),
                        ],
                      ),
                    ),
                    if (c.hasBlockingOpenClaims)
                      billCard(
                        Column(
                          key: const Key('editor-open-claims-warning'),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Đợt khai phần nhóm vẫn đang mở. Vui lòng đóng thu thập khai phần trước khi chốt hóa đơn.',
                              style: TextStyle(
                                color: Color(0xFF8C2D19),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 10),
                            FilledButton.tonalIcon(
                              key: const Key('step2-open-claims'),
                              onPressed: c.locked || c.saved == null
                                  ? null
                                  : () async {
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
                              label: const Text(
                                'Mở trang khai phần để đóng',
                              ),
                            ),
                          ],
                        ),
                      )
                    else if (!c.canConfirm)
                      const Text(
                        'Cần ít nhất một món và mỗi món có người hưởng hợp lệ; tổng phần chia phải khớp tổng hóa đơn.',
                        style: TextStyle(color: Colors.red),
                      ),
                    const Text(
                      'Phần dư 1 đ được gán theo ID chữ thường tăng dần, không phụ thuộc người ứng.',
                    ),
                  ],
                ),
            },
          ),
          TextButton(
            onPressed: c.locked
                ? null
                : () {
                    if (c.step == 0 &&
                        !(form.currentState?.validate() ?? false)) {
                      return;
                    }
                    submit(c, false);
                  },
            child: const Text('Lưu bản nháp'),
          ),
        ],
      ),
    );
  }
}
