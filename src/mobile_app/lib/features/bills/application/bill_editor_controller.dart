import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/domain/bill_splitter.dart';
import '../../../core/storage/local_bill_image_store.dart';
import '../../../core/storage/storage_providers.dart';
import '../../ocr/application/ocr_review_controller.dart';
import '../domain/bill_repository.dart';
import 'bill_providers.dart';

final billEditorProvider = ChangeNotifierProvider.autoDispose
    .family<BillEditorController, String>((ref, id) {
  final c = BillEditorController(
    ref.watch(billRepositoryProvider),
    ref.watch(billSessionProvider),
    ref.read(billParticipantsProvider),
    ref.read(billGroupsProvider),
    imageStore: ref.watch(localBillImageStoreProvider),
  );
  ref.listen<List<BillParticipant>>(
    billParticipantsProvider,
    (_, next) => c.updateParticipants(next),
  );
  ref.listen<List<BillGroup>>(
    billGroupsProvider,
    (_, next) => c.updateGroups(next),
  );
  if (id != 'new') c.load(id);
  return c;
});

bool _isValidIsoDate(String value) =>
    RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value) &&
    DateTime.tryParse(value)?.toIso8601String().substring(0, 10) == value;

class BillEditorController extends ChangeNotifier {
  final BillRepository repository;
  final SessionState session;
  final LocalBillImageStore? imageStore;
  List<BillParticipant> participants;
  List<BillGroup> groups;

  BillEditorController(
    this.repository,
    this.session,
    List<BillParticipant> initialParticipants,
    List<BillGroup> initialGroups, {
    this.imageStore,
  })  : participants = List.of(initialParticipants),
        groups = List.of(initialGroups);

  String title = '',
      merchantName = '',
      purchaseDate = DateTime.now().toIso8601String().substring(0, 10),
      scope = 'PERSONAL';
  bool purchaseDateEdited = false;
  String? groupId;
  String? pendingImagePath;
  String? attachedImagePath;
  String? imageError;
  List<BillItemInput> items = [];
  BillDetail? saved, confirmed;
  int step = 0;
  bool busy = false, loading = false, disposed = false, loadFailed = false;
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

