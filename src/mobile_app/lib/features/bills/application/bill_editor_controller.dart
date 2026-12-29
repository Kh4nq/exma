import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/domain/bill_splitter.dart';
import '../../../core/storage/local_bill_image_store.dart';
import '../../../core/storage/storage_providers.dart';
import '../../groups/application/group_providers.dart';
import '../../groups/domain/group_models.dart';
import '../../ocr/application/ocr_review_controller.dart';
import '../../ocr/data/receipt_image_memory_store.dart';
import '../../smart_ai/corrections/correction_memory.dart';
import '../domain/bill_repository.dart';
import '../presentation/bill_widgets.dart';
import 'bill_providers.dart';

final quickEditorProvider =
    ChangeNotifierProvider.autoDispose<BillEditorController>(
        (ref) => _createEditor(ref, null, quick: true));

final billEditorProvider = ChangeNotifierProvider.autoDispose
    .family<BillEditorController, String>(
        (ref, id) => _createEditor(ref, id == 'new' ? null : id));

BillEditorController _createEditor(Ref ref, String? id, {bool quick = false}) {
  // A connectivity change must not dispose a pending quick submission.
  if (quick) {
    ref.watch(billSessionProvider.select((s) => (s.mode, s.userId)));
  } else {
    ref.watch(billSessionProvider);
  }
  final c = BillEditorController(
    ref.read(billRepositoryProvider),
    ref.read(billSessionProvider),
    ref.read(billParticipantsProvider),
    ref.read(billGroupsProvider),
    imageStore: ref.watch(localBillImageStoreProvider),
    memory: ref.watch(correctionMemoryProvider),
    loadClaims: (billId) =>
        ref.read(groupRepositoryProvider).getBillClaims(billId),
  );
  // Preserve unsaved manual input if only the history source is refreshed.
  // The session watch above still disposes the editor on an account change.
  ref.listen<BillRepository>(billRepositoryProvider, (_, next) {
    // Keep the repository that owns this draft and its retry keys.
    if (quick && (c.locked || c.saved != null)) return;
    if (!c.disposed && id == null && c.saved == null && !c.locked) {
      c._repository = next;
    } else {
      ref.invalidateSelf();
    }
  });
  ref.listen<List<BillParticipant>>(
    billParticipantsProvider,
    (_, next) => c.updateParticipants(next),
  );
  ref.listen<List<BillGroup>>(
    billGroupsProvider,
    (_, next) => c.updateGroups(next, autoSelect: !quick),
  );
  if (id != null) c.load(id);
  return c;
}

bool _isValidIsoDate(String value) =>
    RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value) &&
    DateTime.tryParse(value)?.toIso8601String().substring(0, 10) == value;

class BillEditorController extends ChangeNotifier {
  BillRepository _repository;
  BillRepository get repository => _repository;
  final SessionState session;
  final LocalBillImageStore? imageStore;
  final CorrectionMemory? memory;
  Map<int, LineEdit> _edits = {};
  CorrectionScope? get memoryScope => correctionScope(session, scope, groupId);
  final Future<ClaimRequestDto?> Function(String billId)? loadClaims;
  List<BillParticipant> participants;
  List<BillGroup> groups;

  BillEditorController(
    this._repository,
    this.session,
    List<BillParticipant> initialParticipants,
    List<BillGroup> initialGroups, {
    this.imageStore,
    this.memory,
    this.loadClaims,
  })  : participants = List.of(initialParticipants),
        groups = List.of(initialGroups);

  String title = '',
      merchantName = '',
      purchaseDate = DateTime.now().toIso8601String().substring(0, 10),
      scope = 'PERSONAL',
      currencyCode = 'VND';
  int exchangeRateToVnd = 1;
  bool purchaseDateEdited = false;
  String? groupId;
  String? _preferredGroupId;
  List<BillItemInput>? _stashedSharedBeneficiaries;
  String? pendingImagePath;
  String? attachedImagePath;
  String? imageError;
  List<BillItemInput> items = [];
  BillDetail? saved, confirmed;
  int step = 0;
  bool busy = false, loading = false, disposed = false, loadFailed = false;
  bool hasVersionConflict = false;
  bool _hasPendingClaimSubmissions = false;
  String? error;
  NetworkUncertainException? uncertain;
  String? saveKey, confirmKey;
  CreateBillInput? _saveSnapshot;
  int? _saveVersion, _confirmVersion;
  bool _confirmRequested = false;

  String get ownerId => session.userId ?? 'guest_0001';
  String get ownerName => session.displayName ?? 'Bạn';

  bool get locked =>
      busy ||
      loading ||
      loadFailed ||
      uncertain != null ||
      (saved != null && saved!.status != BillStatus.draft);

