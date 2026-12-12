import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../app/theme.dart';
import '../../smart_ai/corrections/correction_hints.dart';
import '../../../core/domain/bill_splitter.dart';
import '../../../core/domain/vi_text_normalizer.dart';
import '../../../shared/currency_format.dart';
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
      foreignPrice = TextEditingController(),
      quantity = TextEditingController(text: '1'),
      unit = TextEditingController(text: 'phần');
  ItemCategory category = ItemCategory.uncategorized;
  bool manualCategory = false, suggesting = false;
  bool categoryTouched = false;
  late final _initialScope = widget.editor.memoryScope;

  void _chooseCategory(ItemCategory value) => setState(() {
    manualCategory = true;
    categoryTouched = true;
    category = value;
  });

  bool? get _categoryEdited {
    if (!categoryTouched) return null;
    try {
      return category.jsonValue != ref.read(categoryClassifierProvider).classify(name.text).categoryCode;
    } catch (_) {
      return false;
    }
  }
  List<String> ids = [];
  String splitMode = 'EQUAL';
  final Map<String, int> weights = {};
  final Map<String, TextEditingController> _weightCtrls = {};
  BeneficiarySuggestion? suggestion;
  String? suggestionMessage;
  int revision = 0;
  bool attempted = false;

  String? _submitError;

  TextEditingController _weightCtrlFor(String id) {
    return _weightCtrls.putIfAbsent(
      id,
      () => TextEditingController(text: (weights[id] ?? 1).toString()),
    );
  }

  void _syncWeightCtrl(String id, int value) {
    weights[id] = value;
    final ctrl = _weightCtrlFor(id);
    final str = value.toString();
    if (ctrl.text != str) {
      ctrl.text = str;
    }
  }

  void _seedWeightsForMode(String nextMode, List<String> targetIds) {
    if (nextMode == 'EQUAL' || targetIds.isEmpty) return;
    if (nextMode == 'PERCENT') {
      final base = 100 ~/ targetIds.length;
      final rem = 100 % targetIds.length;
      for (var i = 0; i < targetIds.length; i++) {
        _syncWeightCtrl(targetIds[i], base + (i < rem ? 1 : 0));
      }
    } else if (nextMode == 'RATIO') {
      for (final id in targetIds) {
        _syncWeightCtrl(id, (weights[id] ?? 0) > 0 ? weights[id]! : 1);
      }
    }
  }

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

  int? get _mathLineTotal {
    try {
      if (name.text.trim().isEmpty || unit.text.trim().isEmpty) return null;
      final parsedPrice = _parsedUnitPrice;
      if (parsedPrice == null || parsedPrice < 0) return null;
      final q = ExactQuantity.parse(normalizeDecimalInput(quantity.text));
      return q.lineTotalVnd(parsedPrice);
    } catch (_) {
      return null;
    }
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
      final effectiveMode =
          widget.editor.scope == 'PERSONAL' ? 'EQUAL' : splitMode;
      final effectiveIds = _effectiveIds;
      final effectiveWeights = effectiveMode == 'EQUAL' || effectiveIds.isEmpty
          ? const <String, int>{}
          : {
              for (final id in effectiveIds)
                if ((weights[id] ?? 0) > 0) id: weights[id]!,
            };
      if (effectiveMode != 'EQUAL' && effectiveIds.isNotEmpty) {
        if (effectiveIds.any((id) => (effectiveWeights[id] ?? 0) <= 0)) {
          return null;
        }
        if (effectiveMode == 'PERCENT') {
          final sumW = effectiveWeights.values.fold<int>(0, (a, b) => a + b);
          if (sumW != 100) return null;
        }
      }
      return BillItemInput(
        name: name.text,
        unit: unit.text,
        unitPriceVnd: parsedPrice,
        quantity: ExactQuantity.parse(normalizeDecimalInput(quantity.text)),
        categoryCode: category,
        beneficiaryIds: effectiveIds,
        splitMode: effectiveMode,
        beneficiaryWeights: effectiveWeights,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    widget.editor.addListener(_editorChanged);
    final i = widget.index == null ? null : widget.editor.items[widget.index!];
    if (i != null) {
      name.text = i.name;
      price.text = i.unitPriceVnd.toString();
      if (widget.editor.currencyCode != 'VND' &&
          widget.editor.exchangeRateToVnd > 0 &&
          i.unitPriceVnd > 0) {
        final raw = (i.unitPriceVnd / widget.editor.exchangeRateToVnd)
            .toStringAsFixed(2)
            .replaceFirst(RegExp(r'\.?0+$'), '');
        foreignPrice.text = raw;
      }
      quantity.text = i.quantity.toString();
      unit.text = i.unit;
      category = i.categoryCode;
      final allowedSet =
          widget.editor.allowedParticipants.map((p) => p.id).toSet();
      ids = allowedSet.isEmpty
          ? [...i.beneficiaryIds]
          : i.beneficiaryIds.where(allowedSet.contains).toList();
      splitMode = widget.editor.scope == 'PERSONAL' ? 'EQUAL' : i.splitMode;
      weights.addAll(i.beneficiaryWeights);
      for (final entry in weights.entries) {
        _syncWeightCtrl(entry.key, entry.value);
      }
      manualCategory = true;
    } else if (widget.editor.scope == 'PERSONAL') {
      ids = [widget.editor.ownerId];
    }
  }

  @override
  void dispose() {
    widget.editor.removeListener(_editorChanged);
    name.dispose();
    price.dispose();
    foreignPrice.dispose();
    quantity.dispose();
    unit.dispose();
    for (final ctrl in _weightCtrls.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  void _editorChanged() {
    if (!mounted) return;
    setState(() {
      revision++;
      suggestion = null;
      suggesting = false;
      suggestionMessage = null;
    });
  }

  bool _validSuggestion(BeneficiarySuggestion? candidate) {
    final allowed = widget.editor.allowedParticipants.map((p) => p.id).toSet();
    return !widget.editor.disposed && candidate != null &&
        candidate.beneficiaryIds.isNotEmpty &&
        candidate.beneficiaryIds.every(allowed.contains);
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
        suggestion = _validSuggestion(result) ? result : null;
        suggestionMessage = suggestion == null ? 'Chưa có gợi ý từ lịch sử' : null;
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

    if (widget.editor.disposed || _initialScope != widget.editor.memoryScope) {
      return AlertDialog(
        content: const Text('Phạm vi hóa đơn đã đổi. Hãy mở lại món để chỉnh sửa.'),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Đóng'))],
      );
    }
    final item = value;
    final parsedPrice = _parsedUnitPrice;
    final allowed = widget.editor.allowedParticipants;
    final allowedSet = allowed.map((p) => p.id).toSet();
    final effectiveIds = ids.where(allowedSet.contains).toList();
    final effectiveMode =
        widget.editor.scope == 'PERSONAL' ? 'EQUAL' : splitMode;
    final allSelected =
        allowed.isNotEmpty && allowed.every((p) => effectiveIds.contains(p.id));
    Map<String, int> shares = const {};
    String? splitValidationError;
    if (item != null && effectiveIds.isNotEmpty) {
      shares = splitAmountVnd(
        lineTotalVnd: item.lineTotalVnd,
        beneficiaryIds: effectiveIds,
        splitMode: item.splitMode,
        beneficiaryWeights: item.beneficiaryWeights,
      );
    } else if (effectiveMode != 'EQUAL' && effectiveIds.isNotEmpty) {
      final missingPositive =
          effectiveIds.any((id) => (weights[id] ?? 0) <= 0);
      final sumW = effectiveIds.fold<int>(0, (s, id) => s + (weights[id] ?? 0));
      if (missingPositive) {
        splitValidationError = 'Mỗi người hưởng cần nhập giá trị > 0.';
      } else if (effectiveMode == 'PERCENT' && sumW != 100) {
        splitValidationError =
            'Tổng phần trăm hiện tại là $sumW% (cần đúng 100%).';
      }
    }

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
              if (widget.editor.currencyCode != 'VND')
                ExmaFieldCard(
                  child: TextField(
                    key: const Key('item-foreign-price'),
                    controller: foreignPrice,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: exmaEmbeddedDecoration(
                      errorText: foreignPrice.text.isNotEmpty &&
                              price.text.isEmpty &&
                              !isPendingForeignFraction(foreignPrice.text)
                          ? 'Nhập giá không tách hàng nghìn, tối đa 2 số lẻ'
                          : null,
                      labelText: 'Đơn giá (${widget.editor.currencyCode})',
                      helperText:
                          'Tỷ giá: 1 ${widget.editor.currencyCode} = ${formatVnd(widget.editor.exchangeRateToVnd)}',
                    ),
                    onChanged: (v) {
                      final amount = foreignPriceVnd(v, widget.editor.exchangeRateToVnd);
                      price.text = amount?.toString() ?? '';
                      setState(() {
                        _submitError = null;
                      });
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
                  onChanged: (v) {
                    if (widget.editor.currencyCode != 'VND' &&
                        widget.editor.exchangeRateToVnd > 0) {
                      final p = parseVndInput(v);
                      if (p == null || v.trim().isEmpty) {
                        foreignPrice.clear();
                      } else {
                        foreignPrice.text =
                            (p / widget.editor.exchangeRateToVnd)
                                .toStringAsFixed(2)
                                .replaceFirst(RegExp(r'\.?0+$'), '');
                      }
                    }
                    setState(() {
                      _submitError = null;
                    });
                  },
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
                  onChanged: (v) => _chooseCategory(v!),
                ),
              ),
              if (widget.editor.memoryScope != null && widget.editor.memory != null)
                CorrectionHints(scope: widget.editor.memoryScope!, name: name.text,
                  category: category, onCategory: _chooseCategory),
              if (_mathLineTotal == null && (attempted || _hasInvalidMathInput))
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    'Tên và đơn vị không được rỗng; giá phải nguyên không âm; số lượng dương tối đa 4 số lẻ và thành tiền phải nguyên VND.',
                    style: TextStyle(color: ExmaColors.dangerInk),
                  ),
                ),
              if (_mathLineTotal != null)
                ExmaCalloutCard(
                  child: amountRow('Thành tiền', _mathLineTotal!),
                ),
              const Divider(height: 10),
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
                        if (splitMode != 'EQUAL') {
                          _seedWeightsForMode(splitMode, ids);
                        }
                      }),
                      child: Text(allSelected ? 'Bỏ chọn' : 'Chọn tất cả'),
                    ),
                ],
              ),
              if (widget.editor.scope == 'PERSONAL')
                const Text(
                  'Cá nhân: chỉ chủ hóa đơn sử dụng, không tạo nợ.',
                ),
              if (widget.editor.scope != 'PERSONAL') ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final mode in const [
                        ('EQUAL', 'Chia đều'),
                        ('PERCENT', 'Theo %'),
                        ('RATIO', 'Theo tỷ lệ'),
                      ])
                        ChoiceChip(
                          key: Key('split-mode-${mode.$1}'),
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          label: Text(
                            mode.$2,
                            style: const TextStyle(fontSize: 12),
                          ),
                          selected: splitMode == mode.$1,
                          onSelected: (_) => setState(() {
                            splitMode = mode.$1;
                            if (splitMode != 'EQUAL') {
                              _seedWeightsForMode(splitMode, effectiveIds);
                            }
                          }),
                        ),
                    ],
                  ),
                ),
              ],
              for (final p in allowed) ...[
                CheckboxListTile(
                  dense: true,
                  visualDensity: VisualDensity.compact,
                  contentPadding: EdgeInsets.zero,
                  secondary: ExmaAvatar(p.name, size: 26),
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
                              if (!ids.contains(p.id)) {
                                ids.add(p.id);
                                if (splitMode != 'EQUAL' &&
                                    (weights[p.id] ?? 0) <= 0) {
                                  _syncWeightCtrl(p.id, 1);
                                }
                              }
                            } else {
                              ids.remove(p.id);
                            }
                          }),
                ),
                if (widget.editor.scope != 'PERSONAL' &&
                    splitMode != 'EQUAL' &&
                    ids.contains(p.id))
                  Padding(
                    padding: const EdgeInsets.only(left: 44, bottom: 8),
                    child: TextField(
                      key: Key('item-weight-${p.id}'),
                      controller: _weightCtrlFor(p.id),
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: splitMode == 'PERCENT'
                            ? 'Phần trăm (%) của ${p.name}'
                            : 'Tỷ lệ (phần) của ${p.name}',
                      ),
                      onChanged: (v) {
                        final parsed = int.tryParse(v.trim());
                        setState(() {
                          weights[p.id] = parsed ?? 0;
                        });
                      },
                    ),
                  ),
              ],
              if (splitValidationError != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    splitValidationError,
                    style: const TextStyle(
                      color: ExmaColors.dangerInk,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              if (widget.editor.scope == 'DIRECT')
                DirectParticipantAdder(
                  editor: widget.editor,
                  onAdded: (p) => setState(() {
                    if (!ids.contains(p.id)) {
                      ids = [...ids, p.id];
                      if (splitMode != 'EQUAL' &&
                          (weights[p.id] ?? 0) <= 0) {
                        _syncWeightCtrl(p.id, 1);
                      }
                    }
                  }),
                ),
              if (item != null &&
                  ids.isNotEmpty &&
                  effectiveMode == 'EQUAL' &&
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
                if (effectiveMode != 'EQUAL' && effectiveIds.isNotEmpty &&
                    !setEquals(effectiveIds.toSet(), suggestion!.beneficiaryIds.toSet()))
                  const Text('Đã có trọng số. Hãy tự sửa người hưởng và phần chia.')
                else
                TextButton(
                  onPressed: () {
                    if (!_validSuggestion(suggestion)) return;
                    setState(() {
                      final seed = ids.isEmpty && splitMode != 'EQUAL';
                      ids = suggestion!.beneficiaryIds.toSet().toList();
                      if (seed) _seedWeightsForMode(splitMode, ids);
                    });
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
                    final latest = value;
                    if (latest == null || widget.editor.disposed || _initialScope != widget.editor.memoryScope) return;
                    widget.editor.putItem(latest, index: widget.index,
                        categoryEdited: _categoryEdited);
                    Navigator.pop(context);
                  } on RangeError {
                    setState(() => _submitError = 'Tổng hóa đơn vượt giới hạn.');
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
