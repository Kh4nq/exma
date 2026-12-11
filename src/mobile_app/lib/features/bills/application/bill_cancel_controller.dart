import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../domain/bill_repository.dart';
import '../presentation/bill_widgets.dart';
import 'bill_providers.dart';

/// Error codes blocking conditional bill cancellation (HD01 & HD03 §4.6).
const kCancelBlockCodes = {
  'BILL_HAS_CONFIRMED_RECEIPT',
  'BILL_HAS_PENDING_TRANSFER',
  'BILL_LOCKED_IN_SETTLEMENT',
};

/// Describes why a confirmed bill is blocked from cancellation (UC-21 2a/2b/2c).
class CancelBlockInfo {
  final String code;
  final String? blockingBatchId;
  final String? blockingTransferId;

  const CancelBlockInfo({
    required this.code,
    this.blockingBatchId,
    this.blockingTransferId,
  });

  String get title => switch (code) {
        'BILL_HAS_CONFIRMED_RECEIPT' => 'Đã có khoản thực nhận tiền',
        'BILL_HAS_PENDING_TRANSFER' => 'Đang có khoản chuyển chờ đối chiếu',
        'BILL_LOCKED_IN_SETTLEMENT' => 'Hóa đơn đã thuộc đợt tất toán',
        _ => 'Không thể hủy hóa đơn',
      };

  String get description => switch (code) {
        'BILL_HAS_CONFIRMED_RECEIPT' =>
          'Hóa đơn này đã có khoản chuyển được xác nhận nhận đủ. Hủy kèm hoàn tiền thuộc phạm vi mở rộng (MR-01) và không hỗ trợ trong phiên bản hiện tại.',
        'BILL_HAS_PENDING_TRANSFER' =>
          'Hóa đơn đang có khoản chuyển ở trạng thái chờ xác nhận hoặc cần đối chiếu. Vui lòng hoàn tất đối chiếu khoản chuyển trước khi hủy.',
        'BILL_LOCKED_IN_SETTLEMENT' =>
          'Hóa đơn đã từng nằm trong một đợt tất toán đã phát hành nên không thể hủy để tránh sai lệch nghĩa vụ.',
        _ => 'Hóa đơn hiện không đủ điều kiện hủy.',
      };
}

final billCancelProvider = ChangeNotifierProvider.autoDispose
    .family<BillCancelController, String>((ref, billId) {
  final controller = BillCancelController(
    billId: billId,
    repository: ref.watch(billRepositoryProvider),
    session: ref.watch(billSessionProvider),
  );
  controller.load();
  return controller;
});

/// Coordinates UC-21 cancel preview, blocked branches (2a/2b/2c), and atomic cancel.
class BillCancelController extends ChangeNotifier {
  final String billId;
  final BillRepository repository;
  final SessionState session;

  BillCancelController({
    required this.billId,
    required this.repository,
    required this.session,
  });

  bool loading = true;
  bool busy = false;
  bool disposed = false;
  BillDetail? bill;
  CancelPreviewDto? preview;
  CancelBlockInfo? blocked;
  BillDetail? cancelled;
  String? error;
  NetworkUncertainException? uncertain;

  String? _pendingKey;
  int? _pendingVersion;
  String? _pendingReason;

