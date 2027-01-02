import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../app/theme.dart';
import '../../../core/storage/storage_providers.dart';
import '../../../shared/currency_format.dart';
import '../../groups/application/group_providers.dart';
import '../../ocr/data/receipt_image_memory_store.dart';
import '../../ocr/presentation/receipt_image_screen.dart';
import '../../search_stats/application/search_stats_providers.dart';
import '../application/bill_providers.dart';
import '../domain/bill_repository.dart';
import 'bill_widgets.dart';

enum _DetailPendingAction { trash, restore }

/// Displays bill details, lifecycle actions (edit/trash/restore/cancel), and
/// cancelled audit trail (UC-04, UC-05, UC-20, UC-21).
class BillDetailScreen extends ConsumerStatefulWidget {
  final String billId;
  const BillDetailScreen({super.key, required this.billId});

  @override
  ConsumerState<BillDetailScreen> createState() => _BillDetailScreenState();
}

class _BillDetailScreenState extends ConsumerState<BillDetailScreen> {
  bool _busy = false;
  String? _actionError;
  NetworkUncertainException? _uncertain;
  _DetailPendingAction? _pendingAction;
  String? _pendingKey;
  int? _pendingVersion;
  String? _localImageCacheKey;
  Future<String?>? _localImageFuture;

  Future<String?> _localReceiptImageFuture(
    String scopeNamespace,
    String billId,
  ) {
    final memoryPath =
        ReceiptImageMemoryStore.getBillImagePath(scopeNamespace, billId);
    if (memoryPath != null && memoryPath.isNotEmpty) {
      return Future.value(memoryPath);
    }
    if (kIsWeb) return Future.value(null);
    final key = '$scopeNamespace|$billId';
    if (_localImageCacheKey != key || _localImageFuture == null) {
      _localImageCacheKey = key;
      _localImageFuture = () async {
        try {
          return await ref
              .read(localBillImageStoreProvider)
              .getImagePath(scopeNamespace: scopeNamespace, billId: billId);
        } catch (_) {
          return null;
        }
      }();
    }
    return _localImageFuture!;
  }