  /// Applies optional query parameters (`/bills/new?scope=...&groupId=...&participantId=...`)
  /// once when creating a new bill without firing synchronous build notifications.
  void applyInitialQuery({
    String? initialScope,
    String? initialGroupId,
    String? initialParticipantId,
    String? initialParticipantName,
    bool notify = false,
  }) {
    if (saved != null || loading) return;
    final normalizedScope = initialScope?.trim().toUpperCase();
    if (normalizedScope == 'GROUP') {
      if (session.mode != AppMode.authenticated) return;
      scope = 'GROUP';
      _preferredGroupId = initialGroupId;
      if (initialGroupId != null && groups.any((g) => g.id == initialGroupId)) {
        groupId = initialGroupId;
      } else {
        groupId = initialGroupId ?? groups.firstOrNull?.id;
      }
      if (notify) notifyListeners();
    } else if (normalizedScope == 'DIRECT' || normalizedScope == 'PERSONAL') {
      scope = normalizedScope!;
      groupId = null;
      final pid = initialParticipantId?.trim();
      if (normalizedScope == 'DIRECT' && pid != null && pid.isNotEmpty) {
        final pname = initialParticipantName?.trim();
        final resolvedName =
            (pname != null && pname.isNotEmpty) ? pname : 'Bạn bè';
        if (!participants.any((p) => p.id == pid)) {
          participants = [...participants, BillParticipant(pid, resolvedName)];
        }
      }
      if (notify) notifyListeners();
    }
  }

  void updateParticipants(List<BillParticipant> next) {
    final merged = <String, BillParticipant>{
      for (final p in participants) p.id: p,
      for (final p in next) p.id: p,
    };
    participants = merged.values.toList();
    notifyListeners();
  }

  void addParticipant(BillParticipant participant) {
    final merged = <String, BillParticipant>{
      for (final p in participants) p.id: p,
      participant.id: participant,
    };
    participants = merged.values.toList();
    changed();
  }

  void updateGroups(List<BillGroup> next, {bool autoSelect = true}) {
    final previousGroupId = groupId;
    groups = List.of(next);
    if (autoSelect && scope == 'GROUP' && next.isNotEmpty) {
      if (_preferredGroupId != null &&
          next.any((g) => g.id == _preferredGroupId)) {
        groupId = _preferredGroupId;
      } else if (groupId == null ||
          (saved == null && !next.any((g) => g.id == groupId))) {
        groupId = next.first.id;
      }
    }
    if (scope == 'GROUP' && previousGroupId != groupId) {
      _edits.clear();
      final allowed = allowedParticipants.map((p) => p.id).toSet();
      if (allowed.isNotEmpty) {
        items = [
          for (final item in items)
            _withIds(
              item,
              item.beneficiaryIds.where(allowed.contains).toList(),
            ),
        ];
      }
    }
    notifyListeners();
  }

  List<BillParticipant> get allowedParticipants {
    if (scope == 'PERSONAL') return [BillParticipant(ownerId, ownerName)];
    if (scope == 'GROUP') {
      return groups
          .where((g) => g.id == groupId)
          .expand((g) => g.members)
          .toList();
    }
    return {
      for (final p in [BillParticipant(ownerId, ownerName), ...participants])
        p.id: p,
    }.values.toList();
  }

  String nameOf(String id) => id == ownerId
      ? ownerName
      : allowedParticipants
              .where((p) => p.id == id)
              .map((p) => p.name)
              .firstOrNull ??
          participants
              .where((p) => p.id == id)
              .map((p) => p.name)
              .firstOrNull ??
          id;

  String? payerId;
  String get effectivePayerId => payerId ?? ownerId;
  int discountVnd = 0, extraFeeVnd = 0;
  int get total => subtotal - discountVnd + extraFeeVnd;
  int get subtotal => items.fold(0, (s, i) => s + i.lineTotalVnd);

  Map<String, int> get consumed {
    final totals = <String, int>{};
    for (final item in items) {
      if (item.beneficiaryIds.isEmpty) continue;
      final mode = scope == 'PERSONAL' ? 'EQUAL' : item.splitMode;
      final weights = scope == 'PERSONAL' || mode == 'EQUAL'
          ? null
          : item.beneficiaryWeights;
      for (final e in splitAmountVnd(
        lineTotalVnd: item.lineTotalVnd,
        beneficiaryIds: item.beneficiaryIds,
        splitMode: mode,
        beneficiaryWeights: weights,
      ).entries) {
        totals.update(e.key, (v) => v + e.value, ifAbsent: () => e.value);
      }
    }
    final result = totals.isNotEmpty &&
            items.every((i) => i.beneficiaryIds.isNotEmpty) &&
            checkedTotalVnd([subtotal, -discountVnd, extraFeeVnd]) != null
        ? allocateBillAdjustments(totals,
            discountVnd: discountVnd, extraFeeVnd: extraFeeVnd)
        : totals;
    return result..putIfAbsent(effectivePayerId, () => 0);
  }

  CreateBillInput get input => CreateBillInput(
      payerId: payerId,
      discountVnd: discountVnd,
      extraFeeVnd: extraFeeVnd,
      title: title.trim(),
      merchantName: merchantName.trim().isEmpty ? null : merchantName.trim(),
      purchaseDate: purchaseDate,
      scope: scope,
      groupId: groupId,
      currencyCode: currencyCode,
      exchangeRateToVnd: currencyCode == 'VND' ? 1 : exchangeRateToVnd,
      items: List.unmodifiable(items));

  bool get _contentChangedFromSaved {
    final old = saved;
    if (old == null) return false;
    if (old.scope.jsonValue != scope || old.groupId != groupId) return true;
    if (old.items.length != items.length) return true;
    for (var k = 0; k < items.length; k++) {
      final prev = old.items[k];
      final cur = items[k];
      if (prev.name != cur.name.trim() ||
          prev.unit != cur.unit.trim() ||
          prev.unitPriceVnd != cur.unitPriceVnd ||
          prev.quantity != cur.quantity) {
        return true;
      }
    }
    return false;
  }

