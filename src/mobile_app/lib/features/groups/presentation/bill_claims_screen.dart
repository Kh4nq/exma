import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../app/theme.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../bills/application/bill_editor_controller.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/application/bill_refresh.dart';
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
  String? _pendingOpenKey;
  String? _pendingCloseKey;
  String? _pendingReviewKey;
  String? _pendingReviewSubId;
  String? _pendingReviewAction;

  bool _shouldRetainIdempotencyKey(ApiError e) =>
      e.code == 'IDEMPOTENCY_IN_PROGRESS' ||
      e.code == 'NETWORK_ERROR' ||
      e.code == 'OFFLINE';

  @override
  void dispose() {
    _rejectReasonCtrl.dispose();
    super.dispose();
  }

  void _refreshAll() {
    ref.invalidate(billClaimsContextProvider(widget.billId));
    ref.invalidate(billDetailProvider(widget.billId));
    ref.invalidate(billListProvider);
    ref.invalidate(unfilteredBillListProvider);
  }

  Future<void> _refreshAllAsync() async {
    _refreshAll();
    try {
      await ref.read(billClaimsContextProvider(widget.billId).future);
    } catch (_) {}
  }

  void _navigateToEditor(BillDetail bill) {
    final matches =
        GoRouter.of(context).routerDelegate.currentConfiguration.matches;
    final prevLoc =
        matches.length >= 2 ? matches[matches.length - 2].matchedLocation : null;
    final cameFromEditor =
        prevLoc == '/bills/${bill.id}/edit' || prevLoc == '/bills/new';

    if (cameFromEditor && Navigator.of(context).canPop()) {
      context.pop();
      if (prevLoc != '/bills/new') {
        ref.invalidate(billEditorProvider(bill.id));
      }
    } else {
      if (prevLoc != '/bills/new') {
        ref.invalidate(billEditorProvider(bill.id));
      }
      context.push('/bills/${bill.id}/edit');
    }
  }

  Future<void> _openClaimRequest(BillDetail bill) async {
    if (_busy) return;
    final key = _pendingOpenKey ?? const Uuid().v4();
    setState(() {
      _busy = true;
      _pendingOpenKey = key;
      _feedback = null;
      _isError = false;
    });
    try {
      await ref.read(groupRepositoryProvider).openClaimRequest(
            bill.id,
            expectedVersion: bill.version,
            idempotencyKey: key,
          );
      _pendingOpenKey = null;
      await _refreshAllAsync();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _feedback =
            'Đã gửi yêu cầu chọn món tới các thành viên nhóm. Đề nghị chờ duyệt chưa sinh nợ.';
      });
    } on NetworkUncertainException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _feedback = e.message;
        _isError = true;
      });
    } on ApiError catch (e) {
      if (!_shouldRetainIdempotencyKey(e)) _pendingOpenKey = null;
      if (!mounted) return;
      if (e.code == 'VERSION_CONFLICT') _refreshAll();
      setState(() {
        _busy = false;
        _feedback = formatGroupApiError(
          e,
          fallback: 'Không thể mở yêu cầu chọn món lúc này.',
        );
        _isError = true;
      });
    } catch (_) {
      _pendingOpenKey = null;
      if (!mounted) return;
      setState(() {
        _busy = false;
        _feedback = 'Không thể mở yêu cầu chọn món lúc này.';
        _isError = true;
      });
    }
  }

  Future<void> _closeClaimRequest(
    BillDetail bill, {
    bool navigateToEditAfterClose = false,
  }) async {
    if (_busy) return;
    final key = _pendingCloseKey ?? const Uuid().v4();
    setState(() {
      _busy = true;
      _pendingCloseKey = key;
      _feedback = null;
      _isError = false;
    });
    try {
      await ref.read(groupRepositoryProvider).closeClaimRequest(
            bill.id,
            expectedVersion: bill.version,
            idempotencyKey: key,
          );
      _pendingCloseKey = null;
      await _refreshAllAsync();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _feedback =
            'Đã đóng đợt thu thập. Bạn vẫn có thể xử lý nốt các đề nghị đang chờ.';
      });
      if (navigateToEditAfterClose && mounted) {
        _navigateToEditor(bill);
      }
    } on NetworkUncertainException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _feedback = e.message;
        _isError = true;
      });
    } on ApiError catch (e) {
      if (!_shouldRetainIdempotencyKey(e)) _pendingCloseKey = null;
      if (!mounted) return;
      if (e.code == 'VERSION_CONFLICT') _refreshAll();
      setState(() {
        _busy = false;
        _feedback = formatGroupApiError(
          e,
          fallback: 'Không thể đóng đợt khai phần lúc này.',
        );
        _isError = true;
      });
    } catch (_) {
      _pendingCloseKey = null;
      if (!mounted) return;
      setState(() {
        _busy = false;
        _feedback = 'Không thể đóng đợt khai phần lúc này.';
        _isError = true;
      });
    }
  }

  final _bulkKeys = <(String, int, int, bool, String), String>{};

  Future<void> _approveAll(
      BillDetail bill, List<ClaimSubmissionDto> pending, bool finalize) async {
    if (_busy) return;
    final repo = ref.read(groupRepositoryProvider);
    if (finalize) {
      final replaced = pending.map((s) => s.memberId).toSet();
      final rows = <String>[];
      var missing = false;
      for (final item in bill.items) {
        final people = [
          for (final a in item.allocations)
            if (!replaced.contains(a.beneficiaryId))
              a.displayName.isEmpty ? a.beneficiaryId : a.displayName,
          for (final s in pending)
            if (!s.notUsed && s.selectedItemIds.contains(item.id)) s.memberName,
        ];
        if (people.isEmpty) missing = true;
        rows.add(
            '${item.name} · ${people.isEmpty ? "Chưa có người hưởng" : people.join(", ")}');
      }
      final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
                scrollable: true,
                title: const Text('Xem lại trước khi chốt'),
                content: Text([
                  '${bill.title} · ${pending.length} lượt chờ',
                  'Tổng cộng: ${formatVnd(bill.totalAmountVnd)}',
                  ...rows,
                  missing
                      ? 'Hãy chia hết các món trước khi chốt.'
                      : 'Duyệt các lượt chờ, đóng khai phần và ghi nhận công nợ.'
                ].join('\n\n')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Quay lại')),
                  if (!missing)
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Xác nhận chốt')),
                ],
              ));
      if (ok != true ||
          !mounted ||
          _busy ||
          !identical(repo, ref.read(groupRepositoryProvider))) return;
    }
    if (ref.read(billSessionProvider).userId != bill.ownerId ||
        widget.billId != bill.id) return;
    final ids = pending.map((s) => s.id).toList()..sort();
    final target =
        (bill.id, bill.version, bill.contentVersion, finalize, ids.join(','));
    setState(() {
      _busy = true;
      _feedback = null;
      _isError = false;
    });
    try {
      await repo.approveAllClaims(bill.id,
          expectedVersion: bill.version,
          expectedContentVersion: bill.contentVersion,
          expectedPendingIds: ids,
          finalize: finalize,
          idempotencyKey:
              _bulkKeys.putIfAbsent(target, () => const Uuid().v4()));
      if (!mounted ||
          widget.billId != bill.id ||
          ref.read(billSessionProvider).userId != bill.ownerId ||
          !identical(repo, ref.read(groupRepositoryProvider))) {
        return;
      }
      _bulkKeys.clear();
      _selectedProposalId = null;
      _feedback =
          finalize ? 'Đã đóng và chốt hóa đơn.' : 'Đã duyệt tất cả lượt chờ.';
      ref.invalidate(billClaimsContextProvider(bill.id));
      invalidateBillViews(ref, confirmed: finalize, billId: bill.id);
      if (finalize) {
        context.go('/bills/${bill.id}');
      }
    } on ApiError catch (e) {
      if (!mounted) return;
      _isError = true;
      if (!_shouldRetainIdempotencyKey(e)) _bulkKeys.remove(target);
      if (e.statusCode == 409 && !_shouldRetainIdempotencyKey(e)) {
        _feedback = 'Hóa đơn đã thay đổi. Vui lòng kiểm tra lại phiên bản mới.';
        _refreshAll();
      } else {
        _feedback = formatGroupApiError(e,
            fallback: 'Không thể duyệt. Hãy kiểm tra lại phần chia.');
      }
    } catch (_) {
      _isError = true;
      _feedback = 'Chưa rõ kết quả. Hãy tải lại hóa đơn.';
    } finally {
      if (mounted) setState(() => _busy = false);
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

    final sameTarget = _pendingReviewSubId == submission.id &&
        _pendingReviewAction == action;
    final key = (sameTarget ? _pendingReviewKey : null) ?? const Uuid().v4();

    setState(() {
      _busy = true;
      _pendingReviewKey = key;
      _pendingReviewSubId = submission.id;
      _pendingReviewAction = action;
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
            idempotencyKey: key,
          );
      _pendingReviewKey = null;
      _pendingReviewSubId = null;
      _pendingReviewAction = null;
      _rejectReasonCtrl.clear();
      await _refreshAllAsync();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _rejectMode = false;
        _selectedProposalId = null;
        _feedback = action == 'APPROVE'
            ? 'Đã duyệt phần của ${submission.memberName}.'
            : 'Đã gửi yêu cầu ${submission.memberName} chọn lại kèm lý do.';
        _isError = false;
      });
    } on NetworkUncertainException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _feedback = e.message;
        _isError = true;
      });
    } on ApiError catch (e) {
      if (!_shouldRetainIdempotencyKey(e)) {
        _pendingReviewKey = null;
        _pendingReviewSubId = null;
        _pendingReviewAction = null;
      }
      if (!mounted) return;
      if (e.code == 'VERSION_CONFLICT' ||
          e.code == 'CONTENT_VERSION_CONFLICT') {
        _refreshAll();
      }
      setState(() {
        _busy = false;
        _feedback = formatGroupApiError(
          e,
          fallback: 'Không thể xử lý đề nghị lúc này.',
        );
        _isError = true;
      });
    } catch (_) {
      _pendingReviewKey = null;
      _pendingReviewSubId = null;
      _pendingReviewAction = null;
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
    return sub.selectedItemIds.map((id) => byId[id] ?? 'Món đã chọn').join(', ');
  }

  List<Widget> _buildAppBarActions(BuildContext context, bool canPop) {
    return [
      if (!canPop)
        IconButton(
          key: const Key('claims-back-to-bill'),
          tooltip: 'Xem hóa đơn',
          onPressed: () => context.go('/bills/${widget.billId}'),
          icon: const Icon(Icons.receipt_long_outlined),
        ),
      IconButton(
        key: const Key('refresh-bill-claims'),
        tooltip: 'Làm mới',
        onPressed: _refreshAllAsync,
        icon: const Icon(Icons.refresh_rounded),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(billSessionProvider);
    final ctxAsync = ref.watch(billClaimsContextProvider(widget.billId));
    final canPop = Navigator.of(context).canPop();

    return ctxAsync.when(
      skipLoadingOnRefresh: true,
      loading: () => const BillPage(
        title: 'Khai phần',
        children: [
          Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      ),
      error: (e, _) => BillPage(
        title: 'Khai phần',
        actions: _buildAppBarActions(context, canPop),
        bottom: !canPop
            ? ExmaSecondaryPillButton(
                key: const Key('claims-go-bill-detail'),
                onPressed: () => context.go('/bills/${widget.billId}'),
                child: const Text(
                  'Xem hóa đơn',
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
                    fallback: 'Không tải được dữ liệu khai phần của hóa đơn.',
                  )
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
              onRefresh: _refreshAllAsync,
              actions: _buildAppBarActions(context, canPop),
              bottom: !canPop
                  ? ExmaSecondaryPillButton(
                      key: const Key('claims-go-bill-detail'),
                      onPressed: () => context.go('/bills/${bill.id}'),
                      child: const Text(
                        'Xem hóa đơn',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    )
                  : null,
              children: [
                OfflineBanner(isOffline: ctx.isFromStaleCache),
                const Text(
                  'Chủ hóa đơn chưa mở đợt chọn món cho hóa đơn nhóm này.',
                ),
              ],
            );
          }
          return ClaimSubmissionBody(
            bill: bill,
            group: ctx.group,
            claimRequest: ctx.claimRequest!,
            onSubmitted: _refreshAllAsync,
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
            onRefresh: _refreshAllAsync,
            actions: _buildAppBarActions(context, canPop),
            bottom: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton(
                  key: const Key('open-claim-request-cta'),
                  onPressed: _busy ||
                          ctx.isFromStaleCache ||
                          bill.items.isEmpty ||
                          bill.status != BillStatus.draft
                      ? null
                      : () => _openClaimRequest(bill),
                  child: Text(
                    _busy ? 'Đang gửi…' : 'Gửi yêu cầu chọn món',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (!canPop &&
                    (bill.items.isEmpty || bill.status != BillStatus.draft)) ...[
                  const SizedBox(height: 8),
                  ExmaSecondaryPillButton(
                    key: const Key('claims-go-bill-detail'),
                    onPressed: () => context.go('/bills/${bill.id}'),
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
              OfflineBanner(isOffline: ctx.isFromStaleCache),
              Text(
                  'Gửi để mọi người chọn món',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  '${bill.title} · ${bill.groupName ?? ctx.group?.name ?? 'Nhóm'}',
                ),
                if (_feedback != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _feedback!,
                    style: TextStyle(
                      color: _isError ? ExmaColors.dangerInk : ExmaColors.olive,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: const ExmaBadgeIcon(Icons.receipt_long_outlined),
                    title: const Text(
                      'Người được yêu cầu',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      otherMembers.isEmpty
                          ? 'Chưa có thành viên khác trong nhóm'
                          : '${otherMembers.map((m) => m.displayName).join(', ')} · Thành viên nhóm',
                    ),
                    trailing: ExmaPillBadge('${otherMembers.length} người'),
                  ),
                ),
                ExmaCalloutCard(
                  title: 'Sau khi gửi',
                  accentBar: true,
                  child: Text(
                    'Thành viên chọn món mình dùng. $ownerName duyệt trước khi chốt hóa đơn.',
                    style: const TextStyle(color: ExmaColors.pastelInk),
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
        final unallocatedItems =
            bill.items.where((i) => i.allocations.isEmpty).toList();

        Widget bottomBar;
        if (activePending != null) {
          bottomBar = Column(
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
                      child: const Text(
                        'Gửi lý do và yêu cầu chọn lại',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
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
                      child: const Text(
                        'Hủy',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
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
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
          );
        } else if (cr.isOpen && bill.status == BillStatus.draft) {
          bottomBar = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton(
                key: const Key('close-and-go-edit-bill'),
                onPressed: _busy || ctx.isFromStaleCache
                    ? null
                    : () => _closeClaimRequest(
                          bill,
                          navigateToEditAfterClose: true,
                        ),
                child: const Text(
                  'Đóng thu thập & chốt hóa đơn',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 8),
              ExmaSecondaryPillButton(
                key: const Key('claims-go-edit-bill'),
                onPressed: _busy ? null : () => _navigateToEditor(bill),
                child: const Text(
                  'Sửa nháp / Chốt hóa đơn',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          );
        } else if (bill.status == BillStatus.draft) {
          bottomBar = FilledButton(
            key: const Key('claims-go-edit-bill'),
            onPressed: _busy ? null : () => _navigateToEditor(bill),
            child: const Text(
              'Sửa nháp / Chốt hóa đơn',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          );
        } else {
          bottomBar = ExmaSecondaryPillButton(
            key: const Key('claims-go-bill-detail'),
            onPressed: _busy
                ? null
                : () {
                    if (canPop) {
                      context.pop();
                    } else {
                      context.go('/bills/${bill.id}');
                    }
                  },
            child: const Text(
              'Xem chi tiết hóa đơn',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          );
        }

        return BillPage(
          title: 'Khai phần',
          onRefresh: _refreshAllAsync,
          actions: _buildAppBarActions(context, canPop),
          bottom: bottomBar,
          children: [
            OfflineBanner(isOffline: ctx.isFromStaleCache),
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
            if (bill.status == BillStatus.draft && !_rejectMode) ...[
              Text('${pendingSubs.length} lượt chờ duyệt'),
              Wrap(spacing: 8, children: [
                if (cr.isOpen && pendingSubs.isNotEmpty)
                  OutlinedButton(
                      onPressed: _busy || ctx.isFromStaleCache
                          ? null
                          : () => _approveAll(bill, pendingSubs, false),
                      child: const Text('Duyệt tất cả')),
                FilledButton.tonal(
                    onPressed: _busy || ctx.isFromStaleCache
                        ? null
                        : () => _approveAll(bill, pendingSubs, true),
                    child: const Text('Đóng & chốt hóa đơn ngay')),
              ]),
            ],
              if (_feedback != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color:
                        _isError ? const Color(0xFFFDECEA) : ExmaColors.pastel,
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
              if (_rejectMode && activePending != null) ...[
                const SizedBox(height: 10),
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: const BorderSide(color: ExmaColors.olive, width: 1.5),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Đề nghị của ${activePending.memberName}: ${_describeItems(bill, activePending)}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        ExmaFieldCard(
                          child: TextField(
                            key: const Key('reject-proposal-reason'),
                            controller: _rejectReasonCtrl,
                            autofocus: true,
                            maxLines: 2,
                            onChanged: (_) => _pendingReviewKey = null,
                            decoration: exmaEmbeddedDecoration(
                              labelText: 'Lý do yêu cầu chọn lại',
                              hintText: 'Vui lòng kiểm tra lại phần món đã chọn.',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (cr.isOpen &&
                  pendingSubs.isEmpty &&
                  bill.status == BillStatus.draft) ...[
                const SizedBox(height: 6),
                const ExmaCalloutCard(
                  accentBar: true,
                  child: Row(
                    key: Key('claims-open-before-confirm-banner'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 20,
                        color: ExmaColors.olive,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Đợt chọn món đang mở — hãy đóng thu thập trước khi chốt hóa đơn để khóa phản hồi thành viên.',
                          style: TextStyle(color: ExmaColors.pastelInk),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (unallocatedItems.isNotEmpty) ...[
                const SizedBox(height: 6),
                ExmaCalloutCard(
                  backgroundColor: ExmaColors.dangerBg,
                  borderColor: const Color(0xFFF3C8C2),
                  child: Row(
                    key: const Key('claims-unallocated-warning'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        size: 20,
                        color: ExmaColors.dangerInk,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Còn ${unallocatedItems.length} món chưa có người dùng (${unallocatedItems.map((i) => i.name).join(', ')}). Hãy gán đủ người hưởng trước khi chốt hóa đơn.',
                          style: const TextStyle(color: ExmaColors.dangerInk),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              for (final m in groupMembers)
                Builder(builder: (context) {
                  final latestSub = currentSubs
                      .where(
                          (s) => s.memberId == m.userId && s.status != 'SUPERSEDED')
                      .firstOrNull;
                  final assignedItems = bill.items
                      .where((i) =>
                          i.allocations.any((a) => a.beneficiaryId == m.userId))
                      .map((i) => i.name)
                      .toList();
                  final isOwnerRow = m.userId == bill.ownerId;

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
                  } else if (isOwnerRow) {
                    statusText = 'Chủ hóa đơn';
                    subtitleText = assignedItems.isNotEmpty
                        ? assignedItems.join(', ')
                        : 'Ứng tiền hóa đơn · tự gán phần dùng trong nháp';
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
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: isSelected ? ExmaColors.olive : ExmaColors.border,
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      onTap: isSelectablePending
                          ? () => setState(() {
                                _selectedProposalId = latestSub.id;
                                _rejectMode = false;
                                _rejectReasonCtrl.clear();
                                _feedback = null;
                              })
                          : null,
                      leading: ExmaAvatar(m.displayName),
                      title: Text(
                        m.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        subtitleText,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 112),
                        child: ExmaPillBadge(
                          statusText,
                          backgroundColor: statusText == 'Chờ chọn lại'
                              ? ExmaColors.dangerBg
                              : ExmaColors.pastel,
                          textColor: statusText == 'Chờ chọn lại'
                              ? ExmaColors.dangerInk
                              : ExmaColors.olive,
                        ),
                      ),
                    ),
                  );
                }),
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