  Future<void> _reuse(
      BillDetail b, String payer, Map<String, String> names) async {
    final date = DateTime.now().toIso8601String().substring(0, 10);
    final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
              scrollable: true,
              title: const Text('Dùng lại hóa đơn'),
              content: Text([
                'Ngày mới: ${formatDateVi(date)}',
                'Nhóm: ${b.groupName ?? b.groupId ?? scopeLabel(b.scope.jsonValue)}',
                'Người ứng: $payer',
                'Người hưởng theo món',
                for (final i in b.items)
                  '${i.name} · ${i.allocations.isEmpty ? "Chưa chia" : i.allocations.map((a) => names[a.beneficiaryId] ?? a.beneficiaryId).join(", ")}',
                'Bạn có thể chỉnh lại trước khi lưu. Lượt khai phần và công nợ cũ sẽ không được sao chép.',
              ].join('\n')),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Hủy')),
                FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Tạo nháp mới')),
              ],
            ));
    if (mounted &&
        ok == true &&
        effectiveSessionUserId(ref.read(billSessionProvider)) == b.ownerId) {
      context.push('/bills/new', extra: (b, date));
    }
  }

  Future<void> _confirmAndTrash(BillDetail b) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bỏ bản nháp vào thùng rác?'),
        content: const Text(
          'Bản nháp sẽ được chuyển vào thùng rác, ẩn khỏi thành viên khác và giữ nguyên ID cùng các món để bạn khôi phục sau.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            key: const Key('confirm-trash-draft'),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Bỏ vào thùng rác'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _runTransition(b, _DetailPendingAction.trash);
  }

  Future<void> _runTransition(
    BillDetail b,
    _DetailPendingAction action,
  ) async {
    if (_busy || _uncertain != null) return;
    setState(() {
      _busy = true;
      _actionError = null;
      _pendingAction = action;
      _pendingVersion = b.version;
      _pendingKey = const Uuid().v4();
    });

    try {
      final repo = ref.read(billRepositoryProvider);
      if (action == _DetailPendingAction.trash) {
        await repo.trashDraft(
          b.id,
          expectedVersion: _pendingVersion!,
          idempotencyKey: _pendingKey!,
        );
      } else {
        await repo.restoreDraft(
          b.id,
          expectedVersion: _pendingVersion!,
          idempotencyKey: _pendingKey!,
        );
      }
      _clearPending();
      if (!mounted) return;
      _onTransitionSuccess(action);
    } on NetworkUncertainException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _uncertain = e;
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      if (e.code == 'VERSION_CONFLICT') {
        _recoverVersionConflict();
      } else if (e.code == 'IDEMPOTENCY_IN_PROGRESS') {
        setState(() {
          _busy = false;
          _uncertain = NetworkUncertainException(
            idempotencyKey: _pendingKey!,
            endpoint: action == _DetailPendingAction.trash
                ? '/bills/${b.id}/trash'
                : '/bills/${b.id}/restore',
            message: e.message,
          );
        });
      } else {
        _clearPending();
        setState(() {
          _busy = false;
          _actionError = friendlyBillApiError(e);
        });
      }
    } catch (_) {
      if (!mounted) return;
      _clearPending();
      setState(() {
        _busy = false;
        _actionError = 'Không thể cập nhật trạng thái bản nháp.';
      });
    }
  }

  Future<void> _checkUncertainStatus() async {
    final action = _pendingAction;
    final key = _pendingKey;
    final version = _pendingVersion;
    if (_busy || action == null || key == null || version == null) return;
    setState(() {
      _busy = true;
      _actionError = null;
    });
    try {
      final repo = ref.read(billRepositoryProvider);
      final fetched = await repo.getBillDetail(widget.billId);
      if (!mounted) return;
      if (fetched.isFromStaleCache) {
        setState(() {
          _busy = false;
          _actionError = 'Đang ngoại tuyến, chưa thể kiểm tra trạng thái.';
        });
        return;
      }
      final targetStatus = action == _DetailPendingAction.trash
          ? BillStatus.trashed
          : BillStatus.draft;
      if (fetched.data.status == targetStatus) {
        _clearPending();
        if (!mounted) return;
        _onTransitionSuccess(action);
        return;
      }
      if (fetched.data.version != version) {
        _recoverVersionConflict();
        return;
      }
      if (action == _DetailPendingAction.trash &&
          fetched.data.status == BillStatus.draft) {
        await repo.trashDraft(
          widget.billId,
          expectedVersion: version,
          idempotencyKey: key,
        );
        _clearPending();
        if (!mounted) return;
        _onTransitionSuccess(action);
        return;
      }
      if (action == _DetailPendingAction.restore &&
          fetched.data.status == BillStatus.trashed) {
        await repo.restoreDraft(
          widget.billId,
          expectedVersion: version,
          idempotencyKey: key,
        );
        _clearPending();
        if (!mounted) return;
        _onTransitionSuccess(action);
        return;
      }
      _clearPending();
      setState(() {
        _busy = false;
        _uncertain = null;
        _actionError = 'Trạng thái hóa đơn đã thay đổi. Vui lòng tải lại.';
      });
    } on NetworkUncertainException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _uncertain = e;
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      if (e.code == 'VERSION_CONFLICT') {
        _recoverVersionConflict();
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
        _busy = false;
        if (!retryable) _uncertain = null;
        _actionError = friendlyBillApiError(e);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _actionError = 'Chưa kiểm tra được trạng thái. Vui lòng thử lại.';
      });
    }
  }

  void _recoverVersionConflict() {
    if (!mounted) return;
    _clearPending();
    setState(() {
      _busy = false;
      _uncertain = null;
      _actionError =
          'Bản nháp đã được cập nhật từ thiết bị khác. Vui lòng xem lại trước khi thao tác.';
    });
    ref.invalidate(billListProvider);
    ref.invalidate(unfilteredBillListProvider);
    ref.invalidate(groupBillsProvider);
    ref.invalidate(billTrashListProvider);
    ref.invalidate(billDetailProvider(widget.billId));
  }

  void _onTransitionSuccess(_DetailPendingAction action) {
    setState(() {
      _busy = false;
      _uncertain = null;
    });
    ref.invalidate(billListProvider);
    ref.invalidate(unfilteredBillListProvider);
    ref.invalidate(groupBillsProvider);
    ref.invalidate(billTrashListProvider);
    ref.invalidate(billDetailProvider(widget.billId));
    ref.invalidate(searchStatsVaultBillsProvider);
    ref.invalidate(monthlyStatsProvider);
    ref.invalidate(itemSearchResultsProvider);
    ref.invalidate(priceHistoryProvider);
    if (action == _DetailPendingAction.trash) {
      if (context.canPop()) {
        context.pushReplacement('/bills/trash');
      } else {
        context.go('/bills/trash');
      }
    }
  }

  void _clearPending() {
    _pendingAction = null;
    _pendingKey = null;
    _pendingVersion = null;
  }

  void _dismissUncertain() {
    setState(() {
      _uncertain = null;
      _actionError = null;
    });
    ref.invalidate(billDetailProvider(widget.billId));
  }

  @override
  Widget build(BuildContext context) {
    if (_uncertain != null) {
      return PopScope(
        canPop: false,
        child: BillPage(
          title: 'Chưa rõ kết quả thao tác',
          bottom: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton(
                key: const Key('detail-check-status'),
                onPressed: _busy ? null : _checkUncertainStatus,
                child: Text(_busy ? 'Đang kiểm tra…' : 'Kiểm tra trạng thái'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                key: const Key('detail-dismiss-uncertain'),
                onPressed: _busy ? null : _dismissUncertain,
                child: const Text('Quay lại kiểm tra sau'),
              ),
            ],
          ),
          children: [
            billCard(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.hourglass_top_rounded,
                    size: 44,
                    color: Color(0xFF4A582C),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Yêu cầu có thể đã được ghi nhận. Hãy kiểm tra trạng thái trước khi thực hiện lại.',
                  ),
                  if (_actionError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _actionError!,
                      style: const TextStyle(color: Colors.red),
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
      canPop: !_busy,
      child: ref.watch(billDetailProvider(widget.billId)).when(
            skipLoadingOnRefresh: false,
            loading: () => const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
            error: (e, st) => BillPage(
              title: 'Chi tiết hóa đơn',
              children: [
                const Text('Không tải được hóa đơn'),
                TextButton(
                  onPressed: () =>
                      ref.invalidate(billDetailProvider(widget.billId)),
                  child: const Text('Thử lại'),
                ),
              ],
            ),
            data: (envelope) {
              final b = envelope.data;
              final session = ref.watch(billSessionProvider);
              final currentUserId = effectiveSessionUserId(session);
              final isOwner = currentUserId != null && b.ownerId == currentUserId;
              final isOwnerOnline = isOwner && !envelope.isFromStaleCache;
              final group = b.scope == BillScopeType.group && b.groupId != null
                  ? ref.watch(groupDetailProvider(b.groupId!)).valueOrNull?.data
                  : null;
              final canSettleGroup = b.scope == BillScopeType.group &&
                  b.groupId != null &&
                  currentUserId != null &&
                  (group != null ? group.ownerId == currentUserId : isOwner);
              final names = {
                for (final p in b.participantSummaries)
                  if (p.displayName.trim().isNotEmpty) p.userId: p.displayName,
                for (final i in b.items)
                  for (final a in i.allocations)
                    if (a.displayName.trim().isNotEmpty)
                      a.beneficiaryId: a.displayName,
                if (currentUserId != null &&
                    session.displayName != null &&
                    session.displayName!.trim().isNotEmpty)
                  currentUserId: session.displayName!,
              };
              final payer = names[b.payerId] ?? b.payerId;
              final headerMeta = [
                formatDateVi(b.purchaseDate),
                if (b.merchantName != null &&
                    b.merchantName!.trim().isNotEmpty)
                  b.merchantName!.trim(),
              ].join(' • ');
              final hasOpenDebt = b.obligations.any(
                (o) =>
                    o.status != ObligationStatus.voided &&
                    o.remainingAmountVnd > 0,
              );

              final List<Widget>? headerActions = isOwnerOnline &&
                      (b.status == BillStatus.draft ||
                          b.status == BillStatus.confirmed)
                  ? [
                      PopupMenuButton<String>(
                        key: const Key('bill-detail-more-menu'),
                        enabled: !_busy,
                        tooltip: 'Thao tác khác',
                        onSelected: (value) {
                          if (value == 'trash') {
                            _confirmAndTrash(b);
                          } else if (value == 'cancel') {
                            context.push('/bills/${b.id}/cancel');
                          }
                        },
                        itemBuilder: (_) => [
                          if (b.status == BillStatus.draft)
                            const PopupMenuItem<String>(
                              value: 'trash',
                              key: Key('trash-draft-button'),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.delete_outline,
                                    color: ExmaColors.dangerInk,
                                    size: 20,
                                  ),
                                  SizedBox(width: 10),
                                  Flexible(
                                    child: Text(
                                      'Bỏ vào thùng rác',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: ExmaColors.dangerInk,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (b.status == BillStatus.confirmed)
                            const PopupMenuItem<String>(
                              value: 'cancel',
                              key: Key('cancel-bill-button'),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.cancel_outlined,
                                    color: ExmaColors.dangerInk,
                                    size: 20,
                                  ),
                                  SizedBox(width: 10),
                                  Flexible(
                                    child: Text(
                                      'Hủy hóa đơn',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: ExmaColors.dangerInk,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: Center(
                            child: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(color: ExmaColors.border),
                              ),
                              child: const Icon(
                                Icons.more_vert_rounded,
                                size: 22,
                                color: ExmaColors.pastelInk,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ]
                  : null;

              Widget? bottomCta;
              if (b.status == BillStatus.draft && isOwnerOnline) {
                bottomCta = FilledButton(
                  key: const Key('edit-draft-button'),
                  onPressed: _busy
                      ? null
                      : () async {
                          await context.push('/bills/${b.id}/edit');
                          if (!mounted) return;
                          setState(() {
                            _localImageCacheKey = null;
                            _localImageFuture = null;
                          });
                          ref.invalidate(billDetailProvider(widget.billId));
                        },
                  child: const Text('Sửa bản nháp'),
                );
              } else if (b.status == BillStatus.draft &&
                  !isOwner &&
                  b.scope == BillScopeType.group &&
                  !envelope.isFromStaleCache &&
                  !session.isGuest) {
                bottomCta = FilledButton.icon(
                  key: const Key('open-bill-claims-button'),
                  onPressed: _busy
                      ? null
                      : () => context.push('/bills/${b.id}/claims'),
                  icon: const Icon(Icons.playlist_add_check_outlined),
                  label: const Text('Khai phần sử dụng'),
                );
              } else if (b.status == BillStatus.trashed && isOwnerOnline) {
                bottomCta = FilledButton.icon(
                  key: const Key('restore-draft-button'),
                  onPressed: _busy
                      ? null
                      : () => _runTransition(b, _DetailPendingAction.restore),
                  icon: const Icon(Icons.restore_from_trash_outlined),
                  label: Text(_busy ? 'Đang khôi phục…' : 'Khôi phục bản nháp'),
                );
              } else if (b.status == BillStatus.confirmed &&
                  !session.isGuest &&
                  b.activeSettlementBatchId != null &&
                  b.activeSettlementBatchId!.isNotEmpty) {
                bottomCta = FilledButton.icon(
                  key: const Key('detail-open-settlement-batch'),
                  onPressed: () => context.push(
                    '/settlements/${b.activeSettlementBatchId}',
                  ),
                  icon: const Icon(Icons.receipt_outlined),
                  label: const Text('Xem đợt tất toán đang mở'),
                );
              } else if (b.status == BillStatus.confirmed &&
                  !session.isGuest &&
                  hasOpenDebt) {
                bottomCta = FilledButton.icon(
                  key: const Key('detail-settle-cta'),
                  onPressed: () {
                    if (canSettleGroup) {
                      context.push(
                        '/settlements/new?scope=GROUP&groupId=${b.groupId}',
                      );
                    } else {
                      context.go('/debts');
                    }
                  },
                  icon: const Icon(Icons.account_balance_wallet_outlined),
                  label: Text(
                    canSettleGroup
                        ? 'Tất toán công nợ nhóm'
                        : 'Xem & tất toán công nợ',
                  ),
                );
              }

              return BillPage(
                title: 'Chi tiết hóa đơn',
                actions: headerActions,
                onRefresh: _busy
                    ? null
                    : () async {
                        setState(() {
                          _localImageCacheKey = null;
                          _localImageFuture = null;
                        });
                        ref.invalidate(billDetailProvider(widget.billId));
                        try {
                          await ref
                              .read(billDetailProvider(widget.billId).future);
                        } catch (_) {}
                      },
                bottom: bottomCta,
                children: [
                  if (envelope.isFromStaleCache)
                    const Text('Ngoại tuyến — dữ liệu lưu có thể đã cũ'),
                  if (_actionError != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        _actionError!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  FutureBuilder<String?>(
                    future: _localReceiptImageFuture(
                      session.scopeNamespace,
                      b.id,
                    ),
                    builder: (context, snap) {
                      final path = snap.data;
                      if (path == null || path.isEmpty) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: OutlinedButton.icon(
                            key: const Key('detail-view-receipt'),
                            icon: const Icon(Icons.image_outlined, size: 18),
                            label: const Text('Xem ảnh hóa đơn gốc'),
                            onPressed: () => Navigator.of(context).push<void>(
                              MaterialPageRoute(
                                builder: (_) => ReceiptImageScreen(path: path),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ExmaAvatar(payer, size: 36),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      b.title,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge,
                                    ),
                                    Text(headerMeta),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: ExmaColors.cream,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: ExmaColors.border),
                            ),
                            child: Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Tổng hóa đơn',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: ExmaColors.olive,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    formatVnd(b.totalAmountVnd),
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: ExmaColors.pastelInk,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Người ứng: $payer • ${scopeLabel(b.scope.jsonValue)}',
                              ),
                              if (isOwnerOnline &&
                                  b.status != BillStatus.trashed)
                                ActionChip(
                                    avatar: const Icon(Icons.copy_outlined,
                                        size: 16),
                                    label: const Text('Dùng lại hóa đơn'),
                                    onPressed: _busy
                                        ? null
                                        : () => _reuse(b, payer, names)),
                              if (b.discountVnd != 0 || b.extraFeeVnd != 0)
                                Text(
                                    'Tạm tính ${formatVnd(b.subtotalVnd)} • Giảm ${formatVnd(b.discountVnd)} • VAT/phí ${formatVnd(b.extraFeeVnd)}'),
                              if (b.scope == BillScopeType.group &&
                                  (b.groupName != null || b.groupId != null))
                                ActionChip(
                                  key: const Key('detail-open-group-chip'),
                                  visualDensity: VisualDensity.compact,
                                  avatar: const Icon(
                                    Icons.groups_outlined,
                                    size: 16,
                                    color: ExmaColors.olive,
                                  ),
                                  label: Text(b.groupName ?? 'Nhóm'),
                                  onPressed: !session.isGuest &&
                                          b.groupId != null
                                      ? () =>
                                          context.push('/groups/${b.groupId}')
                                      : null,
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              ExmaPillBadge(
                                statusLabel(b.status),
                                backgroundColor: b.status == BillStatus.cancelled
                                    ? ExmaColors.dangerBg
                                    : ExmaColors.pastel,
                                textColor: b.status == BillStatus.cancelled
                                    ? ExmaColors.dangerInk
                                    : ExmaColors.olive,
                              ),
                              if (b.status == BillStatus.confirmed &&
                                  b.paymentStatus !=
                                      BillPaymentStatus.notApplicable)
                                ExmaPillBadge(
                                  'Thanh toán: ${paymentStatusLabel(b.paymentStatus)}',
                                  backgroundColor: ExmaColors.mintReceiveBg,
                                  textColor: ExmaColors.olive,
                                ),
                              if (b.status == BillStatus.draft &&
                                  b.scope == BillScopeType.group &&
                                  b.claimStatus != BillClaimStatus.none)
                                ExmaPillBadge(claimStatusLabel(b.claimStatus)),
                              if (b.currencyCode != 'VND') ...[
                                ExmaPillBadge(
                                  'Tiền tệ: ${b.currencyCode} · 1 ${b.currencyCode} = ${formatVnd(b.exchangeRateToVnd)}',
                                  backgroundColor: ExmaColors.pastel,
                                  textColor: ExmaColors.pastelInk,
                                ),
                                ExmaPillBadge(
                                  '~${formatForeignApprox(b.totalAmountVnd, b.currencyCode, b.exchangeRateToVnd)}',
                                  backgroundColor: ExmaColors.mintReceiveBg,
                                  textColor: ExmaColors.olive,
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (b.status == BillStatus.draft &&
                      b.scope == BillScopeType.group &&
                      isOwner &&
                      !envelope.isFromStaleCache &&
                      !session.isGuest) ...[
                    const SizedBox(height: 8),
                    ExmaSecondaryPillButton(
                      key: const Key('open-bill-claims-button'),
                      onPressed: _busy
                          ? null
                          : () => context.push('/bills/${b.id}/claims'),
                      icon: const Icon(Icons.playlist_add_check_outlined),
                      child: const Text('Quản lý khai phần nhóm'),
                    ),
                  ],
                  if (b.status == BillStatus.trashed && isOwnerOnline)
                    ExmaCalloutCard(
                      title: 'Bản nháp đang ở thùng rác',
                      accentBar: true,
                      child: const Text(
                        'Bạn có thể khôi phục để tiếp tục chỉnh sửa hoặc xác nhận.',
                        style: TextStyle(color: ExmaColors.pastelInk),
                      ),
                    ),
                  if (b.status == BillStatus.confirmed &&
                      !session.isGuest &&
                      (b.activeSettlementBatchId == null ||
                          b.activeSettlementBatchId!.isEmpty) &&
                      hasOpenDebt &&
                      canSettleGroup)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => context.go('/debts'),
                        child: const Text('Xem tổng hợp công nợ'),
                      ),
                    ),
                  if (b.status == BillStatus.cancelled)
                    ExmaCalloutCard(
                      title: 'Thông tin hủy hóa đơn',
                      backgroundColor: ExmaColors.dangerBg,
                      borderColor: const Color(0xFFF3C8C2),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Lý do: ${b.cancelReason ?? 'Không có'}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: ExmaColors.dangerInk,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Người hủy: ${names[b.cancelledBy] ?? b.cancelledBy ?? 'Chủ hóa đơn'}',
                          ),
                          if (b.cancelledAt != null)
                            Text(
                              'Thời điểm: ${formatDateTimeVi(b.cancelledAt!)}',
                            ),
                          const SizedBox(height: 6),
                          const Text(
                            'Bản gốc được giữ nguyên; các khoản nợ liên quan đã được hủy và không tính vào thống kê chi tiêu.',
                          ),
                        ],
                      ),
                    ),
                  const ExmaSectionLabel('CHI TIẾT CÁC MÓN'),
                  for (final i in b.items)
                    billCard(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const ExmaBadgeIcon(
                                Icons.restaurant_outlined,
                                size: 38,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      i.name,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                    Text(
                                      '${i.quantity} ${i.unit} × ${formatVnd(i.unitPriceVnd)} • ${categoryLabel(i.categoryCode)}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                formatVnd(i.lineTotalVnd),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: ExmaColors.olive,
                                ),
                              ),
                            ],
                          ),
                          if (i.allocations.isNotEmpty) ...[
                            const Divider(height: 16),
                            if (i.splitMode != 'EQUAL')
                              Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text(
                                  i.splitMode == 'PERCENT'
                                      ? 'Chia theo phần trăm (%)'
                                      : 'Chia theo tỷ lệ',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(color: ExmaColors.mutedInk),
                                ),
                              ),
                            for (final a in i.allocations)
                              amountRow(
                                a.splitWeight == null
                                    ? a.displayName
                                    : i.splitMode == 'PERCENT'
                                        ? '${a.displayName} (${a.splitWeight}%)'
                                        : '${a.displayName} (${a.splitWeight} phần)',
                                a.shareAmountVnd,
                              ),
                          ],
                        ],
                      ),
                    ),
                  billCard(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Phần sử dụng',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        for (final p in b.participantSummaries)
                          amountRow(p.displayName, p.consumedVnd),
                      ],
                    ),
                  ),
                  billCard(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Khoản nợ phát sinh',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        if (b.obligations.isEmpty)
                          const Text('Không phát sinh nợ'),
                        for (final o in b.obligations)
                          amountRow(
                            switch (o.status) {
                              ObligationStatus.voided =>
                                '${names[o.debtorId] ?? o.debtorId} trả ${names[o.creditorId] ?? o.creditorId} (Đã hủy)',
                              ObligationStatus.settled =>
                                '${names[o.debtorId] ?? o.debtorId} trả ${names[o.creditorId] ?? o.creditorId} (Đã tất toán)',
                              ObligationStatus.reserved =>
                                '${names[o.debtorId] ?? o.debtorId} trả ${names[o.creditorId] ?? o.creditorId} (Đang tất toán)',
                              ObligationStatus.open =>
                                '${names[o.debtorId] ?? o.debtorId} trả ${names[o.creditorId] ?? o.creditorId}',
                            },
                            switch (o.status) {
                              ObligationStatus.voided => 0,
                              ObligationStatus.settled => o.originalAmountVnd,
                              _ => o.remainingAmountVnd,
                            },
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
    );
  }
}
