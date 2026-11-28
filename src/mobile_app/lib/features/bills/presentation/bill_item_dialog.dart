import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/domain/bill_splitter.dart';
import '../../smart_ai/domain/suggestions.dart';
import '../application/bill_editor_controller.dart';
import '../application/bill_providers.dart';
import '../domain/bill_repository.dart';
import 'bill_widgets.dart';

class BillItemDialog extends ConsumerStatefulWidget {
  final BillEditorController editor;
  final int? index;
  const BillItemDialog({super.key, required this.editor, this.index});
  @override
  ConsumerState<BillItemDialog> createState() => _BillItemDialogState();
}

class _BillItemDialogState extends ConsumerState<BillItemDialog> {
  final name = TextEditingController(),
      price = TextEditingController(),
      quantity = TextEditingController(text: '1'),
      unit = TextEditingController(text: 'phần');
  ItemCategory category = ItemCategory.uncategorized;
  bool manualCategory = false, suggesting = false;
  List<String> ids = [];
  BeneficiarySuggestion? suggestion;
  String? suggestionMessage;
  int revision = 0;
  bool attempted = false;
  BillItemInput? get value {
    try {
      if (!RegExp(r'^\d+$').hasMatch(price.text)) return null;
      return BillItemInput(
          name: name.text,
          unit: unit.text,
          unitPriceVnd: int.parse(price.text),
          quantity: ExactQuantity.parse(quantity.text),
          categoryCode: category,
          beneficiaryIds: ids);
    } catch (_) {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    final i = widget.index == null ? null : widget.editor.items[widget.index!];
    if (i != null) {
      name.text = i.name;
      price.text = i.unitPriceVnd.toString();
      quantity.text = i.quantity.toString();
      unit.text = i.unit;
      category = i.categoryCode;
      ids = [...i.beneficiaryIds];
      manualCategory = true;
    } else if (widget.editor.scope == 'PERSONAL') {
      ids = [widget.editor.ownerId];
    }
  }

  @override
  void dispose() {
    name.dispose();
    price.dispose();
    quantity.dispose();
    unit.dispose();
    super.dispose();
  }

  Future<void> suggest() async {
    final current = ++revision;
    setState(() {
      suggesting = true;
      suggestion = null;
      suggestionMessage = null;
    });
    try {
      final result = await ref.read(beneficiarySuggesterProvider).suggest(
          itemName: name.text,
          scopeNamespace: widget.editor.session.scopeNamespace,
          groupId: widget.editor.groupId,
          allowedParticipantIds:
              widget.editor.allowedParticipants.map((p) => p.id).toList());
      if (!mounted || current != revision) return;
      setState(() {
        suggestion = result;
        suggestionMessage = result == null ? 'Chưa có gợi ý từ lịch sử' : null;
      });
    } catch (_) {
      if (mounted && current == revision)
        setState(() => suggestionMessage =
            'Chưa tải được gợi ý. Bạn có thể chọn người hưởng.');
    } finally {
      if (mounted && current == revision) {
        setState(() => suggesting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    void invalidateSuggestion() {
      revision++;
      setState(() {
        suggestion = null;
        suggestionMessage = null;
        suggesting = false;
      });
    }

    // A displayed or pending suggestion belongs to the current source only.
    // Session/repository changes leave manual choices untouched.
    ref.listen<BeneficiarySuggester>(
        beneficiarySuggesterProvider, (_, __) => invalidateSuggestion(),
        onError: (_, __) => invalidateSuggestion());
    final item = value;
    final shares = item == null || ids.isEmpty
        ? <String, int>{}
        : splitAmountVnd(lineTotalVnd: item.lineTotalVnd, beneficiaryIds: ids);
    return AlertDialog(
        title: Text(widget.index == null ? 'Thêm món' : 'Sửa món'),
        content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                  TextField(
                      key: const Key('item-name'),
                      controller: name,
                      decoration: const InputDecoration(labelText: 'Tên món'),
                      onChanged: (v) {
                        revision++;
                        suggestion = null;
                        suggestionMessage = null;
                        suggesting = false;
                        if (!manualCategory) {
                          try {
                            category = ItemCategory.fromJson(ref
                                .read(categoryClassifierProvider)
                                .classify(v)
                                .categoryCode);
                          } catch (_) {
                            category = ItemCategory.uncategorized;
                          }
                        }
                        setState(() {});
                      }),
                  const SizedBox(height: 12),
                  TextField(
                      key: const Key('item-price'),
                      controller: price,
                      keyboardType:
                          const TextInputType.numberWithOptions(signed: true),
                      decoration: const InputDecoration(
                          labelText: 'Đơn giá (VND nguyên)'),
                      onChanged: (_) => setState(() {})),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                        child: TextField(
                            key: const Key('item-quantity'),
                            controller: quantity,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration:
                                const InputDecoration(labelText: 'Số lượng'),
                            onChanged: (_) => setState(() {}))),
                    const SizedBox(width: 12),
                    Expanded(
                        child: TextField(
                            key: const Key('item-unit'),
                            controller: unit,
                            decoration:
                                const InputDecoration(labelText: 'Đơn vị'),
                            onChanged: (_) => setState(() {})))
                  ]),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<ItemCategory>(
                      key: ValueKey(category),
                      initialValue: category,
                      decoration: const InputDecoration(labelText: 'Phân loại'),
                      items: [
                        for (final c in ItemCategory.values)
                          DropdownMenuItem(
                              value: c, child: Text(categoryLabel(c)))
                      ],
                      onChanged: (v) => setState(() {
                            manualCategory = true;
                            category = v!;
                          })),
                  if (item == null && (attempted || price.text.isNotEmpty))
                    const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: Text(
                            'Tên và đơn vị không được rỗng; giá phải nguyên không âm; số lượng dương tối đa 4 số lẻ và thành tiền phải nguyên VND.',
                            style: TextStyle(color: Colors.red))),
                  if (item != null) amountRow('Thành tiền', item.lineTotalVnd),
                  const Divider(),
                  const Text('Ai dùng món này?',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  if (widget.editor.scope == 'PERSONAL')
                    const Text(
                        'Cá nhân: chỉ chủ hóa đơn sử dụng, không tạo nợ.'),
                  for (final p in widget.editor.allowedParticipants)
                    CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(p.name),
                        subtitle: shares.containsKey(p.id)
                            ? Text(formatVnd(shares[p.id]!))
                            : null,
                        value: ids.contains(p.id),
                        onChanged: widget.editor.scope == 'PERSONAL'
                            ? null
                            : (v) => setState(() {
                                  ids = [...ids];
                                  if (v == true) {
                                    ids.add(p.id);
                                  } else {
                                    ids.remove(p.id);
                                  }
                                })),
                  if (item != null &&
                      ids.isNotEmpty &&
                      item.lineTotalVnd % ids.length != 0)
                    const Text(
                        'Đồng dư 1 đ được gán theo ID tăng dần, độc lập người ứng.'),
                  if (widget.editor.scope != 'PERSONAL')
                    OutlinedButton(
                        onPressed: suggesting ? null : suggest,
                        child: Text(suggesting
                            ? 'Đang tìm gợi ý…'
                            : 'Gợi ý người hưởng')),
                  if (suggestionMessage != null) Text(suggestionMessage!),
                  if (suggestion != null) ...[
                    Text(suggestion!.reasonText),
                    TextButton(
                        onPressed: () {
                          final allowed = widget.editor.allowedParticipants
                              .map((p) => p.id)
                              .toSet();
                          setState(() => ids = suggestion!.beneficiaryIds
                              .where(allowed.contains)
                              .toSet()
                              .toList());
                        },
                        child: const Text('Dùng gợi ý'))
                  ],
                ]))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy')),
          FilledButton(
              key: const Key('save-item'),
              onPressed: item == null
                  ? null
                  : () {
                      widget.editor.putItem(item, index: widget.index);
                      Navigator.pop(context);
                    },
              child: const Text('Lưu món'))
        ]);
  }
}
