import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

    return ctxAsync.when(
      skipLoadingOnRefresh: false,
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Chọn món bạn dùng')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => BillPage(
        title: 'Chọn món bạn dùng',
        children: [
          Text(
            e is ApiError
                ? e.message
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
        onSubmitted: () {
          ref.invalidate(memberClaimRequestContextProvider(claimRequestId));
          ref.invalidate(billDetailProvider(ctx.bill.id));
        },
      ),
    );
  }
}

class ClaimSubmissionBody extends ConsumerStatefulWidget {
  final BillDetail bill;
  final GroupDetailDto? group;
  final ClaimRequestDto claimRequest;
  final VoidCallback onSubmitted;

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

  void _syncInitialSelection(String? myUserId) {
    if (_initialized || myUserId == null) return;
    _initialized = true;
    final latestMine = widget.claimRequest.submissions
        .where((s) =>
            s.memberId == myUserId &&
            s.billContentVersion == widget.bill.contentVersion &&
            s.status != 'SUPERSEDED')
        .firstOrNull;
    if (latestMine != null) {
      _notUsed = latestMine.notUsed && latestMine.selectedItemIds.isEmpty;
      _selectedIds
        ..clear()
        ..addAll(latestMine.selectedItemIds);
      return;
    }
    for (final item in widget.bill.items) {
      if (item.allocations.any((a) => a.beneficiaryId == myUserId)) {
        _selectedIds.add(item.id);
      }
    }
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

    setState(() {
      _busy = true;
      _message = null;
      _isError = false;
    });

    try {
      await ref.read(groupRepositoryProvider).submitClaimByRequestId(
            widget.claimRequest.id,
            expectedContentVersion: widget.bill.contentVersion,
            selectedItemIds: _notUsed ? const [] : _selectedIds.toList(),
            notUsed: _notUsed,
            idempotencyKey: const Uuid().v4(),
          );
      if (!mounted) return;
      widget.onSubmitted();
      setState(() {
        _busy = false;
        _message =
            'Đã gửi phần của bạn (Chờ duyệt — chưa phát sinh nghĩa vụ nợ cho tới khi chủ hóa đơn xác nhận).';
        _isError = false;
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      if (e.code == 'CONTENT_VERSION_CONFLICT') {
        widget.onSubmitted();
      }
      setState(() {
        _busy = false;
        _message = '${e.message} (${e.code})';
        _isError = true;
      });
    } catch (_) {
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

    final canSubmit = widget.bill.status == BillStatus.draft &&
        widget.claimRequest.isOpen &&
        !_busy;

    return BillPage(
      title: 'Chọn món bạn dùng',
      bottom: FilledButton(
        key: const Key('submit-my-claim'),
        onPressed: canSubmit ? () => _submit(myUserId) : null,
        child: Text(_busy ? 'Đang gửi…' : 'Gửi phần của tôi'),
      ),
      children: [
        Text('${widget.bill.title} · $ownerName sẽ duyệt phần bạn gửi.'),
        if (latestMine != null && latestMine.status == 'REJECTED') ...[
          const SizedBox(height: 12),
          Container(
            key: const Key('claim-rejected-banner'),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFDECEA),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Yêu cầu chọn lại phần dùng',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: ExmaColors.dangerInk,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  latestMine.rejectReason ?? 'Vui lòng kiểm tra và gửi lại.',
                  style: const TextStyle(color: ExmaColors.dangerInk),
                ),
              ],
            ),
          ),
        ],
        if (latestMine != null && latestMine.status == 'PENDING') ...[
          const SizedBox(height: 12),
          Container(
            key: const Key('claim-pending-banner'),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: ExmaColors.pastel,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Text(
              'Trạng thái: Chờ duyệt. Đề nghị này chưa tạo công nợ cho đến khi chủ hóa đơn duyệt và xác nhận.',
              style: TextStyle(
                color: ExmaColors.pastelInk,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
        if (_message != null) ...[
          const SizedBox(height: 12),
          Text(
            _message!,
            style: TextStyle(
              color: _isError ? ExmaColors.dangerInk : ExmaColors.olive,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 12),
        for (final item in widget.bill.items)
          Card(
            key: Key('claim-item-${item.id}'),
            child: CheckboxListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 6,
              ),
              secondary: const CircleAvatar(
                backgroundColor: ExmaColors.pastel,
                child: Icon(
                  Icons.restaurant_outlined,
                  color: ExmaColors.olive,
                ),
              ),
              title: Text(
                item.name,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                '${item.quantity} ${item.unit} × ${formatVnd(item.unitPriceVnd)}',
              ),
              value: !_notUsed && _selectedIds.contains(item.id),
              onChanged: !canSubmit
                  ? null
                  : (checked) {
                      setState(() {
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
        Card(
          child: CheckboxListTile(
            key: const Key('claim-not-used-toggle'),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 4,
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
                      _notUsed = checked ?? false;
                      if (_notUsed) _selectedIds.clear();
                    });
                  },
          ),
        ),
        billCard(
          Row(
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
              Text(
                formatVnd(_estimatedMyShare(myUserId)),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: ExmaColors.olive,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