  void updateGroups(List<BillGroup> next) {
    groups = List.of(next);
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
        p.id: p
    }.values.toList();
  }

  String nameOf(String id) => id == ownerId
      ? ownerName
      : allowedParticipants
              .where((p) => p.id == id)
              .map((p) => p.name)
              .firstOrNull ??
          id;

  int get total => items.fold(0, (s, i) => s + i.lineTotalVnd);

  Map<String, int> get consumed {
    final totals = <String, int>{ownerId: 0};
    for (final item in items) {
      if (item.beneficiaryIds.isEmpty) continue;
      for (final e in splitAmountVnd(
              lineTotalVnd: item.lineTotalVnd,
              beneficiaryIds: item.beneficiaryIds)
          .entries) {
        totals.update(e.key, (v) => v + e.value, ifAbsent: () => e.value);
      }
    }
    return totals;
  }

  CreateBillInput get input => CreateBillInput(
      title: title.trim(),
      merchantName: merchantName.trim().isEmpty ? null : merchantName.trim(),
      purchaseDate: purchaseDate,
      scope: scope,
      groupId: groupId,
      items: List.unmodifiable(items));

  bool get canConfirm {
    try {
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

  BillItemInput _withIds(BillItemInput i, List<String> ids) => BillItemInput(
      name: i.name,
      unit: i.unit,
      unitPriceVnd: i.unitPriceVnd,
      quantity: i.quantity,
      categoryCode: i.categoryCode,
      beneficiaryIds: ids);

  void setScope(String value, {String? group}) {
    if (locked) return;
    if (value == 'GROUP' && session.mode != AppMode.authenticated) {
      error = 'Cần đăng nhập để chọn Nhóm';
      notifyListeners();
      return;
    }
    scope = value;
    groupId = value == 'GROUP' ? group : null;
    final allowed = allowedParticipants.map((p) => p.id).toSet();
    items = items
        .map((i) => _withIds(
            i,
            value == 'PERSONAL'
                ? [ownerId]
                : i.beneficiaryIds.where(allowed.contains).toList()))
        .toList();
    changed();
  }

  void putItem(BillItemInput item, {int? index}) {
    if (locked) return;
    final ids = scope == 'PERSONAL' ? [ownerId] : item.beneficiaryIds;
    if (!ids.every(allowedParticipants.map((p) => p.id).toSet().contains)) {
      throw ArgumentError('Người hưởng không thuộc phạm vi');
    }
    final value = _withIds(item, ids);
    if (index == null) {
      items = [...items, value];
    } else {
      items = [...items]..[index] = value;
    }
    changed();
  }

  bool appendOcrItems(List<BillItemInput> incoming) {
    if (disposed || locked || incoming.isEmpty) return false;
    final appended = incoming
        .map((i) => _withIds(i, scope == 'PERSONAL' ? [ownerId] : const []))
        .toList();
    items = [...items, ...appended];
    step = 1;
    changed();
    return true;
  }

  bool applyOcrPayload(OcrApplyPayload payload) {
    if (!appendOcrItems(payload.items)) return false;
    final guessMerchant = payload.merchantGuess?.trim();
    if (merchantName.trim().isEmpty &&
        guessMerchant != null &&
        guessMerchant.isNotEmpty) {
      merchantName = guessMerchant;
    }
    final guessDate = payload.purchaseDateGuess?.trim();
    if (guessDate != null &&
        _isValidIsoDate(guessDate) &&
        (purchaseDate.trim().isEmpty ||
            (!purchaseDateEdited && saved == null))) {
      purchaseDate = guessDate;
      purchaseDateEdited = true;
    }
    final scannedPath = payload.imagePath?.trim();
    if (scannedPath != null && scannedPath.isNotEmpty) {
      pendingImagePath = scannedPath;
    }
    changed();
    return true;
  }

  Future<void> _persistPendingImage() async {
    final billId = saved?.id;
    final path = pendingImagePath;
    if (billId == null || path == null || path.isEmpty || imageStore == null)
      return;
    try {
      await imageStore!.attachImage(
        scopeNamespace: session.scopeNamespace,
        billId: billId,
        localFilePath: path,
      );
      attachedImagePath = path;
      pendingImagePath = null;
      imageError = null;
    } catch (_) {
      imageError =
          'Chưa lưu được ảnh hóa đơn. Ảnh vẫn được giữ để thử lại khi lưu nháp.';
    }
  }

  void removeItem(int index) {
    if (!locked) {
      items = [...items]..removeAt(index);
      changed();
    }
  }

  Future<void> load(String id) async {
    loading = true;
    loadFailed = false;
    notifyListeners();
    try {
      final result = await repository.getBillDetail(id);
      if (result.isFromStaleCache) {
        throw StateError('Cần kết nối để sửa hóa đơn');
      }
      final b = result.data;
      if (b.ownerId != ownerId || b.status != BillStatus.draft) {
        throw StateError('Chỉ chủ được sửa bản nháp');
      }
      saved = b;
      title = b.title;
      merchantName = b.merchantName ?? '';
      purchaseDate = b.purchaseDate;
      purchaseDateEdited = true;
      scope = b.scope.jsonValue;
      groupId = b.groupId;
      try {
        attachedImagePath = await imageStore?.getImagePath(
            scopeNamespace: session.scopeNamespace, billId: b.id);
      } catch (_) {
        imageError = 'Chưa tải được ảnh hóa đơn cục bộ.';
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
                  i.allocations.map((a) => a.beneficiaryId).toList()))
          .toList();
    } catch (e) {
      loadFailed = true;
      error = 'Không mở được bản nháp. Kiểm tra kết nối hoặc quyền chỉnh sửa.';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<BillDetail> _sendSave() {
    final i = _saveSnapshot!;
    return saved == null
        ? repository.createDraft(i, idempotencyKey: saveKey!)
        : repository.updateDraft(
            saved!.id,
            UpdateBillInput(
                expectedVersion: _saveVersion!,
                title: i.title,
                merchantName: i.merchantName,
                purchaseDate: i.purchaseDate,
                scope: i.scope,
                groupId: i.groupId,
                items: i.items),
            idempotencyKey: saveKey!);
  }

  void _validateSavedTotals() {
    final b = saved!;
    if (b.scope.jsonValue != scope ||
        b.groupId != groupId ||
        b.ownerId != ownerId ||
        b.status != BillStatus.draft ||
        b.items.isEmpty ||
        b.totalAmountVnd != total ||
        b.items.fold<int>(0, (s, i) => s + i.lineTotalVnd) != total) {
      throw StateError('Tổng hóa đơn chưa khớp');
    }
    for (final item in b.items) {
      if (item.quantity.lineTotalVnd(item.unitPriceVnd) != item.lineTotalVnd ||
          item.allocations.isEmpty ||
          item.allocations.fold<int>(0, (s, a) => s + a.shareAmountVnd) !=
              item.lineTotalVnd) {
        throw StateError('Phần chia chưa khớp');
      }
    }
  }

  Future<void> submit({required bool confirm}) async {
    if (locked) return;
    if (session.mode == AppMode.unauthenticated) {
      error = 'Cần đăng nhập hoặc chọn chế độ Khách';
      notifyListeners();
      return;
    }
    _confirmRequested = confirm;
    try {
      input.validate(ownerId: ownerId, forConfirmation: confirm);
      if (confirm && !canConfirm) {
        throw StateError('Kiểm tra dòng hàng và phần chia');
      }
    } catch (_) {
      error = 'Cần có món hợp lệ và gán đủ người hưởng trước khi chốt';
      notifyListeners();
      return;
    }
    busy = true;
    error = null;
    notifyListeners();
    try {
      _saveSnapshot = CreateBillInput.fromJson(
          jsonDecode(jsonEncode(input.toJson())) as Map<String, dynamic>);
      _saveVersion = saved?.version;
      saveKey = const Uuid().v4();
      saved = await _sendSave();
      saveKey = null;
      _saveSnapshot = null;
      await _persistPendingImage();
      if (confirm) {
        _validateSavedTotals();
        confirmKey = const Uuid().v4();
        _confirmVersion = saved!.version;
        confirmed = await repository.confirmBill(saved!.id,
            expectedVersion: _confirmVersion!, idempotencyKey: confirmKey!);
        saved = confirmed;
        confirmKey = null;
      }
    } on NetworkUncertainException catch (e) {
      uncertain = e;
    } catch (e) {
      if (e is ApiError && e.code == 'IDEMPOTENCY_IN_PROGRESS') {
        uncertain = NetworkUncertainException(
            idempotencyKey: confirmKey ?? saveKey!,
            endpoint: confirmKey != null
                ? '/bills/${saved!.id}/confirm'
                : saved == null
                    ? '/bills'
                    : '/bills/${saved!.id}',
            message: e.message);
      } else {
        error = _message(e);
      }
    } finally {
      busy = false;
      notifyListeners();
    }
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
          throw StateError('Đang ngoại tuyến, chưa thể kiểm tra kết quả');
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
      uncertain = null;
    } on NetworkUncertainException catch (e) {
      uncertain = e;
    } catch (e) {
      if (e is ApiError && e.code == 'IDEMPOTENCY_IN_PROGRESS') {
        uncertain = NetworkUncertainException(
            idempotencyKey: confirmKey ?? saveKey!,
            endpoint: confirmKey != null
                ? '/bills/${saved!.id}/confirm'
                : saved == null
                    ? '/bills'
                    : '/bills/${saved!.id}',
            message: e.message);
      } else {
        error = _message(e);
      }
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  String _message(Object e) => e is ApiError
      ? '${e.message} (${e.code})'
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
