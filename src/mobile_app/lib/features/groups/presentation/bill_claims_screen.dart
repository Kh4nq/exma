import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../app/theme.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/domain/bill_repository.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../application/group_providers.dart';
import '../domain/group_models.dart';
import 'claim_submission_screen.dart';

/// `/bills/:id/claims` screen covering:
/// - `UI-42` / `UI-43` (Owner opens/closes claim collection on a `GROUP` `DRAFT`)
/// - `UI-16` / `UI-17` / `UI-66` (Owner reviews member submissions: approve or reject with mandatory reason)
/// - Member entry point when a group member opens `/bills/:id/claims` directly.
class BillClaimsScreen extends ConsumerStatefulWidget {
  final String billId;
  const BillClaimsScreen({super.key, required this.billId});

  @override
  ConsumerState<BillClaimsScreen> createState() => _BillClaimsScreenState();
}

class _BillClaimsScreenState extends ConsumerState<BillClaimsScreen> {
  bool _busy = false;
  String? _selectedProposalId;
  bool _rejectMode = false;
  final _rejectReasonCtrl = TextEditingController();
  String? _feedback;
  bool _isError = false;

  @override
  void dispose() {
    _rejectReasonCtrl.dispose();
    super.dispose();
  }

  void _refreshAll() {
    ref.invalidate(billClaimsContextProvider(widget.billId));
    ref.invalidate(billDetailProvider(widget.billId));
    ref.invalidate(billListProvider);
  }