  bool get _allocationsChangedFromSaved {
    final old = saved;
    if (old == null || old.items.length != items.length) return true;
    for (var k = 0; k < items.length; k++) {
      final prevItem = old.items[k];
      final curItem = items[k];
      final effectiveMode = scope == 'PERSONAL' ? 'EQUAL' : curItem.splitMode;
      if (prevItem.splitMode != effectiveMode) return true;
      final prevIds = prevItem.allocations.map((a) => a.beneficiaryId).toSet();
      final curIds = curItem.beneficiaryIds.toSet();
      if (prevIds.length != curIds.length || !prevIds.containsAll(curIds)) {
        return true;
      }
      if (effectiveMode != 'EQUAL') {
        final prevWeights = {
          for (final a in prevItem.allocations) a.beneficiaryId: a.splitWeight,
        };
        for (final id in curIds) {
          if (prevWeights[id] != curItem.beneficiaryWeights[id]) {
            return true;
          }
        }
      }
    }
    return false;
  }

  bool get hasUnsavedChanges =>
      saved == null ||
      saved!.payerId != effectivePayerId ||
      saved!.discountVnd != discountVnd ||
      saved!.extraFeeVnd != extraFeeVnd ||
      title.trim() != saved!.title.trim() ||
      merchantName.trim() != (saved!.merchantName?.trim() ?? '') ||
      purchaseDate != saved!.purchaseDate ||
      currencyCode != saved!.currencyCode ||
      (currencyCode == 'VND' ? 1 : exchangeRateToVnd) !=
          saved!.exchangeRateToVnd ||
      _contentChangedFromSaved ||
      _allocationsChangedFromSaved;

  bool get hasPendingClaimSubmissions =>
      saved != null && _hasPendingClaimSubmissions && !_contentChangedFromSaved;

  /// True when an existing GROUP draft still has `claimStatus == collecting`
  /// or pending member claim proposals, and item content has not changed
  /// (so `confirmBill` would reject with `409`).
  bool get hasBlockingOpenClaims =>
      (saved != null &&
          saved!.claimStatus == BillClaimStatus.collecting &&
          !_contentChangedFromSaved) ||
      hasPendingClaimSubmissions;

  bool get canConfirm {
    try {
      if (hasBlockingOpenClaims) return false;
      input.validate(
          ownerId: ownerId,
          forConfirmation: true,
          groupMemberIds: scope == 'GROUP'
              ? allowedParticipants.map((p) => p.id).toSet()
              : null);
      return consumed.values.fold<int>(0, (a, b) => a + b) == total &&
          !locked &&
          session.mode != AppMode.unauthenticated;
    } catch (_) {
      return false;
    }
  }

  void changed() {
    error = null;
    notifyListeners();
  }

  void setCurrency(String code, {int? defaultRate}) {
    if (locked) return;
    final normalized = code.trim().toUpperCase();
    currencyCode = normalized;
    if (normalized == 'VND') {
      exchangeRateToVnd = 1;
    } else if (defaultRate != null && defaultRate > 0) {
      exchangeRateToVnd = defaultRate;
    } else if (exchangeRateToVnd <= 1) {
      exchangeRateToVnd = 1;
    }
    changed();
  }

  void setExchangeRate(int rate) {
    if (locked || currencyCode == 'VND') return;
    exchangeRateToVnd = rate < 1 ? 1 : rate;
    changed();
  }

  BillItemInput _withIds(BillItemInput i, List<String> ids,
      {bool forceEqual = false, BillItemInput? splitSource}) {
    final split = splitSource ?? i;
    var nextMode = forceEqual ? 'EQUAL' : split.splitMode;
    var nextWeights = nextMode == 'EQUAL'
        ? const <String, int>{}
        : {
            for (final id in ids)
              if (split.beneficiaryWeights.containsKey(id))
                id: split.beneficiaryWeights[id]!,
          };
    if (nextMode != 'EQUAL' && ids.isNotEmpty) {
      final hasAllPositive = ids.every((id) => (nextWeights[id] ?? 0) > 0);
      final sumW = nextWeights.values.fold<int>(0, (a, b) => a + b);
      if (!hasAllPositive || (nextMode == 'PERCENT' && sumW != 100)) {
        nextMode = 'EQUAL';
        nextWeights = const <String, int>{};
      }
    }
    return BillItemInput(
      name: i.name,
      unit: i.unit,
      unitPriceVnd: i.unitPriceVnd,
      quantity: i.quantity,
      categoryCode: i.categoryCode,
      beneficiaryIds: ids,
      splitMode: nextMode,
      beneficiaryWeights: nextWeights,
    );
  }

  void setScope(String value, {String? group}) {
    if (locked) return;
    if (value == 'GROUP' && session.mode != AppMode.authenticated) {
      error = 'Cần đăng nhập để chọn Nhóm';
      notifyListeners();
      return;
    }
    final previousContext = memoryScope;
    final nextGroup = value == 'GROUP' ? group ?? groups.firstOrNull?.id : null;
    final prepared = _prepareScopeItems(value, nextGroup);
    if (scope != value || groupId != nextGroup) payerId = null;
    scope = value;
    groupId = nextGroup;
    if (value == 'GROUP') _preferredGroupId = group ?? _preferredGroupId;
    if (memoryScope != previousContext) _edits.clear();
    items = prepared.items;
    _stashedSharedBeneficiaries = prepared.shared;
    changed();
  }