  Future<void> load() async {
    loading = true;
    error = null;
    blocked = null;
    preview = null;
    notifyListeners();
    try {
      final detail = await repository.getBillDetail(billId);
      if (detail.isFromStaleCache) {
        error =
            'Đang ngoại tuyến — cần kết nối mạng để kiểm tra điều kiện hủy.';
        return;
      }
      bill = detail.data;
      final currentUserId = effectiveSessionUserId(session);
      if (currentUserId == null || detail.data.ownerId != currentUserId) {
        error = 'Chỉ chủ hóa đơn mới có quyền hủy.';
        return;
      }
      if (detail.data.status != BillStatus.confirmed) {
        error = 'Chỉ hóa đơn đã xác nhận mới có thể hủy.';
        return;
      }
      final result = await repository.getCancelPreview(billId);
      if (!result.canCancel || result.blockCode != null) {
        blocked = CancelBlockInfo(
          code: result.blockCode ?? 'BILL_LOCKED_IN_SETTLEMENT',
          blockingBatchId: result.blockingBatchId,
          blockingTransferId: result.blockingTransferId,
        );
      } else {
        preview = result;
      }
    } on ApiError catch (e) {
      if (!_tryHandleBlockError(e)) {
        error = friendlyBillApiError(
          e,
          fallback: 'Không tải được thông tin xem trước khi hủy.',
        );
      }
    } on NetworkUncertainException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Không tải được thông tin xem trước khi hủy.';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// Submits conditional cancellation while retaining key/version/reason across timeouts.
  Future<bool> submitCancel(String rawReason) async {
    if (busy || loading || blocked != null || uncertain != null) return false;
    final targetPreview = preview;
    if (targetPreview == null) {
      error = 'Chưa có thông tin xem trước hợp lệ.';
      notifyListeners();
      return false;
    }
    final reason = rawReason.trim();
    if (reason.isEmpty) {
      error = 'Vui lòng nhập lý do hủy hóa đơn.';
      notifyListeners();
      return false;
    }

    busy = true;
    error = null;
    _pendingVersion = targetPreview.version;
    _pendingReason = reason;
    _pendingKey = const Uuid().v4();
    notifyListeners();

    try {
      cancelled = await repository.cancelBill(
        billId,
        expectedVersion: _pendingVersion!,
        reason: _pendingReason!,
        idempotencyKey: _pendingKey!,
      );
      _clearPendingMutation();
      return true;
    } on NetworkUncertainException catch (e) {
      uncertain = e;
      return false;
    } on ApiError catch (e) {
      if (e.code == 'VERSION_CONFLICT') {
        await _reloadAfterVersionConflict();
      } else if (e.code == 'IDEMPOTENCY_IN_PROGRESS') {
        uncertain = NetworkUncertainException(
          idempotencyKey: _pendingKey!,
          endpoint: '/bills/$billId/cancel',
          message: e.message,
        );
      } else if (_tryHandleBlockError(e)) {
        _clearPendingMutation();
      } else {
        _clearPendingMutation();
        error = friendlyBillApiError(
          e,
          fallback: 'Không thể hủy hóa đơn. Vui lòng thử lại.',
        );
      }
      return false;
    } catch (_) {
      _clearPendingMutation();
      error = 'Không thể hủy hóa đơn. Vui lòng thử lại.';
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Reconciles uncertain cancel state via online GET before retrying with the same key.
  Future<bool> checkStatus() async {
    if (busy || uncertain == null || _pendingKey == null) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      final fetched = await repository.getBillDetail(billId);
      if (fetched.isFromStaleCache) {
        error = 'Đang ngoại tuyến, chưa thể kiểm tra kết quả trên máy chủ.';
        return false;
      }
      if (fetched.data.status == BillStatus.cancelled) {
        cancelled = fetched.data;
        uncertain = null;
        _clearPendingMutation();
        return true;
      }
      if (fetched.data.status == BillStatus.confirmed) {
        if (fetched.data.version != _pendingVersion) {
          await _reloadAfterVersionConflict();
          return false;
        }
        cancelled = await repository.cancelBill(
          billId,
          expectedVersion: _pendingVersion!,
          reason: _pendingReason!,
          idempotencyKey: _pendingKey!,
        );
        uncertain = null;
        _clearPendingMutation();
        return true;
      }
      uncertain = null;
      _clearPendingMutation();
      error = 'Trạng thái hóa đơn đã thay đổi. Hãy tải lại.';
      return false;
    } on NetworkUncertainException catch (e) {
      uncertain = e;
      return false;
    } on ApiError catch (e) {
      if (e.code == 'VERSION_CONFLICT') {
        await _reloadAfterVersionConflict();
      } else if (e.code == 'IDEMPOTENCY_IN_PROGRESS') {
        uncertain = NetworkUncertainException(
          idempotencyKey: _pendingKey!,
          endpoint: '/bills/$billId/cancel',
          message: e.message,
        );
      } else if (_tryHandleBlockError(e)) {
        uncertain = null;
        _clearPendingMutation();
      } else {
        final retryable = e.code == 'NETWORK_ERROR' ||
            e.code == 'OFFLINE' ||
            (e.statusCode != null && e.statusCode! >= 500);
        if (!retryable) {
          uncertain = null;
          _clearPendingMutation();
        }
        error = friendlyBillApiError(
          e,
          fallback: 'Chưa kiểm tra được trạng thái. Vui lòng thử lại.',
        );
      }
      return false;
    } catch (_) {
      error = 'Chưa kiểm tra được trạng thái. Vui lòng thử lại.';
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> _reloadAfterVersionConflict() async {
    uncertain = null;
    _clearPendingMutation();
    preview = null;
    await load();
    const message =
        'Hóa đơn đã được cập nhật từ thiết bị khác. Vui lòng xem lại thông tin trước khi hủy.';
    error = error == null ? message : '$message $error';
  }

  bool _tryHandleBlockError(ApiError e) {
    if (!kCancelBlockCodes.contains(e.code)) return false;
    blocked = CancelBlockInfo(
      code: e.code,
      blockingBatchId: e.details['blocking_batch_id'] as String?,
      blockingTransferId: e.details['blocking_transfer_id'] as String?,
    );
    preview = null;
    return true;
  }

  void _clearPendingMutation() {
    _pendingKey = null;
    _pendingVersion = null;
    _pendingReason = null;
  }

  void clearError() {
    if (error == null) return;
    error = null;
    notifyListeners();
  }

  void dismissUncertain() {
    uncertain = null;
    error = null;
    notifyListeners();
  }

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
