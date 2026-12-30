import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../app/theme.dart';
import '../../groups/application/group_providers.dart';
import '../application/bill_providers.dart';
import '../domain/bill_repository.dart';
import 'bill_widgets.dart';

/// Displays trashed drafts and lets owners restore them with idempotency safety (UC-20).
class BillTrashScreen extends ConsumerStatefulWidget {
  const BillTrashScreen({super.key});

  @override
  ConsumerState<BillTrashScreen> createState() => _BillTrashScreenState();
}

class _BillTrashScreenState extends ConsumerState<BillTrashScreen> {
  String? _busyBillId;
  String? _error;
  NetworkUncertainException? _uncertain;
  String? _pendingKey;
  int? _pendingVersion;
  String? _pendingBillId;

  void _returnToVault(SessionState session) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/bills');
    }
  }

  Future<void> _restore(BillDetail b) async {
    if (_busyBillId != null || _uncertain != null) return;
    setState(() {
      _busyBillId = b.id;
      _error = null;
      _pendingBillId = b.id;
      _pendingVersion = b.version;
      _pendingKey = const Uuid().v4();
    });

    try {
      final restored = await ref.read(billRepositoryProvider).restoreDraft(
            b.id,
            expectedVersion: _pendingVersion!,
            idempotencyKey: _pendingKey!,
          );
      _clearPending();
      if (!mounted) return;
      _onRestored(restored);
    } on NetworkUncertainException catch (e) {
      if (!mounted) return;
      setState(() {
        _busyBillId = null;
        _uncertain = e;
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      if (e.code == 'VERSION_CONFLICT') {
        _recoverVersionConflict(b.id);
      } else if (e.code == 'IDEMPOTENCY_IN_PROGRESS') {
        setState(() {
          _busyBillId = null;
          _uncertain = NetworkUncertainException(
            idempotencyKey: _pendingKey!,
            endpoint: '/bills/${b.id}/restore',
            message: e.message,
          );
        });
      } else {
        _clearPending();
        setState(() {
          _busyBillId = null;
          _error = friendlyBillApiError(e);
        });
      }
    } catch (_) {
      if (!mounted) return;
      _clearPending();
      setState(() {
        _busyBillId = null;
        _error = 'Không thể khôi phục bản nháp. Vui lòng thử lại.';
      });
    }
  }

  Future<void> _reconcileRestore() async {
    final billId = _pendingBillId;
    final key = _pendingKey;
    final version = _pendingVersion;
    if (_busyBillId != null ||
        billId == null ||
        key == null ||
        version == null) {
      return;
    }
    setState(() {
      _busyBillId = billId;
      _error = null;
    });
    try {
      final repo = ref.read(billRepositoryProvider);
      final detail = await repo.getBillDetail(billId);
      if (!mounted) return;
      if (detail.isFromStaleCache) {
        setState(() {
          _busyBillId = null;
          _error = 'Đang ngoại tuyến, chưa thể kiểm tra kết quả khôi phục.';
        });
        return;
      }
      if (detail.data.status == BillStatus.draft) {
        _clearPending();
        if (!mounted) return;
        _onRestored(detail.data);
        return;
      }
      if (detail.data.status == BillStatus.trashed) {
        if (detail.data.version != version) {
          _recoverVersionConflict(billId);
          return;
        }
        final restored = await repo.restoreDraft(
          billId,
          expectedVersion: version,
          idempotencyKey: key,
        );
        _clearPending();
        if (!mounted) return;
        _onRestored(restored);
        return;
      }
      _clearPending();
      setState(() {
        _busyBillId = null;
        _uncertain = null;
        _error = 'Trạng thái bản nháp đã thay đổi. Vui lòng tải lại.';
      });
    } on NetworkUncertainException catch (e) {
      if (!mounted) return;
      setState(() {
        _busyBillId = null;
        _uncertain = e;
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      if (e.code == 'VERSION_CONFLICT') {
        _recoverVersionConflict(billId);
        return;
      }
      final retryable = e.code == 'IDEMPOTENCY_IN_PROGRESS' ||
          e.code == 'NETWORK_ERROR' ||
          e.code == 'OFFLINE' ||
          (e.statusCode != null && e.statusCode! >= 500);
      if (!retryable) {
        _clearPending();
      }
      setState(() {
        _busyBillId = null;
        if (!retryable) _uncertain = null;
        _error = friendlyBillApiError(e);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busyBillId = null;
        _error = 'Chưa kiểm tra được kết quả khôi phục. Vui lòng thử lại.';
      });
    }
  }

  void _recoverVersionConflict(String billId) {
    if (!mounted) return;
    _clearPending();
    setState(() {
      _busyBillId = null;
      _uncertain = null;
      _error =
          'Bản nháp đã được cập nhật từ thiết bị khác. Vui lòng xem lại trước khi khôi phục.';
    });
    ref.invalidate(billTrashListProvider);
    ref.invalidate(billListProvider);
    ref.invalidate(unfilteredBillListProvider);
    ref.invalidate(groupBillsProvider);
    ref.invalidate(billDetailProvider(billId));
  }

  void _onRestored(BillDetail restored) {
    setState(() {
      _busyBillId = null;
      _uncertain = null;
    });
    ref.invalidate(billTrashListProvider);
    ref.invalidate(billListProvider);
    ref.invalidate(unfilteredBillListProvider);
    ref.invalidate(groupBillsProvider);
    ref.invalidate(billDetailProvider(restored.id));
    if (context.canPop()) {
      context.pushReplacement('/bills/${restored.id}');
    } else {
      context.go('/bills/${restored.id}');
    }
  }

  void _clearPending() {
    _pendingBillId = null;
    _pendingKey = null;
    _pendingVersion = null;
  }

  void _dismissUncertain() {
    setState(() {
      _uncertain = null;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(billTrashListProvider);
    final session = ref.watch(billSessionProvider);

    if (_uncertain != null) {
      return PopScope(
        canPop: false,
        child: BillPage(
          title: 'Chưa rõ kết quả khôi phục',
          bottom: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton(
                key: const Key('trash-check-status'),
                onPressed: _busyBillId != null ? null : _reconcileRestore,
                child: Text(
                  _busyBillId != null ? 'Đang kiểm tra…' : 'Kiểm tra trạng thái',
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                key: const Key('trash-dismiss-uncertain'),
                onPressed: _busyBillId != null ? null : _dismissUncertain,
                child: const Text('Quay lại kiểm tra sau'),
              ),
            ],
          ),
          children: [
            ExmaCalloutCard(
              title: 'Đang kiểm tra trạng thái',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Yêu cầu khôi phục có thể đã được ghi nhận. Hãy kiểm tra trạng thái trước khi thao tác lại.',
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _error!,
                      style: const TextStyle(color: ExmaColors.dangerInk),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }

    return PopScope(
      canPop: _busyBillId == null,
      child: BillPage(
        title: 'Hóa đơn',
        onRefresh: _busyBillId != null
            ? null
            : () async {
                ref.invalidate(billTrashListProvider);
                try {
                  await ref.read(billTrashListProvider.future);
                } catch (_) {}
              },
        actions: [
          IconButton(
            key: const Key('trash-search-action'),
            tooltip: 'Tìm kiếm',
            onPressed:
                _busyBillId != null ? null : () => context.push('/search'),
            icon: const Icon(Icons.search_rounded),
          ),
        ],
        bottom: OutlinedButton(
          onPressed:
              _busyBillId != null ? null : () => _returnToVault(session),
          child: const Text('Về kho hóa đơn'),
        ),
        children: [
          VaultSegmentedToggle(
            isTrashSelected: true,
            onSelectVault:
                _busyBillId != null ? null : () => _returnToVault(session),
            onSelectTrash: null,
          ),
          const SizedBox(height: 16),
          Text(
            'Bản nháp đã bỏ',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 4),
          const Text(
            'Bản nháp đã bỏ được giữ nguyên ID và các món để khôi phục.',
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
          const SizedBox(height: 12),
          ...result.when(
            skipLoadingOnRefresh: false,
            loading: () => const [Center(child: CircularProgressIndicator())],
            error: (_, __) => [
              const Text('Không tải được danh sách thùng rác'),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => ref.invalidate(billTrashListProvider),
                child: const Text('Thử lại'),
              ),
            ],
            data: (envelope) {
              final bills = [...envelope.data]
                ..sort((a, b) => b.purchaseDate.compareTo(a.purchaseDate));
              if (bills.isEmpty) {
                return const [
                  Padding(
                    padding: EdgeInsets.only(top: 16),
                    child: ExmaEmptyState(
                      mascotSize: 68,
                      title:
                          'Thùng rác trống. Các bản nháp đã bỏ sẽ hiển thị tại đây.',
                    ),
                  ),
                ];
              }
              return [
                if (envelope.isFromStaleCache)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text('Ngoại tuyến — dữ liệu lưu có thể đã cũ'),
                  ),
                for (final b in bills)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: _busyBillId != null
                                ? null
                                : () => context.push('/bills/${b.id}'),
                            child: Row(
                              children: [
                                const ExmaBadgeIcon(Icons.delete_outline),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        b.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${formatDateVi(b.purchaseDate)} • ${scopeLabel(b.scope.jsonValue)} • ${b.items.length} món',
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  formatVnd(b.totalAmountVnd),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: ExmaColors.olive,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Align(
                            alignment: Alignment.centerRight,
                            child: FilledButton.icon(
                              key: Key('restore-bill-${b.id}'),
                              style: exmaSecondaryPillStyle().copyWith(
                                minimumSize:
                                    const WidgetStatePropertyAll(Size(0, 42)),
                                padding: const WidgetStatePropertyAll(
                                  EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                ),
                              ),
                              onPressed: envelope.isFromStaleCache ||
                                      _busyBillId != null
                                  ? null
                                  : () => _restore(b),
                              icon: const Icon(
                                Icons.restore_from_trash_outlined,
                                size: 18,
                              ),
                              label: Text(
                                _busyBillId == b.id
                                    ? 'Đang khôi phục…'
                                    : 'Khôi phục',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ];
            },
          ),
        ],
      ),
    );
  }
}