  Future<void> _openClaimRequest(BillDetail bill) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _feedback = null;
      _isError = false;
    });
    try {
      await ref.read(groupRepositoryProvider).openClaimRequest(
            bill.id,
            expectedVersion: bill.version,
            idempotencyKey: const Uuid().v4(),
          );
      if (!mounted) return;
      _refreshAll();
      setState(() {
        _busy = false;
        _feedback =
            'Đã gửi yêu cầu chọn món tới các thành viên nhóm. Đề nghị chờ duyệt chưa sinh nợ.';
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      if (e.code == 'VERSION_CONFLICT') _refreshAll();
      setState(() {
        _busy = false;
        _feedback = '${e.message} (${e.code})';
        _isError = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _feedback = 'Không thể mở yêu cầu chọn món lúc này.';
        _isError = true;
      });
    }
  }

  Future<void> _closeClaimRequest(BillDetail bill) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _feedback = null;
      _isError = false;
    });
    try {
      await ref.read(groupRepositoryProvider).closeClaimRequest(
            bill.id,
            expectedVersion: bill.version,
            idempotencyKey: const Uuid().v4(),
          );
      if (!mounted) return;
      _refreshAll();
      setState(() {
        _busy = false;
        _feedback =
            'Đã đóng đợt thu thập. Bạn vẫn có thể xử lý nốt các đề nghị đang chờ.';
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      if (e.code == 'VERSION_CONFLICT') _refreshAll();
      setState(() {
        _busy = false;
        _feedback = '${e.message} (${e.code})';
        _isError = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _feedback = 'Không thể đóng đợt khai phần lúc này.';
        _isError = true;
      });
    }
  }

  Future<void> _reviewSubmission({
    required BillDetail bill,
    required ClaimSubmissionDto submission,
    required String action,
  }) async {
    if (_busy) return;
    final reason = _rejectReasonCtrl.text.trim();
    if (action == 'REJECT' && reason.isEmpty) {
      setState(() {
        _feedback = 'Vui lòng nhập lý do yêu cầu chọn lại phần dùng.';
        _isError = true;
      });
      return;
    }

    setState(() {
      _busy = true;
      _feedback = null;
      _isError = false;
    });

    try {
      await ref.read(groupRepositoryProvider).reviewProposal(
            submission.id,
            action: action,
            expectedVersion: bill.version,
            expectedContentVersion: bill.contentVersion,
            rejectReason: action == 'REJECT' ? reason : null,
            idempotencyKey: const Uuid().v4(),
          );
      if (!mounted) return;
      _rejectReasonCtrl.clear();
      _refreshAll();
      setState(() {
        _busy = false;
        _rejectMode = false;
        _selectedProposalId = null;
        _feedback = action == 'APPROVE'
            ? 'Đã duyệt phần của ${submission.memberName}.'
            : 'Đã gửi yêu cầu ${submission.memberName} chọn lại kèm lý do.';
        _isError = false;
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      if (e.code == 'VERSION_CONFLICT' ||
          e.code == 'CONTENT_VERSION_CONFLICT') {
        _refreshAll();
      }
      setState(() {
        _busy = false;
        _feedback = '${e.message} (${e.code})';
        _isError = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _feedback = 'Không thể xử lý đề nghị lúc này.';
        _isError = true;
      });
    }
  }

  String _describeItems(BillDetail bill, ClaimSubmissionDto sub) {
    if (sub.notUsed || sub.selectedItemIds.isEmpty) {
      return 'Không sử dụng món nào';
    }
    final byId = {for (final i in bill.items) i.id: i.name};
    return sub.selectedItemIds.map((id) => byId[id] ?? id).join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(billSessionProvider);
    final ctxAsync = ref.watch(billClaimsContextProvider(widget.billId));

    return ctxAsync.when(
      skipLoadingOnRefresh: false,
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Khai phần')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => BillPage(
        title: 'Khai phần',
        children: [
          Text(
            e is ApiError
                ? e.message
                : 'Không tải được dữ liệu khai phần của hóa đơn.',
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _refreshAll,
            child: const Text('Thử lại'),
          ),
        ],
      ),
      data: (ctx) {
        final bill = ctx.bill;
        final isBillOwner = bill.ownerId == session.userId;

        // Non-owner group member visiting /bills/:id/claims -> delegate to member claim view!
        if (!isBillOwner) {
          if (ctx.claimRequest == null) {
            return BillPage(
              title: 'Khai phần',
              children: const [
                Text(
                  'Chủ hóa đơn chưa mở đợt chọn món cho hóa đơn nhóm này.',
                ),
              ],
            );
          }
          return ClaimSubmissionBody(
            bill: bill,
            group: ctx.group,
            claimRequest: ctx.claimRequest!,
            onSubmitted: _refreshAll,
          );
        }

        final cr = ctx.claimRequest;
        final groupMembers = ctx.group?.members ??
            [
              for (final p in bill.participantSummaries)
                GroupMemberDto(
                  userId: p.userId,
                  displayName: p.displayName,
                  email: '',
                  role: p.userId == bill.ownerId ? 'OWNER' : 'MEMBER',
                  joinedAt: '',
                ),
            ];
        final otherMembers =
            groupMembers.where((m) => m.userId != bill.ownerId).toList();
        final ownerName = groupMembers
                .where((m) => m.userId == bill.ownerId)
                .map((m) => m.displayName)
                .firstOrNull ??
            session.displayName ??
            'Chủ hóa đơn';

        // UI-42: No claim request opened yet -> prompt owner to open collection.
        if (cr == null) {
          return BillPage(
            title: 'Khai phần',
            bottom: FilledButton(
              key: const Key('open-claim-request-cta'),
              onPressed:
                  _busy || bill.items.isEmpty || bill.status != BillStatus.draft
                      ? null
                      : () => _openClaimRequest(bill),
              child: Text(
                _busy ? 'Đang gửi…' : 'Gửi yêu cầu chọn món',
              ),
            ),
            children: [
              Text(
                'Gửi để mọi người chọn món',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text('${bill.title} · ${bill.groupName ?? ctx.group?.name ?? 'Nhóm'}'),
              if (_feedback != null) ...[
                const SizedBox(height: 12),
                Text(
                  _feedback!,
                  style: TextStyle(
                    color: _isError
                        ? ExmaColors.dangerInk
                        : ExmaColors.olive,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  leading: const CircleAvatar(
                    backgroundColor: ExmaColors.pastel,
                    child: Icon(
                      Icons.receipt_long_outlined,
                      color: ExmaColors.olive,
                    ),
                  ),
                  title: const Text(
                    'Người được yêu cầu',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    otherMembers.isEmpty
                        ? 'Chưa có thành viên khác trong nhóm'
                        : '${otherMembers.map((m) => m.displayName).join(', ')} · Thành viên nhóm',
                  ),
                  trailing: Text(
                    '${otherMembers.length} người',
                    style: const TextStyle(
                      color: ExmaColors.olive,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: ExmaColors.pastel,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Sau khi gửi',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: ExmaColors.olive,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Thành viên chọn món mình dùng. $ownerName duyệt trước khi chốt hóa đơn.',
                      style: const TextStyle(color: ExmaColors.pastelInk),
                    ),
                  ],
                ),
              ),
              if (bill.items.isEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'Cần thêm ít nhất một dòng hàng vào nháp trước khi mở yêu cầu chọn món.',
                  style: TextStyle(color: ExmaColors.dangerInk),
                ),
              ],
            ],
          );
        }

        // UI-43 / UI-16 / UI-17 / UI-66: Active or closed claim request review dashboard.
        final currentSubs = cr.submissions
            .where((s) => s.billContentVersion == bill.contentVersion)
            .toList();
        final pendingSubs =
            currentSubs.where((s) => s.status == 'PENDING').toList();
        final activePending = pendingSubs
                .where((s) => s.id == _selectedProposalId)
                .firstOrNull ??
            pendingSubs.firstOrNull;

        return BillPage(
          title: 'Khai phần',
          bottom: activePending != null
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _rejectMode
                      ? [
                          FilledButton(
                            key: const Key('confirm-reject-proposal'),
                            onPressed: _busy
                                ? null
                                : () => _reviewSubmission(
                                      bill: bill,
                                      submission: activePending,
                                      action: 'REJECT',
                                    ),
                            child:
                                const Text('Gửi lý do và yêu cầu chọn lại'),
                          ),
                          const SizedBox(height: 8),
                          ExmaSecondaryPillButton(
                            key: const Key('cancel-reject-proposal'),
                            onPressed: _busy
                                ? null
                                : () => setState(() {
                                      _rejectMode = false;
                                      _rejectReasonCtrl.clear();
                                    }),
                            child: const Text('Hủy'),
                          ),
                        ]
                      : [
                          FilledButton(
                            key: Key('approve-proposal-${activePending.id}'),
                            onPressed: _busy
                                ? null
                                : () => _reviewSubmission(
                                      bill: bill,
                                      submission: activePending,
                                      action: 'APPROVE',
                                    ),
                            child: Text(
                              'Duyệt phần của ${activePending.memberName}',
                            ),
                          ),
                          const SizedBox(height: 8),
                          ExmaSecondaryPillButton(
                            key: Key('reject-proposal-${activePending.id}'),
                            onPressed: _busy
                                ? null
                                : () => setState(() => _rejectMode = true),
                            child: Text(
                              'Yêu cầu ${activePending.memberName} chọn lại',
                            ),
                          ),
                        ],
                )
              : FilledButton(
                  key: const Key('claims-go-edit-bill'),
                  onPressed: _busy
                      ? null
                      : () => context.push('/bills/${bill.id}/edit'),
                  child: const Text('Sửa nháp / Chốt hóa đơn'),
                ),
          children: [
            Text(
              _rejectMode && activePending != null
                  ? 'Từ chối phần của ${activePending.memberName}'
                  : 'Duyệt phần sử dụng',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(
              '${bill.title} · Chủ hóa đơn: $ownerName · ${cr.isOpen ? 'Đang thu thập' : 'Đã đóng thu thập'}',
            ),
            if (_feedback != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _isError ? const Color(0xFFFDECEA) : ExmaColors.pastel,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  _feedback!,
                  style: TextStyle(
                    color: _isError
                        ? ExmaColors.dangerInk
                        : ExmaColors.pastelInk,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            for (final m in groupMembers)
              Builder(builder: (context) {
                final latestSub = currentSubs
                    .where((s) => s.memberId == m.userId && s.status != 'SUPERSEDED')
                    .firstOrNull;
                final assignedItems = bill.items
                    .where((i) =>
                        i.allocations.any((a) => a.beneficiaryId == m.userId))
                    .map((i) => i.name)
                    .toList();

                String statusText;
                String subtitleText;
                if (latestSub != null) {
                  switch (latestSub.status) {
                    case 'PENDING':
                      statusText = 'Chờ duyệt';
                      subtitleText = _describeItems(bill, latestSub);
                      break;
                    case 'APPROVED':
                      statusText = 'Đã duyệt';
                      subtitleText = _describeItems(bill, latestSub);
                      break;
                    case 'REJECTED':
                      statusText = 'Chờ chọn lại';
                      subtitleText =
                          'Lý do: ${latestSub.rejectReason ?? 'Cần kiểm tra lại'}';
                      break;
                    default:
                      statusText = latestSub.status;
                      subtitleText = _describeItems(bill, latestSub);
                  }
                } else if (assignedItems.isNotEmpty) {
                  statusText = 'Đã gán';
                  subtitleText = assignedItems.join(', ');
                } else {
                  statusText = 'Chưa phản hồi';
                  subtitleText = 'Chủ hóa đơn có thể gán phần dùng';
                }

                final isSelectablePending =
                    latestSub != null && latestSub.status == 'PENDING';
                final isSelected =
                    isSelectablePending && activePending?.id == latestSub.id;

                return Card(
                  key: Key('claim-member-row-${m.userId}'),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(
                      color:
                          isSelected ? ExmaColors.olive : ExmaColors.border,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    onTap: isSelectablePending
                        ? () => setState(() {
                              _selectedProposalId = latestSub.id;
                              _rejectMode = false;
                            })
                        : null,
                    leading: const CircleAvatar(
                      backgroundColor: ExmaColors.pastel,
                      child: Icon(
                        Icons.person_outline_rounded,
                        color: ExmaColors.olive,
                      ),
                    ),
                    title: Text(
                      m.displayName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(subtitleText),
                    trailing: Text(
                      statusText,
                      style: TextStyle(
                        color: statusText == 'Chờ chọn lại'
                            ? ExmaColors.dangerInk
                            : ExmaColors.olive,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                );
              }),
            if (_rejectMode && activePending != null) ...[
              const SizedBox(height: 10),
              TextField(
                key: const Key('reject-proposal-reason'),
                controller: _rejectReasonCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Lý do yêu cầu chọn lại',
                  hintText: 'Vui lòng kiểm tra lại phần món đã chọn.',
                ),
              ),
            ],
            const SizedBox(height: 10),
            if (cr.isOpen)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  key: const Key('close-claim-request-button'),
                  onPressed: _busy ? null : () => _closeClaimRequest(bill),
                  icon: const Icon(Icons.lock_clock_outlined),
                  label: const Text('Đóng thu thập phần dùng'),
                ),
              )
            else if (bill.status == BillStatus.draft)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  key: const Key('reopen-claim-request-button'),
                  onPressed: _busy ? null : () => _openClaimRequest(bill),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Mở đợt yêu cầu mới'),
                ),
              ),
          ],
        );
      },
    );
  }
}