  /// Prepare the ordinary scope conversion without publishing partial state.
  ({List<BillItemInput> items, List<BillItemInput>? shared}) _prepareScopeItems(
      String value, String? group) {
    final shared = scope != 'PERSONAL' && value == 'PERSONAL'
        ? List<BillItemInput>.of(items)
        : _stashedSharedBeneficiaries;
    final splits = shared ?? items;
    final allowed = value == 'GROUP'
        ? groups
            .where((g) => g.id == group)
            .expand((g) => g.members)
            .map((p) => p.id)
            .toSet()
        : {ownerId, for (final p in participants) p.id};
    return (
      items: [
        for (final (index, item) in items.indexed)
          _withIds(
            item,
            value == 'PERSONAL'
                ? [ownerId]
                : splits[index].beneficiaryIds.where(allowed.contains).toList(),
            splitSource: splits[index],
            forceEqual: value == 'PERSONAL',
          ),
      ],
      shared: value == 'PERSONAL' ? shared : null,
    );
  }

  void assignAllItemsToAllParticipants() {
    if (locked || scope == 'PERSONAL' || items.isEmpty) return;
    final allIds = allowedParticipants.map((p) => p.id).toList();
    if (allIds.isEmpty) return;
    _stashedSharedBeneficiaries = null;
    items = [for (final i in items) _withIds(i, allIds, forceEqual: true)];
    changed();
  }

  void putItem(BillItemInput item, {int? index, bool? categoryEdited}) {
    if (locked) return;
    final ids = scope == 'PERSONAL' ? [ownerId] : item.beneficiaryIds;
    if (!ids.every(allowedParticipants.map((p) => p.id).toSet().contains)) {
      throw ArgumentError('Người hưởng không thuộc phạm vi');
    }
    final value = _withIds(item, ids, forceEqual: scope == 'PERSONAL');
    if (checkedTotalVnd([
          for (final (i, existing) in items.indexed)
            if (i != index) existing.lineTotalVnd,
          value.lineTotalVnd,
        ]) ==
        null) throw RangeError('Tổng hóa đơn vượt giới hạn');
    final pos = index ?? items.length;
    final previous = _edits[pos];
    final changedName = index != null && items[index].name != item.name;
    _edits[pos] = (
      ocrName: previous?.ocrName,
      categoryEdited: categoryEdited ??
          (!changedName && (previous?.categoryEdited ?? false)),
    );
    if (index == null) {
      _stashedSharedBeneficiaries?.add(value);
      items = [...items, value];
    } else {
      items = [...items]..[index] = value;
    }
    changed();
  }

  Set<String> _allowedOcrBeneficiaryIds(String scope, String? groupId) {
    if (scope == 'PERSONAL' || session.sessionExpired) {
      return const <String>{};
    }
    if (scope == 'GROUP') {
      final uid = session.userId?.trim() ?? '';
      if (!session.isAuthenticated || uid.isEmpty || groupId == null) {
        return const <String>{};
      }
      final activeGroup = groups.where((g) => g.id == groupId).firstOrNull;
      if (activeGroup == null ||
          !activeGroup.members.any((m) => m.id == uid)) {
        return const <String>{};
      }
      return {
        for (final m in activeGroup.members)
          if (m.id.trim().isNotEmpty) m.id.trim(),
      };
    }
    if (scope == 'DIRECT') {
      if (!session.isAuthenticated && !session.isGuest) {
        return const <String>{};
      }
      return {
        for (final p in [BillParticipant(ownerId, ownerName), ...participants])
          if (p.id.trim().isNotEmpty) p.id.trim(),
      };
    }
    return const <String>{};
  }

  ({String scope, String? groupId})? _resolvePreferredOcrScope(
      OcrApplyPayload payload) {
    final rawScope = payload.preferredScope?.trim();
    final rawGroup = payload.preferredGroupId?.trim();
    final normalizedGroup =
        (rawGroup == null || rawGroup.isEmpty) ? null : rawGroup;
    if (rawScope == null || rawScope.isEmpty) {
      if (normalizedGroup != null) return null;
      return (scope: scope, groupId: groupId);
    }
    final normalizedScope = rawScope.toUpperCase();
    if (normalizedScope == 'GROUP') {
      final uid = session.userId?.trim() ?? '';
      if (!session.isAuthenticated ||
          session.sessionExpired ||
          uid.isEmpty ||
          normalizedGroup == null) {
        return null;
      }
      final targetGroup =
          groups.where((g) => g.id == normalizedGroup).firstOrNull;
      if (targetGroup == null ||
          !targetGroup.members.any((m) => m.id == uid)) {
        return null;
      }
      return (scope: 'GROUP', groupId: targetGroup.id);
    }
    if (normalizedScope == 'PERSONAL' || normalizedScope == 'DIRECT') {
      if (normalizedGroup != null) return null;
      return (scope: normalizedScope, groupId: null);
    }
    return null;
  }

  bool _validOcrTotals(List<BillItemInput> incoming) {
    final nextSubtotal = checkedTotalVnd([
      ...items.map((i) => i.lineTotalVnd),
      ...incoming.map((i) => i.lineTotalVnd),
    ]);
    return nextSubtotal != null &&
        checkedTotalVnd([nextSubtotal, -discountVnd, extraFeeVnd]) != null;
  }

