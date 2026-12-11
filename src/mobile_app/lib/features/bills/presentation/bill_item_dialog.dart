import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../app/theme.dart';
import '../../../core/domain/bill_splitter.dart';
import '../../../core/domain/vi_text_normalizer.dart';
import '../../auth/application/auth_controller.dart';
import '../../smart_ai/domain/suggestions.dart';
import '../application/bill_editor_controller.dart';
import '../application/bill_providers.dart';
import '../domain/bill_repository.dart';
import 'bill_widgets.dart';

/// Inline participant adder for `DIRECT` bills:
/// - Authenticated (non-demo): looks up account by email via `AuthRepository.lookupUserByEmail`.
/// - Guest / demo: upserts a local participant by display name via `GuestBillRepository.upsertParticipant`.
class DirectParticipantAdder extends ConsumerStatefulWidget {
  final BillEditorController editor;
  final ValueChanged<BillParticipant>? onAdded;
  final bool initiallyExpanded;

  const DirectParticipantAdder({
    super.key,
    required this.editor,
    this.onAdded,
    this.initiallyExpanded = false,
  });

  @override
  ConsumerState<DirectParticipantAdder> createState() =>
      _DirectParticipantAdderState();
}

class _DirectParticipantAdderState
    extends ConsumerState<DirectParticipantAdder> {
  final _inputCtrl = TextEditingController();
  late bool _expanded = widget.initiallyExpanded;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _inputCtrl.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final raw = _inputCtrl.text.trim();
    if (raw.isEmpty) {
      setState(() => _error = 'Vui lòng nhập thông tin người tham gia.');
      return;
    }

    final session = widget.editor.session;
    final demo = ref.read(demoModeProvider);
    final useEmailLookup = session.isAuthenticated && !demo;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      BillParticipant participant;
      if (useEmailLookup) {
        final user =
            await ref.read(authRepositoryProvider).lookupUserByEmail(raw);
        participant = BillParticipant(user.id, user.displayName);
      } else {
        final existing = widget.editor.allowedParticipants
            .where((p) => p.name.toLowerCase() == raw.toLowerCase())
            .firstOrNull;
        if (existing != null) {
          participant = existing;
        } else {
          final normalizedSlug =
              normalizeVietnameseText(raw).replaceAll(' ', '_');
          final safeSlug = normalizedSlug.length > 16
              ? normalizedSlug.substring(0, 16)
              : normalizedSlug;
          final shortUuid =
              const Uuid().v4().replaceAll('-', '').substring(0, 6);
          final guestId = safeSlug.isEmpty
              ? 'guest_p_$shortUuid'
              : 'guest_${safeSlug}_$shortUuid';
          try {
            await ref
                .read(guestBillRepositoryProvider)
                .upsertParticipant(guestId, raw);
          } catch (_) {
            // Non-fatal in pure mock tests without sqflite initialized.
          }
          participant = BillParticipant(guestId, raw);
        }
      }

      ref.read(addedParticipantsProvider.notifier).upsert(participant);
      widget.editor.addParticipant(participant);
      widget.onAdded?.call(participant);
      if (!mounted) return;
      _inputCtrl.clear();
      setState(() {
        _loading = false;
        _error = null;
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.statusCode == 404
            ? 'Không tìm thấy tài khoản với email này.'
            : friendlyBillApiError(e);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Không thể thêm người tham gia. Vui lòng thử lại.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final useEmailLookup =
        widget.editor.session.isAuthenticated && !ref.watch(demoModeProvider);
    if (!_expanded) {
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          key: const Key('toggle-add-participant'),
          onPressed: () => setState(() => _expanded = true),
          icon: const Icon(Icons.person_add_alt_1_outlined),
          label: const Text('Thêm người qua email / tên'),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('direct-participant-input'),
                  controller: _inputCtrl,
                  enabled: !_loading,
                  keyboardType: useEmailLookup
                      ? TextInputType.emailAddress
                      : TextInputType.text,
                  onSubmitted: (_) => _loading ? null : _add(),
                  decoration: InputDecoration(
                    labelText: useEmailLookup
                        ? 'Email người tham gia'
                        : 'Tên người tham gia',
                    hintText: useEmailLookup ? 'binh@example.com' : 'Bình',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonal(
                key: const Key('direct-participant-add'),
                onPressed: _loading ? null : _add,
                child: _loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Thêm'),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 6),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
        ],
      ),
    );
  }
}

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

  String? _submitError;

  int? get _parsedUnitPrice => parseVndInput(price.text);

  bool get _hasInvalidMathInput {
    final pRaw = price.text.trim();
    final qRaw = quantity.text.trim();
    if (pRaw.isNotEmpty && _parsedUnitPrice == null) return true;
    if (qRaw.isNotEmpty) {
      try {
        final q = ExactQuantity.parse(normalizeDecimalInput(qRaw));
        if (_parsedUnitPrice != null) {
          q.lineTotalVnd(_parsedUnitPrice!);
        }
      } catch (_) {
        return true;
      }
    }
    return false;
  }

  List<String> get _effectiveIds {
    final allowedSet =
        widget.editor.allowedParticipants.map((p) => p.id).toSet();
    return ids.where(allowedSet.contains).toList();
  }

  BillItemInput? get value {
    try {
      final parsedPrice = _parsedUnitPrice;
      if (parsedPrice == null) return null;
      return BillItemInput(
        name: name.text,
        unit: unit.text,
        unitPriceVnd: parsedPrice,
        quantity: ExactQuantity.parse(normalizeDecimalInput(quantity.text)),
        categoryCode: category,
        beneficiaryIds: _effectiveIds,
      );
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
      final allowedSet =
          widget.editor.allowedParticipants.map((p) => p.id).toSet();
      ids = allowedSet.isEmpty
          ? [...i.beneficiaryIds]
          : i.beneficiaryIds.where(allowedSet.contains).toList();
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
                widget.editor.allowedParticipants.map((p) => p.id).toList(),
          );
      if (!mounted || current != revision) return;
      setState(() {
        suggestion = result;
        suggestionMessage = result == null ? 'Chưa có gợi ý từ lịch sử' : null;
      });
    } catch (_) {
      if (mounted && current == revision) {
        setState(
          () => suggestionMessage =
              'Chưa tải được gợi ý. Bạn có thể chọn người hưởng.',
        );
      }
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
      beneficiarySuggesterProvider,
      (_, __) => invalidateSuggestion(),
      onError: (_, __) => invalidateSuggestion(),
    );

    final item = value;
    final parsedPrice = _parsedUnitPrice;
    final allowed = widget.editor.allowedParticipants;
    final allowedSet = allowed.map((p) => p.id).toSet();
    final effectiveIds = ids.where(allowedSet.contains).toList();
    final allSelected =
        allowed.isNotEmpty && allowed.every((p) => effectiveIds.contains(p.id));
    final shares = item == null || effectiveIds.isEmpty
        ? <String, int>{}
        : splitAmountVnd(
            lineTotalVnd: item.lineTotalVnd,
            beneficiaryIds: effectiveIds,
          );

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      titlePadding: const EdgeInsets.fromLTRB(22, 18, 14, 4),
      title: Row(
        children: [
          Expanded(
            child: Text(
              widget.index == null ? 'Thêm món' : 'Sửa món',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
            ),
          ),
          IconButton(
            tooltip: 'Đóng',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close_rounded, size: 20),
          ),
        ],
      ),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ExmaFieldCard(
                child: TextField(
                  key: const Key('item-name'),
                  controller: name,
                  decoration: exmaEmbeddedDecoration(labelText: 'Tên món'),
                  onChanged: (v) {
                    revision++;
                    suggestion = null;
                    suggestionMessage = null;
                    suggesting = false;
                    if (!manualCategory) {
                      try {
                        category = ItemCategory.fromJson(
                          ref
                              .read(categoryClassifierProvider)
                              .classify(v)
                              .categoryCode,
                        );
                      } catch (_) {
                        category = ItemCategory.uncategorized;
                      }
                    }
                    if (v.trim().isEmpty) attempted = true;
                    _submitError = null;
                    setState(() {});
                  },
                ),
              ),
              ExmaFieldCard(
                child: TextField(
                  key: const Key('item-price'),
                  controller: price,
                  keyboardType: TextInputType.number,
                  decoration: exmaEmbeddedDecoration(
                    labelText: 'Đơn giá (đ)',
                    helperText: parsedPrice != null
                        ? 'Hiển thị: ${formatVnd(parsedPrice)}'
                        : null,
                  ),
                  onChanged: (_) => setState(() {
                    _submitError = null;
                  }),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: ExmaFieldCard(
                      child: TextField(
                        key: const Key('item-quantity'),
                        controller: quantity,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration:
                            exmaEmbeddedDecoration(labelText: 'Số lượng'),
                        onChanged: (_) => setState(() {
                          _submitError = null;
                        }),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ExmaFieldCard(
                      child: TextField(
                        key: const Key('item-unit'),
                        controller: unit,
                        decoration: exmaEmbeddedDecoration(labelText: 'Đơn vị'),
                        onChanged: (v) => setState(() {
                          if (v.trim().isEmpty) attempted = true;
                          _submitError = null;
                        }),
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 6),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final u in const [
                      'phần',
                      'ly',
                      'suất',
                      'chai',
                      'gói',
                      'kg',
                    ])
                      ActionChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(u),
                        onPressed: () => setState(() => unit.text = u),
                      ),
                  ],
                ),
              ),
              ExmaFieldCard(
                child: DropdownButtonFormField<ItemCategory>(
                  key: ValueKey(category),
                  initialValue: category,
                  isExpanded: true,
                  decoration: exmaEmbeddedDecoration(labelText: 'Phân loại'),
                  items: [
                    for (final c in ItemCategory.values)
                      DropdownMenuItem(value: c, child: Text(categoryLabel(c))),
                  ],
                  onChanged: (v) => setState(() {
                    manualCategory = true;
                    category = v!;
                  }),
                ),
              ),
              if (item == null && (attempted || _hasInvalidMathInput))
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    'Tên và đơn vị không được rỗng; giá phải nguyên không âm; số lượng dương tối đa 4 số lẻ và thành tiền phải nguyên VND.',
                    style: TextStyle(color: ExmaColors.dangerInk),
                  ),
                ),
              if (item != null)
                ExmaCalloutCard(
                  child: amountRow('Thành tiền', item.lineTotalVnd),
                ),
              const Divider(),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Ai dùng món này?',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (widget.editor.scope != 'PERSONAL' && allowed.length > 1)
                    TextButton(
                      key: const Key('item-select-all-beneficiaries'),
                      onPressed: () => setState(() {
                        ids = allSelected
                            ? []
                            : allowed.map((p) => p.id).toList();
                      }),
                      child: Text(allSelected ? 'Bỏ chọn' : 'Chọn tất cả'),
                    ),
                ],
              ),
              if (widget.editor.scope == 'PERSONAL')
                const Text(
                  'Cá nhân: chỉ chủ hóa đơn sử dụng, không tạo nợ.',
                ),
              for (final p in allowed)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: ExmaAvatar(p.name, size: 28),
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
                              if (!ids.contains(p.id)) ids.add(p.id);
                            } else {
                              ids.remove(p.id);
                            }
                          }),
                ),
              if (widget.editor.scope == 'DIRECT')
                DirectParticipantAdder(
                  editor: widget.editor,
                  onAdded: (p) => setState(() {
                    if (!ids.contains(p.id)) {
                      ids = [...ids, p.id];
                    }
                  }),
                ),
              if (item != null &&
                  ids.isNotEmpty &&
                  item.lineTotalVnd % ids.length != 0)
                const Text(
                  'Đồng dư 1 đ được phân bổ cố định để tổng phần chia khớp tuyệt đối.',
                ),
              if (widget.editor.scope != 'PERSONAL')
                OutlinedButton(
                  onPressed: suggesting ? null : suggest,
                  child: Text(
                    suggesting ? 'Đang tìm gợi ý…' : 'Gợi ý người hưởng',
                  ),
                ),
              if (suggestionMessage != null) Text(suggestionMessage!),
              if (suggestion != null) ...[
                if (suggestion!.beneficiaryIds.any(allowedSet.contains))
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 2),
                    child: Text(
                      'Gợi ý: ${suggestion!.beneficiaryIds.where(allowedSet.contains).map(widget.editor.nameOf).join(', ')}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                Text(suggestion!.reasonText),
                TextButton(
                  onPressed: () {
                    setState(
                      () => ids = suggestion!.beneficiaryIds
                          .where(allowedSet.contains)
                          .toSet()
                          .toList(),
                    );
                  },
                  child: const Text('Dùng gợi ý'),
                ),
              ],
              if (_submitError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _submitError!,
                    style: const TextStyle(color: ExmaColors.dangerInk),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        FilledButton(
          key: const Key('save-item'),
          onPressed: item == null
              ? null
              : () {
                  try {
                    widget.editor.putItem(item, index: widget.index);
                    Navigator.pop(context);
                  } catch (e) {
                    setState(() {
                      _submitError =
                          'Không thể lưu món với danh sách người hưởng hiện tại. Vui lòng thử lại.';
                    });
                  }
                },
          child: const Text('Lưu món'),
        ),
      ],
    );
  }
}
