import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../app/theme.dart';
import '../../../core/domain/bill_splitter.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/domain/bill_repository.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../application/group_providers.dart';
import '../domain/group_models.dart';

/// `/claims/:requestId` screen (`UI-14`, `UI-15`, `UI-67`): lets a group member
/// pick consumed items (or `Không sử dụng`), preview estimated share, see
/// rejection reason if asked to re-select, and submit bound to `content_version`.
class ClaimSubmissionScreen extends ConsumerWidget {
  final String claimRequestId;
  const ClaimSubmissionScreen({super.key, required this.claimRequestId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ctxAsync = ref.watch(memberClaimRequestContextProvider(claimRequestId));
    final canPop = Navigator.of(context).canPop();

    return ctxAsync.when(
      skipLoadingOnRefresh: true,
      loading: () => const BillPage(
        title: 'Chọn món bạn dùng',
        children: [
          Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      ),
      error: (e, _) => BillPage(
        title: 'Chọn món bạn dùng',
        bottom: !canPop
            ? ExmaSecondaryPillButton(
                key: const Key('claim-error-go-vault'),
                onPressed: () => context.go('/bills'),
                child: const Text(
                  'Về kho hóa đơn',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              )
            : null,
        children: [
          Text(
            e is ApiError
                ? formatGroupApiError(
                    e,
                    fallback: 'Không mở được yêu cầu chọn món này.',
                  )
                : 'Không mở được yêu cầu chọn món này.',
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => ref.invalidate(
              memberClaimRequestContextProvider(claimRequestId),
            ),
            child: const Text('Thử lại'),
          ),
        ],
      ),
      data: (ctx) => ClaimSubmissionBody(
        bill: ctx.bill,
        group: ctx.group,
        claimRequest: ctx.claimRequest,
        onSubmitted: () async {
          ref.invalidate(memberClaimRequestContextProvider(claimRequestId));
          ref.invalidate(billDetailProvider(ctx.bill.id));
          try {
            await ref.read(
              memberClaimRequestContextProvider(claimRequestId).future,
            );
          } catch (_) {}
        },
      ),
    );
  }
}

class ClaimSubmissionBody extends ConsumerStatefulWidget {
  final BillDetail bill;
  final GroupDetailDto? group;
  final ClaimRequestDto claimRequest;
  final Future<void> Function() onSubmitted;

  const ClaimSubmissionBody({
    super.key,
    required this.bill,
    this.group,
    required this.claimRequest,
    required this.onSubmitted,
  });

  @override
  ConsumerState<ClaimSubmissionBody> createState() =>
      _ClaimSubmissionBodyState();
}

class _ClaimSubmissionBodyState extends ConsumerState<ClaimSubmissionBody> {
  final Set<String> _selectedIds = {};
  bool _notUsed = false;
  bool _initialized = false;
  bool _busy = false;
  String? _message;
  bool _isError = false;
  String? _pendingSubmitKey;

  @override
  void didUpdateWidget(covariant ClaimSubmissionBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bill.id != widget.bill.id ||
        oldWidget.bill.contentVersion != widget.bill.contentVersion ||
        oldWidget.claimRequest.id != widget.claimRequest.id) {
      _initialized = false;
      _selectedIds.clear();
      _notUsed = false;
      _pendingSubmitKey = null;
    }
  }

  void _syncInitialSelection(String? myUserId) {
    if (_initialized || myUserId == null) return;
    _initialized = true;
    final validItemIds = {for (final i in widget.bill.items) i.id};
    final latestMine = widget.claimRequest.submissions
        .where((s) =>
            s.memberId == myUserId &&
            s.billContentVersion == widget.bill.contentVersion &&
            s.status != 'SUPERSEDED')
        .firstOrNull;
    if (latestMine != null) {
      final filtered =
          latestMine.selectedItemIds.where(validItemIds.contains).toList();
      _notUsed = latestMine.notUsed && filtered.isEmpty;
      _selectedIds
        ..clear()
        ..addAll(filtered);
      return;
    }
    for (final item in widget.bill.items) {
      if (item.allocations.any((a) => a.beneficiaryId == myUserId)) {
        _selectedIds.add(item.id);
      }
    }
  }

  Future<void> _handleRefresh() => widget.onSubmitted();

  void _openBillDetail(BuildContext context) {
    final matches =
        GoRouter.of(context).routerDelegate.currentConfiguration.matches;
    final prevLoc =
        matches.length >= 2 ? matches[matches.length - 2].matchedLocation : null;
    if (prevLoc == '/bills/${widget.bill.id}' &&
        Navigator.of(context).canPop()) {
      context.pop();
    } else if (Navigator.of(context).canPop()) {
      context.push('/bills/${widget.bill.id}');
    } else {
      context.go('/bills/${widget.bill.id}');
    }
  }

  String _describeSubmissionItems(ClaimSubmissionDto sub) {
    if (sub.notUsed || sub.selectedItemIds.isEmpty) {
      return 'Không sử dụng món nào';
    }
    final byId = {for (final i in widget.bill.items) i.id: i.name};
    return sub.selectedItemIds.map((id) => byId[id] ?? 'Món đã chọn').join(', ');
  }

  String _coSharerSubtitle(BillItem item, String myUserId) {
    final others = item.allocations
        .where((a) => a.beneficiaryId != myUserId)
        .map((a) => a.displayName)
        .toList();
    if (others.isNotEmpty) {
      return 'Đang chia cùng: ${others.join(', ')}';
    }
    if (item.allocations.any((a) => a.beneficiaryId == myUserId)) {
      return 'Hiện chỉ có bạn trên món này';
    }
    return 'Chưa có người chọn món này';
  }

  int _estimatedMyShare(String myUserId) {
    if (_notUsed || _selectedIds.isEmpty) return 0;
    var sum = 0;
    for (final item in widget.bill.items) {
      if (!_selectedIds.contains(item.id)) continue;
      final beneficiaries = <String>{
        for (final a in item.allocations) a.beneficiaryId,
        myUserId,
      }.toList();
      final split = splitAmountVnd(
        lineTotalVnd: item.lineTotalVnd,
        beneficiaryIds: beneficiaries,
      );
      sum += split[myUserId] ?? 0;
    }
    return sum;
  }

  Future<void> _submit(String myUserId) async {
    if (_busy) return;
    if (!_notUsed && _selectedIds.isEmpty) {
      setState(() {
        _message =
            'Hãy chọn ít nhất một món bạn dùng hoặc bật "Không sử dụng món nào".';
        _isError = true;
      });
      return;
    }

    final key = _pendingSubmitKey ?? const Uuid().v4();
    setState(() {
      _busy = true;
      _pendingSubmitKey = key;
      _message = null;
      _isError = false;
    });

    try {
      await ref.read(groupRepositoryProvider).submitClaimByRequestId(
            widget.claimRequest.id,
            expectedContentVersion: widget.bill.contentVersion,
            selectedItemIds: _notUsed ? const [] : _selectedIds.toList(),
            notUsed: _notUsed,
            idempotencyKey: key,
          );
      _pendingSubmitKey = null;
      if (!mounted) return;
      widget.onSubmitted();
      setState(() {
        _busy = false;
        _message =
            'Đã gửi phần của bạn (Chờ duyệt — chưa phát sinh nghĩa vụ nợ cho tới khi chủ hóa đơn xác nhận).';
        _isError = false;
      });
    } on NetworkUncertainException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = e.message;
        _isError = true;
      });
    } on ApiError catch (e) {
      final retain = e.code == 'IDEMPOTENCY_IN_PROGRESS' ||
          e.code == 'NETWORK_ERROR' ||
          e.code == 'OFFLINE';
      if (!retain) _pendingSubmitKey = null;
      if (!mounted) return;
      if (e.code == 'CONTENT_VERSION_CONFLICT') {
        widget.onSubmitted();
      }
      setState(() {
        _busy = false;
        _message = formatGroupApiError(
          e,
          forClaimSubmit: true,
          fallback: 'Không thể gửi đề nghị lúc này. Vui lòng thử lại.',
        );
        _isError = true;
      });
    } catch (_) {
      _pendingSubmitKey = null;
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = 'Không thể gửi đề nghị lúc này. Vui lòng thử lại.';
        _isError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(billSessionProvider);
    final myUserId = session.userId ?? '';
    _syncInitialSelection(session.userId);
    final canPop = Navigator.of(context).canPop();

    final ownerName = widget.bill.participantSummaries
            .where((p) => p.userId == widget.bill.ownerId)
            .map((p) => p.displayName)
            .firstOrNull ??
        widget.group?.members
            .where((m) => m.userId == widget.bill.ownerId)
            .map((m) => m.displayName)
            .firstOrNull ??
        'Chủ hóa đơn';

    final latestMine = widget.claimRequest.submissions
        .where((s) =>
            s.memberId == myUserId &&
            s.billContentVersion == widget.bill.contentVersion &&
            s.status != 'SUPERSEDED')
        .firstOrNull;

    final isDraftAndOpen =
        widget.bill.status == BillStatus.draft && widget.claimRequest.isOpen;
    final canSubmit = isDraftAndOpen && !_busy;
    final showBottomBillExit = !isDraftAndOpen || (!canPop && latestMine != null);

    return BillPage(
      title: 'Chọn món bạn dùng',
      onRefresh: _handleRefresh,
      actions: [
          IconButton(
            key: const Key('claim-view-bill-action'),
            tooltip: 'Xem hóa đơn',
            onPressed: () => _openBillDetail(context),
            icon: const Icon(Icons.receipt_long_outlined),
          ),
          IconButton(
            key: const Key('refresh-claim-submission'),
            tooltip: 'Làm mới',
            onPressed: _handleRefresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton(
              key: const Key('submit-my-claim'),
              onPressed: canSubmit ? () => _submit(myUserId) : null,
              child: Text(
                _busy ? 'Đang gửi…' : 'Gửi phần của tôi',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (showBottomBillExit) ...[
              const SizedBox(height: 8),
              ExmaSecondaryPillButton(
                key: const Key('claim-open-bill-button'),
                onPressed: _busy ? null : () => _openBillDetail(context),
                child: const Text(
                  'Xem hóa đơn',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ],
        ),
        children: [
          Text('${widget.bill.title} · $ownerName sẽ duyệt phần bạn gửi.'),
          if (!isDraftAndOpen) ...[
            const SizedBox(height: 6),
            ExmaCalloutCard(
              backgroundColor: ExmaColors.mutedBg,
              borderColor: ExmaColors.border,
              child: Row(
                key: const Key('claim-closed-banner'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.lock_clock_outlined,
                    size: 20,
                    color: ExmaColors.olive,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.bill.status != BillStatus.draft
                          ? 'Hóa đơn đã kết thúc nháp — không thể gửi thêm đề nghị chọn món.'
                          : 'Đợt chọn món đã đóng — liên hệ $ownerName nếu bạn cần điều chỉnh phần dùng.',
                      style: const TextStyle(
                        color: ExmaColors.pastelInk,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (latestMine != null && latestMine.status == 'APPROVED') ...[
            const SizedBox(height: 6),
            ExmaCalloutCard(
              accentBar: true,
              child: Row(
                key: const Key('claim-approved-banner'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 20,
                    color: ExmaColors.olive,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Trạng thái: Đã được $ownerName duyệt (${_describeSubmissionItems(latestMine)}).',
                      style: const TextStyle(
                        color: ExmaColors.pastelInk,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (latestMine != null && latestMine.status == 'REJECTED') ...[
            const SizedBox(height: 6),
            ExmaCalloutCard(
              backgroundColor: ExmaColors.dangerBg,
              borderColor: const Color(0xFFF3C8C2),
              child: Column(
                key: const Key('claim-rejected-banner'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$ownerName yêu cầu chọn lại phần dùng',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: ExmaColors.dangerInk,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    latestMine.rejectReason ?? 'Vui lòng kiểm tra và gửi lại.',
                    style: const TextStyle(color: ExmaColors.dangerInk),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Đề nghị trước đó: ${_describeSubmissionItems(latestMine)}',
                    style: TextStyle(
                      color: ExmaColors.dangerInk.withValues(alpha: 0.85),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (latestMine != null && latestMine.status == 'PENDING') ...[
            const SizedBox(height: 6),
            const ExmaCalloutCard(
              accentBar: true,
              child: Text(
                'Trạng thái: Chờ duyệt. Đề nghị này chưa tạo công nợ cho đến khi chủ hóa đơn duyệt và xác nhận.',
                key: Key('claim-pending-banner'),
                style: TextStyle(
                  color: ExmaColors.pastelInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          if (_message != null) ...[
            const SizedBox(height: 10),
            Text(
              _message!,
              style: TextStyle(
                color: _isError ? ExmaColors.dangerInk : ExmaColors.olive,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 8),
          for (final item in widget.bill.items)
            Card(
              key: Key('claim-item-${item.id}'),
              child: CheckboxListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                secondary: const ExmaBadgeIcon(Icons.restaurant_outlined),
                title: Text(
                  item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  '${item.quantity} ${item.unit} × ${formatVnd(item.unitPriceVnd)} = ${formatVnd(item.lineTotalVnd)}\n${_coSharerSubtitle(item, myUserId)}',
                ),
                value: !_notUsed && _selectedIds.contains(item.id),
                onChanged: !canSubmit
                    ? null
                    : (checked) {
                        setState(() {
                          _pendingSubmitKey = null;
                          _notUsed = false;
                          if (checked == true) {
                            _selectedIds.add(item.id);
                          } else {
                            _selectedIds.remove(item.id);
                          }
                        });
                      },
              ),
            ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Divider(height: 1),
          ),
          Card(
            child: CheckboxListTile(
              key: const Key('claim-not-used-toggle'),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 4,
              ),
              secondary: ExmaBadgeIcon(
                Icons.block_outlined,
                backgroundColor:
                    _notUsed ? ExmaColors.dangerBg : ExmaColors.mutedBg,
                iconColor:
                    _notUsed ? ExmaColors.dangerInk : ExmaColors.pastelInk,
              ),
              title: const Text(
                'Không sử dụng món nào',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text('Gửi phản hồi không tham gia hóa đơn này'),
              value: _notUsed,
              onChanged: !canSubmit
                  ? null
                  : (checked) {
                      setState(() {
                        _pendingSubmitKey = null;
                        _notUsed = checked ?? false;
                        if (_notUsed) _selectedIds.clear();
                      });
                    },
            ),
          ),
          ExmaCalloutCard(
            accentBar: true,
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Phần dự kiến của bạn',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      SizedBox(height: 2),
                      Text('Phụ thuộc danh sách người dùng được duyệt'),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      formatVnd(_estimatedMyShare(myUserId)),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: ExmaColors.olive,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
  }
}