  bool appendOcrItems(List<BillItemInput> incoming) {
    if (disposed || locked || currencyCode != 'VND' || incoming.isEmpty)
      return false;
    if (!_validOcrTotals(incoming)) {
      return false;
    }
    final prepared = _prepareOcrAppend(
      incoming,
      scope,
      groupId,
      items,
      _stashedSharedBeneficiaries,
    );
    items = prepared.items;
    _stashedSharedBeneficiaries = prepared.shared;
    step = 1;
    changed();
    return true;
  }

  ({List<BillItemInput> items, List<BillItemInput>? shared}) _prepareOcrAppend(
      List<BillItemInput> incoming,
      String targetScope,
      String? targetGroup,
      List<BillItemInput> existing,
      List<BillItemInput>? shared) {
    final allowed = _allowedOcrBeneficiaryIds(targetScope, targetGroup);
    final appended = [
      for (final item in incoming)
        _withIds(
          item,
          targetScope == 'PERSONAL'
              ? [ownerId]
              : item.beneficiaryIds.isNotEmpty &&
                      item.beneficiaryIds.every(allowed.contains)
                  ? item.beneficiaryIds
                  : const <String>[],
          forceEqual: true,
        ),
    ];
    return (
      items: [...existing, ...appended],
      shared: targetScope == 'PERSONAL'
          ? [
              ...(shared ?? existing),
              for (final item in incoming)
                _withIds(item, const [], forceEqual: true),
            ]
          : null,
    );
  }

  bool ocrChangesExistingScope(OcrApplyPayload payload) {
    if (payload.quickTotalOnly || payload.items.isEmpty) return false;
    final target = _resolvePreferredOcrScope(payload);
    return items.isNotEmpty &&
        target != null &&
        (target.scope != scope || target.groupId != groupId);
  }

  bool applyOcrPayload(OcrApplyPayload payload,
      {CorrectionScope? expectedScope, bool allowExistingScopeChange = false}) {
    if (disposed ||
        locked ||
        currencyCode != 'VND' ||
        session.sessionExpired ||
        (!session.isAuthenticated && !session.isGuest) ||
        payload.quickTotalOnly ||
        payload.items.isEmpty) {
      return false;
    }
    if (expectedScope != null && expectedScope != memoryScope) return false;
    if (!_validOcrTotals(payload.items)) {
      return false;
    }
    final target = _resolvePreferredOcrScope(payload);
    if (target == null) return false;
    final changingScope = target.scope != scope || target.groupId != groupId;
    if (items.isNotEmpty && changingScope && !allowExistingScopeChange) {
      return false;
    }
    // Compute every item, split, correction and header before touching the draft.
    final scoped = changingScope
        ? _prepareScopeItems(target.scope, target.groupId)
        : (items: items, shared: _stashedSharedBeneficiaries);
    final prepared = _prepareOcrAppend(
      payload.items,
      target.scope,
      target.groupId,
      scoped.items,
      scoped.shared,
    );
    final nextEdits = <int, LineEdit>{
      if (!changingScope) ..._edits,
      for (final entry in payload.edits.entries)
        if (entry.key >= 0 && entry.key < payload.items.length)
          items.length + entry.key: entry.value,
    };
    final guessMerchant = payload.merchantGuess?.trim();
    final nextMerchant = merchantName.trim().isEmpty &&
            guessMerchant != null &&
            guessMerchant.isNotEmpty
        ? guessMerchant
        : merchantName;
    final guessDate = payload.purchaseDateGuess?.trim();
    final useDate = guessDate != null &&
        _isValidIsoDate(guessDate) &&
        (purchaseDate.trim().isEmpty || (!purchaseDateEdited && saved == null));
    final scannedPath = payload.imagePath?.trim();
    if (changingScope) payerId = null;
    scope = target.scope;
    groupId = target.groupId;
    if (changingScope && target.scope == 'GROUP')
      _preferredGroupId = target.groupId;
    items = prepared.items;
    _stashedSharedBeneficiaries = prepared.shared;
    _edits = nextEdits;
    merchantName = nextMerchant;
    if (useDate) {
      purchaseDate = guessDate;
      purchaseDateEdited = true;
    }
    if (scannedPath != null && scannedPath.isNotEmpty)
      pendingImagePath = scannedPath;
    step = 1;
    changed();
    return true;
  }

  bool _isUnsupportedPlatformStorageError(Object error) =>
      kIsWeb ||
      error is MissingPluginException ||
      error.toString().contains('databaseFactory not initialized');

  Future<void> _persistPendingImage() async {
    final billId = saved?.id;
    final path = pendingImagePath;
    if (billId == null || path == null || path.isEmpty) return;
    final hasMemoryBytes = ReceiptImageMemoryStore.getBytes(path) != null;
    if (kIsWeb || (imageStore == null && hasMemoryBytes)) {
      ReceiptImageMemoryStore.attachToBill(
        session.scopeNamespace,
        billId,
        path,
      );
      attachedImagePath = path;
      pendingImagePath = null;
      imageError = null;
      return;
    }
    if (imageStore == null) return;
    try {
      await imageStore!.attachImage(
        scopeNamespace: session.scopeNamespace,
        billId: billId,
        localFilePath: path,
      );
      ReceiptImageMemoryStore.attachToBill(
        session.scopeNamespace,
        billId,
        path,
      );
      attachedImagePath = path;
      pendingImagePath = null;
      imageError = null;
    } catch (e) {
      if (!_isUnsupportedPlatformStorageError(e)) {
        imageError =
            'Chưa lưu được ảnh hóa đơn. Ảnh vẫn được giữ để thử lại khi lưu nháp.';
      } else {
        ReceiptImageMemoryStore.attachToBill(
          session.scopeNamespace,
          billId,
          path,
        );
        attachedImagePath = path;
        pendingImagePath = null;
        imageError = null;
      }
    }
  }

  void removeItem(int index) {
    if (!locked) {
      _stashedSharedBeneficiaries?.removeAt(index);
      items = [...items]..removeAt(index);
      _edits = {
        for (final entry in _edits.entries)
          if (entry.key != index)
            (entry.key > index ? entry.key - 1 : entry.key): entry.value,
      };
      changed();
    }
  }

  Future<void> refreshClaimState() async {
    final bill = saved;
    if (bill == null ||
        bill.scope != BillScopeType.group ||
        bill.status != BillStatus.draft ||
        loadClaims == null) {
      _hasPendingClaimSubmissions = false;
      return;
    }
    try {
      final cr = await loadClaims!(bill.id);
      _hasPendingClaimSubmissions =
          cr != null && cr.submissions.any((s) => s.status == 'PENDING');
    } catch (_) {
      // Keep prior/false state if claims endpoint is temporarily unreachable.
    }
  }

  Future<void> load(String id) async {
    loading = true;
    loadFailed = false;
    hasVersionConflict = false;
    _hasPendingClaimSubmissions = false;
    notifyListeners();
    try {
      final result = await repository.getBillDetail(id);
      if (disposed) return;
      if (result.isFromStaleCache) {
        throw StateError('Cần kết nối để sửa hóa đơn');
      }
      final b = result.data;
      if (b.ownerId != ownerId || b.status != BillStatus.draft) {
        throw StateError('Chỉ chủ được sửa bản nháp');
      }
      saved = b;
      _edits = {};
      try {
        _edits = await memory?.restore(session, b) ?? {};
      } catch (_) {
        // An unavailable suggestion store must never block the bill editor.
      }
      if (disposed) return;
      payerId = b.payerId;
      discountVnd = b.discountVnd;
      extraFeeVnd = b.extraFeeVnd;
      title = b.title;
      merchantName = b.merchantName ?? '';
      purchaseDate = b.purchaseDate;
      purchaseDateEdited = true;
      scope = b.scope.jsonValue;
      groupId = b.groupId;
      currencyCode = b.currencyCode;
      exchangeRateToVnd = b.currencyCode == 'VND' ? 1 : b.exchangeRateToVnd;
      _preferredGroupId = b.groupId;
      _stashedSharedBeneficiaries = null;
      if (kIsWeb) {
        attachedImagePath = ReceiptImageMemoryStore.getBillImagePath(
          session.scopeNamespace,
          b.id,
        );
        imageError = null;
      } else if (imageStore != null) {
        try {
          final loadedPath = await imageStore!.getImagePath(
                  scopeNamespace: session.scopeNamespace, billId: b.id) ??
              ReceiptImageMemoryStore.getBillImagePath(
                session.scopeNamespace,
                b.id,
              );
          if (disposed) return;
          attachedImagePath = loadedPath;
          imageError = null;
        } catch (e) {
          if (disposed) return;
          if (!_isUnsupportedPlatformStorageError(e)) {
            imageError = 'Chưa tải được ảnh hóa đơn cục bộ.';
          } else {
            attachedImagePath = ReceiptImageMemoryStore.getBillImagePath(
              session.scopeNamespace,
              b.id,
            );
          }
        }
      }
      for (final s in b.participantSummaries) {
        if (s.userId != ownerId && s.displayName.trim().isNotEmpty) {
          participants = [
            for (final p in participants)
              if (p.id != s.userId) p,
            BillParticipant(s.userId, s.displayName),
          ];
        }
      }
      items = b.items
          .map((i) => BillItemInput(
                name: i.name,
                unit: i.unit,
                unitPriceVnd: i.unitPriceVnd,
                quantity: i.quantity,
                categoryCode: i.categoryCode,
                beneficiaryIds:
                    i.allocations.map((a) => a.beneficiaryId).toList(),
                splitMode: i.splitMode,
                beneficiaryWeights: {
                  for (final a in i.allocations)
                    if (a.splitWeight != null) a.beneficiaryId: a.splitWeight!,
                },
              ))
          .toList();
      await refreshClaimState();
      if (disposed) return;
    } catch (e) {
      if (disposed) return;
      loadFailed = true;
      error = 'Không mở được bản nháp. Kiểm tra kết nối hoặc quyền chỉnh sửa.';
    } finally {
      if (!disposed) {
        loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> _syncCorrections() async {
    final bill = saved;
    if (disposed ||
        memory == null ||
        bill == null ||
        bill.scope.jsonValue != scope ||
        bill.groupId != groupId ||
        (bill.status == BillStatus.confirmed && confirmed == null)) return;
    try {
      await memory!.save(session, bill, items, _edits);
    } catch (_) {
      // The financial write has succeeded. Never retry it because hints failed.
    }
  }

  bool _batchCreate = false;

  Future<BillDetail> _sendSave() async {
    final i = _saveSnapshot!;
    final result = saved == null
        ? await repository.createDraft(i, idempotencyKey: saveKey!)
        : await repository.updateDraft(
            saved!.id,
            UpdateBillInput(
                expectedVersion: _saveVersion!,
                payerId: i.payerId,
                discountVnd: i.discountVnd,
                extraFeeVnd: i.extraFeeVnd,
                title: i.title,
                merchantName: i.merchantName,
                purchaseDate: i.purchaseDate,
                scope: i.scope,
                groupId: i.groupId,
                currencyCode: i.currencyCode,
                exchangeRateToVnd: i.exchangeRateToVnd,
                items: i.items),
            idempotencyKey: saveKey!);
    // An unrelated response must never receive the current receipt's photo.
    if (_batchCreate) {
      if (result.id.trim().isEmpty ||
          result.status != BillStatus.draft ||
          result.ownerId != ownerId ||
          result.scope.jsonValue != i.scope ||
          result.groupId != i.groupId ||
          result.currencyCode != i.currencyCode ||
          result.exchangeRateToVnd != i.exchangeRateToVnd ||
          result.items.length != i.items.length ||
          result.totalAmountVnd != total) {
        throw StateError('Nháp trả về không khớp hóa đơn đang lưu');
      }
      for (final (index, row) in result.items.indexed) {
        final sent = i.items[index];
        if (row.name.trim() != sent.name.trim() ||
            row.unit.trim() != sent.unit.trim() ||
            row.categoryCode != sent.categoryCode ||
            row.quantity != sent.quantity ||
            row.unitPriceVnd != sent.unitPriceVnd ||
            row.lineTotalVnd != sent.lineTotalVnd) {
          throw StateError('Dòng hàng trả về không khớp');
        }
      }
    }
    return result;
  }

  void _validateSavedTotals() {
    final b = saved!;
    if (b.scope.jsonValue != scope ||
        b.groupId != groupId ||
        b.ownerId != ownerId ||
        b.status != BillStatus.draft ||
        b.items.isEmpty ||
        b.totalAmountVnd != total ||
        b.payerId != effectivePayerId ||
        b.discountVnd != discountVnd ||
        b.extraFeeVnd != extraFeeVnd ||
        b.subtotalVnd != subtotal ||
        b.items.fold<int>(0, (s, i) => s + i.lineTotalVnd) != subtotal) {
      throw StateError('Tổng hóa đơn chưa khớp');
    }
    final raw = <String, int>{};
    for (final item in b.items) {
      if (item.quantity.lineTotalVnd(item.unitPriceVnd) != item.lineTotalVnd ||
          item.allocations.isEmpty ||
          item.allocations.fold<int>(0, (s, a) => s + a.shareAmountVnd) !=
              item.lineTotalVnd) {
        throw StateError('Phần chia chưa khớp');
      }
      for (final share in item.allocations) {
        final id = share.beneficiaryId;
        raw[id] = (raw[id] ?? 0) + share.shareAmountVnd;
      }
    }
    final savedShares = allocateBillAdjustments(raw,
        discountVnd: b.discountVnd, extraFeeVnd: b.extraFeeVnd)
      ..putIfAbsent(b.payerId, () => 0);
    if (!mapEquals(savedShares, consumed)) {
      throw StateError(
          'Phần chia trong bản nháp khác với bản xem trước. Hãy kiểm tra lại trước khi chốt.');
    }
  }

  Future<void> retryPendingImage() async {
    if (disposed || locked || saved == null || pendingImagePath == null) return;
    busy = true;
    try {
      await _persistPendingImage();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> submit({required bool confirm, String? draftKey}) async {
    if (locked) return;
    if (session.mode == AppMode.unauthenticated) {
      error = 'Cần đăng nhập hoặc chọn chế độ Khách';
      notifyListeners();
      return;
    }
    if (confirm && hasBlockingOpenClaims) {
      error = hasPendingClaimSubmissions &&
              saved?.claimStatus != BillClaimStatus.collecting
          ? 'Vẫn còn đề nghị khai phần đang chờ duyệt. Vui lòng duyệt hoặc từ chối trước khi chốt hóa đơn.'
          : 'Đợt khai phần nhóm đang mở. Vui lòng đóng thu thập khai phần trước khi chốt hóa đơn.';
      notifyListeners();
      return;
    }
    _confirmRequested = confirm;
    hasVersionConflict = false;
    try {
      input.validate(
        ownerId: ownerId,
        forConfirmation: confirm,
        groupMemberIds: scope == 'GROUP'
            ? allowedParticipants.map((p) => p.id).toSet()
            : null,
      );
      if (confirm && !canConfirm) {
        throw StateError('Kiểm tra dòng hàng và phần chia');
      }
    } catch (_) {
      if (title.trim().isEmpty) {
        error = 'Cần nhập tiêu đề hóa đơn';
      } else if (!_isValidIsoDate(purchaseDate.trim())) {
        error = 'Ngày mua phải theo dạng dd/MM/yyyy';
      } else if (scope == 'GROUP' && (groupId == null || groupId!.isEmpty)) {
        error = 'Cần chọn nhóm cho hóa đơn nhóm';
      } else if (confirm && items.isEmpty) {
        error = 'Hóa đơn phải có ít nhất một món trước khi chốt';
      } else {
        error = 'Cần có món hợp lệ và gán đủ người hưởng trước khi chốt';
      }
      notifyListeners();
      return;
    }
    busy = true;
    error = null;
    confirmKey = null;
    _confirmVersion = null;
    notifyListeners();
    try {
      _saveSnapshot = CreateBillInput.fromJson(
          jsonDecode(jsonEncode(input.toJson())) as Map<String, dynamic>);
      _saveVersion = saved?.version;
      _batchCreate = saved == null && draftKey != null;
      saveKey = _batchCreate ? draftKey : const Uuid().v4();
      saved = await _sendSave();
      saveKey = null;
      _saveSnapshot = null;
      await _persistPendingImage();
      await _syncCorrections();
      await refreshClaimState();
      if (confirm) {
        _validateSavedTotals();
        confirmKey = const Uuid().v4();
        _confirmVersion = saved!.version;
        confirmed = await repository.confirmBill(saved!.id,
            expectedVersion: _confirmVersion!, idempotencyKey: confirmKey!);
        saved = confirmed;
        confirmKey = null;
        await _syncCorrections();
      }
    } on NetworkUncertainException catch (e) {
      uncertain = e;
    } catch (e, st) {
      debugPrint('BillEditorController.submit failed: $e\n$st');
      if (e is ApiError &&
          _isRetryableUncertainError(e) &&
          (confirmKey != null || saveKey != null)) {
        uncertain = NetworkUncertainException(
            idempotencyKey: confirmKey ?? saveKey!,
            endpoint: confirmKey != null
                ? '/bills/${saved!.id}/confirm'
                : saved == null
                    ? '/bills'
                    : '/bills/${saved!.id}',
            message: e.message);
      } else {
        if (e is ApiError && e.code == 'VERSION_CONFLICT') {
          hasVersionConflict = true;
        }
        error = e is StateError ? e.message : _message(e);
      }
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  void dismissUncertain() {
    uncertain = null;
    error = null;
    saveKey = null;
    confirmKey = null;
    _saveSnapshot = null;
    _saveVersion = null;
    _confirmVersion = null;
    notifyListeners();
  }

  bool _isRetryableUncertainError(ApiError e) {
    if (e.code == 'IDEMPOTENCY_IN_PROGRESS' ||
        e.code == 'NETWORK_ERROR' ||
        e.code == 'OFFLINE') {
      return true;
    }
    final code = e.statusCode;
    return code != null && code >= 500;
  }

  /// GET is authoritative only when online. Retry retains original key/payload/version.
  Future<void> checkStatus() async {
    if (busy || uncertain == null) return;
    busy = true;
    error = null;
    notifyListeners();
    try {
      if (confirmKey != null) {
        final fetched = await repository.getBillDetail(saved!.id);
        if (fetched.isFromStaleCache) {
          throw const ApiError(
            code: 'OFFLINE',
            message: 'Đang ngoại tuyến, chưa thể kiểm tra kết quả',
          );
        }
        if (fetched.data.status == BillStatus.confirmed) {
          confirmed = fetched.data;
          saved = confirmed;
        } else if (fetched.data.status == BillStatus.draft) {
          confirmed = await repository.confirmBill(saved!.id,
              expectedVersion: _confirmVersion!, idempotencyKey: confirmKey!);
          saved = confirmed;
        } else {
          throw StateError('Trạng thái đã thay đổi. Hãy tải lại hóa đơn.');
        }
        confirmKey = null;
      } else {
        saved = await _sendSave();
        saveKey = null;
        _saveSnapshot = null;
        await _persistPendingImage();
        await _syncCorrections();
        if (_confirmRequested) {
          _validateSavedTotals();
          confirmKey = const Uuid().v4();
          _confirmVersion = saved!.version;
          confirmed = await repository.confirmBill(saved!.id,
              expectedVersion: _confirmVersion!, idempotencyKey: confirmKey!);
          saved = confirmed;
          confirmKey = null;
        }
      }
      if (confirmed != null) await _syncCorrections();
      uncertain = null;
      hasVersionConflict = false;
    } on NetworkUncertainException catch (e) {
      uncertain = e;
    } catch (e, st) {
      debugPrint('BillEditorController.checkStatus failed: $e\n$st');
      if (e is ApiError && e.code == 'IDEMPOTENCY_IN_PROGRESS') {
        uncertain = NetworkUncertainException(
            idempotencyKey: confirmKey ?? saveKey!,
            endpoint: confirmKey != null
                ? '/bills/${saved!.id}/confirm'
                : saved == null
                    ? '/bills'
                    : '/bills/${saved!.id}',
            message: e.message);
      } else if (e is ApiError && _isRetryableUncertainError(e)) {
        error = _message(e);
      } else {
        uncertain = null;
        saveKey = null;
        confirmKey = null;
        _saveSnapshot = null;
        if (e is ApiError && e.code == 'VERSION_CONFLICT') {
          hasVersionConflict = true;
        }
        error = e is StateError ? e.message : _message(e);
      }
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  String _message(Object e) => e is ApiError
      ? friendlyBillApiError(
          e,
          fallback:
              'Không thể hoàn tất. Kiểm tra dữ liệu hoặc kết nối rồi thử lại.',
        )
      : 'Không thể hoàn tất. Kiểm tra dữ liệu hoặc kết nối rồi thử lại.';

  @override
  void notifyListeners() {
    if (!disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    disposed = true;
    super.dispose();
  }
}
