import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../app/theme.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/domain/bill_repository.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../../groups/application/group_providers.dart';
import '../application/settlement_providers.dart';
import '../domain/settlement_models.dart';

/// `/settlements/new` two-step flow:
/// - Step 0 (`UI-23`): `Chọn hóa đơn` showing selected count & `Tổng đã chọn`
/// - Step 1 (`UI-24`): `Cách thanh toán` separating `Tổng hóa đơn` vs `Khoản cần chuyển`,
///   per-person `Ứng / Dùng`, and issuing `ISSUED` or `COMPLETED_BY_NETTING` batches.
class SettlementCreateScreen extends ConsumerStatefulWidget {
  final String? initialScope;
  final String? initialGroupId;
  final String? initialCounterpartyId;

  const SettlementCreateScreen({
    super.key,
    this.initialScope,
    this.initialGroupId,
    this.initialCounterpartyId,
  });

  @override
  ConsumerState<SettlementCreateScreen> createState() =>
      _SettlementCreateScreenState();
}

class _SettlementCreateScreenState
    extends ConsumerState<SettlementCreateScreen> {
  late String _scope;
  String? _groupId;
  String? _counterpartyId;
  final Set<String> _selectedBillIds = {};
  List<String>? _frozenPreviewBillIds;
  bool _initializedBills = false;

  int _step = 0; // 0 = UI-23 select sources, 1 = UI-24 preview & issue
  SettlementPreviewDto? _preview;
  bool _busy = false;
  String? _error;
  NetworkUncertainException? _uncertain;
  String? _issueKey;

  @override
  void initState() {
    super.initState();
    _scope = (widget.initialScope ?? 'GROUP').toUpperCase();
    _groupId = widget.initialGroupId;
    _counterpartyId = widget.initialCounterpartyId;
  }

  void _invalidateSettlementProviders() {
    ref.invalidate(myPersonalDebtsProvider);
    ref.invalidate(debtsSummaryProvider);
    ref.invalidate(billListProvider);
    ref.invalidate(unfilteredBillListProvider);
    ref.invalidate(settlementAllBillsProvider);
    ref.invalidate(billDetailProvider);
  }

  void _navigateToIssuedBatch(String batchId) {
    if (context.canPop()) {
      context.pushReplacement('/settlements/$batchId');
    } else {
      context.go('/settlements/$batchId');
    }
  }

  void _switchToPairScope(List<MemberBalanceDto> counterparties) {
    setState(() {
      _scope = 'PAIR';
      _counterpartyId ??= counterparties.firstOrNull?.userId;
      _step = 0;
      _preview = null;
      _frozenPreviewBillIds = null;
      _error = null;
      _initializedBills = false;
      _selectedBillIds.clear();
    });
  }

  Future<void> _loadPreview(List<String> candidateBillIds) async {
    final chosen =
        _selectedBillIds.intersection(candidateBillIds.toSet()).toList();
    if (chosen.isEmpty) {
      setState(() => _error = 'Vui lòng chọn ít nhất một hóa đơn nguồn.');
      return;
    }
    if (_scope == 'GROUP' && (_groupId == null || _groupId!.isEmpty)) {
      setState(() => _error = 'Vui lòng chọn nhóm cần tất toán.');
      return;
    }
    if (_scope == 'PAIR' &&
        (_counterpartyId == null || _counterpartyId!.isEmpty)) {
      setState(() => _error = 'Vui lòng chọn người đối ứng cần tất toán.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final preview =
          await ref.read(settlementRepositoryProvider).previewSettlement(
                scope: _scope,
                groupId: _scope == 'GROUP' ? _groupId : null,
                counterpartyId: _scope == 'PAIR' ? _counterpartyId : null,
                billIds: chosen,
              );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _preview = preview;
        _frozenPreviewBillIds = List.unmodifiable(chosen);
        _step = 1;
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Không thể tính phương án thanh toán lúc này.';
      });
    }
  }

  Future<void> _issueBatch() async {
    final p = _preview;
    if (_busy || p == null) return;
    final key = _issueKey ?? const Uuid().v4();
    setState(() {
      _busy = true;
      _error = null;
      _issueKey = key;
    });

    try {
      final created =
          await ref.read(settlementRepositoryProvider).issueSettlement(
                scope: p.scope,
                groupId: p.groupId,
                counterpartyId: _scope == 'PAIR' ? _counterpartyId : null,
                sourceSnapshots: p.sourceSnapshots,
                billIds: _frozenPreviewBillIds ?? _selectedBillIds.toList(),
                idempotencyKey: key,
              );
      _issueKey = null;
      if (!mounted) return;
      _invalidateSettlementProviders();
      _navigateToIssuedBatch(created.id);
    } on NetworkUncertainException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _uncertain = e;
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      if (e.code == 'IDEMPOTENCY_IN_PROGRESS') {
        setState(() {
          _busy = false;
          _uncertain = NetworkUncertainException(
            idempotencyKey: key,
            endpoint: '/settlements',
            message: e.message,
          );
        });
        return;
      }
      _issueKey = null;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    } catch (_) {
      _issueKey = null;
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Không thể phát hành đợt thanh toán lúc này.';
      });
    }
  }

  Future<void> _reconcileIssue() async {
    if (_busy || _issueKey == null || _preview == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // HD01 / HD06 §3.2: Replay POST /settlements directly with the exact
      // original Idempotency-Key so existing historical batches are never hijacked.
      final created =
          await ref.read(settlementRepositoryProvider).issueSettlement(
                scope: _preview!.scope,
                groupId: _preview!.groupId,
                counterpartyId: _scope == 'PAIR' ? _counterpartyId : null,
                sourceSnapshots: _preview!.sourceSnapshots,
                billIds: _frozenPreviewBillIds ?? _selectedBillIds.toList(),
                idempotencyKey: _issueKey!,
              );
      _issueKey = null;
      if (!mounted) return;
      _invalidateSettlementProviders();
      _navigateToIssuedBatch(created.id);
    } on NetworkUncertainException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _uncertain = e;
        _error =
            'Chưa nhận được phản hồi chắc chắn từ máy chủ. Vui lòng thử kiểm tra lại.';
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      if (e.code == 'NETWORK_ERROR' ||
          e.code == 'OFFLINE' ||
          e.code == 'IDEMPOTENCY_IN_PROGRESS') {
        setState(() {
          _busy = false;
          _error = e.message;
        });
        return;
      }
      _issueKey = null;
      setState(() {
        _busy = false;
        _uncertain = null;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error =
            'Không thể kết nối máy chủ để kiểm tra trạng thái. Vui lòng thử lại hoặc quay lại sau.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(billSessionProvider);
    final groups = ref.watch(billGroupsProvider);
    final groupsAsync = ref.watch(groupsListProvider);
    final groupDetails = groupsAsync.valueOrNull?.data ?? const [];
    if (_scope == 'GROUP' && _groupId == null && groups.isNotEmpty) {
      _groupId = groups.first.id;
    } else if (_scope == 'GROUP' &&
        _groupId == null &&
        groups.isEmpty &&
        !groupsAsync.isLoading) {
      _scope = 'PAIR';
    }

    final personalDebtsAsync = ref.watch(myPersonalDebtsProvider);
    final billsEnv = ref.watch(settlementAllBillsProvider).valueOrNull;
    final allBills = billsEnv?.data ?? const <BillSummaryDto>[];

    if (_uncertain != null) {
      return PopScope(
        canPop: false,
        child: BillPage(
          title: 'Chưa rõ kết quả tạo đợt',
          bottom: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton(
                key: const Key('settlement-issue-check-status'),
                onPressed: _busy ? null : _reconcileIssue,
                child: Text(_busy ? 'Đang kiểm tra…' : 'Kiểm tra trạng thái'),
              ),
              const SizedBox(height: 8),
              ExmaSecondaryPillButton(
                key: const Key('settlement-uncertain-exit'),
                onPressed: _busy
                    ? null
                    : () {
                        _invalidateSettlementProviders();
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/debts');
                        }
                      },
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
                    color: ExmaColors.olive,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Đợt thanh toán có thể đã được ghi nhận. Hãy kiểm tra trạng thái với cùng khóa giao dịch trước khi gửi lại.',
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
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

    // Build counterparties prioritized by open net balances
    final summary = personalDebtsAsync.valueOrNull?.data;
    final counterpartyById = <String, MemberBalanceDto>{
      for (final g in groups)
        for (final m in g.members)
          if (m.id != session.userId)
            m.id: MemberBalanceDto(
              userId: m.id,
              displayName: m.name,
              netBalanceVnd: 0,
            ),
      for (final m in summary?.memberBalances ?? const <MemberBalanceDto>[])
        if (m.userId != session.userId) m.userId: m,
    };
    final counterparties = counterpartyById.values.toList()
      ..sort((a, b) {
        final cmp = b.netBalanceVnd.abs().compareTo(a.netBalanceVnd.abs());
        return cmp != 0 ? cmp : a.displayName.compareTo(b.displayName);
      });

    if (_scope == 'PAIR' &&
        _counterpartyId == null &&
        counterparties.isNotEmpty) {
      _counterpartyId = counterparties.first.userId;
    }

    final scopeSummaryAsync = (_scope == 'GROUP' && _groupId != null)
        ? ref.watch(
            debtsSummaryProvider((
              scope: 'GROUP',
              groupId: _groupId,
              counterpartyId: null,
            )),
          )
        : (_scope == 'PAIR' && _counterpartyId != null)
            ? ref.watch(
                debtsSummaryProvider((
                  scope: 'PAIR',
                  groupId: null,
                  counterpartyId: _counterpartyId,
                )),
              )
            : personalDebtsAsync;

    final openSources =
        scopeSummaryAsync.valueOrNull?.data.openSources ?? const [];
    final isStaleOrOffline = session.isOffline ||
        (personalDebtsAsync.valueOrNull?.isFromStaleCache ?? false) ||
        (scopeSummaryAsync.valueOrNull?.isFromStaleCache ?? false) ||
        (billsEnv?.isFromStaleCache ?? false);
    final openBillIds = openSources.map((s) => s.billId).toSet();
    final byBillRemaining = <String, int>{};
    for (final s in openSources) {
      byBillRemaining[s.billId] =
          (byBillRemaining[s.billId] ?? 0) + s.remainingAmountVnd;
    }

    final candidateBills = [
      for (final id in openBillIds)
        allBills.where((b) => b.id == id).firstOrNull,
    ];

    if (!_initializedBills && openBillIds.isNotEmpty) {
      _initializedBills = true;
      _selectedBillIds.addAll(openBillIds);
    }

    // Step 1 (UI-24): Preview & Issue
    if (_step == 1 && _preview != null) {
      final p = _preview!;
      final selectedDetails = allBills
          .where((b) => _selectedBillIds.contains(b.id))
          .toList();
      final advByUser = <String, int>{};
      final usedByUser = <String, int>{};
      final nameByUser = <String, String>{};
      for (final b in selectedDetails) {
        for (final s in b.participantSummaries) {
          nameByUser[s.userId] = s.displayName;
          advByUser[s.userId] = (advByUser[s.userId] ?? 0) + s.paidAdvanceVnd;
          usedByUser[s.userId] = (usedByUser[s.userId] ?? 0) + s.consumedVnd;
        }
      }

      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop || _busy) return;
          setState(() {
            _step = 0;
            _error = null;
          });
        },
        child: BillPage(
          title: 'Cách thanh toán',
          bottom: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton(
                key: const Key('issue-settlement-cta'),
                onPressed: (!_busy && !isStaleOrOffline && p.canIssue)
                    ? _issueBatch
                    : null,
                child: Text(
                  _busy ? 'Đang phát hành…' : 'Tạo đợt thanh toán',
                ),
              ),
              const SizedBox(height: 8),
              ExmaSecondaryPillButton(
                key: const Key('settlement-back-to-select'),
                onPressed: _busy
                    ? null
                    : () => setState(() {
                          _step = 0;
                          _error = null;
                        }),
                child: const Text('Chọn lại hóa đơn'),
              ),
            ],
          ),
          children: [
            OfflineBanner(
              key: const Key('settlement-step1-offline-banner'),
              isOffline: isStaleOrOffline,
              message:
                  'Đang ngoại tuyến hoặc dữ liệu cũ — không thể phát hành đợt thanh toán lúc này',
            ),
            const Text(
              'Trừ các khoản nợ qua lại để tối giản số lần chuyển khoản.',
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(color: ExmaColors.dangerInk),
              ),
            ],
            if (!p.canIssue) ...[
              const SizedBox(height: 6),
              if (p.scope == 'GROUP' && p.sourceSnapshots.isNotEmpty)
                ExmaCalloutCard(
                  backgroundColor: ExmaColors.dangerBg,
                  borderColor: const Color(0xFFF3C8C2),
                  child: Column(
                    key: const Key('cannot-issue-group-banner'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Chỉ chủ nhóm mới có quyền phát hành đợt tất toán nhóm.',
                        style: TextStyle(
                          color: ExmaColors.dangerInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Thành viên có thể tất toán trực tiếp 1-1 ngay với từng người trong nhóm.',
                        style: TextStyle(color: ExmaColors.dangerInk),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        key: const Key('switch-to-pair-settlement-button'),
                        onPressed: _busy
                            ? null
                            : () => _switchToPairScope(counterparties),
                        icon: const Icon(Icons.people_outline_rounded, size: 18),
                        label: const Text('Chuyển sang Theo cặp trực tiếp'),
                      ),
                    ],
                  ),
                )
              else
                const ExmaCalloutCard(
                  accentBar: true,
                  child: Text(
                    'Chưa có công nợ mở cần tất toán trong phạm vi này.',
                    style: TextStyle(color: ExmaColors.pastelInk),
                  ),
                ),
            ],
            const SizedBox(height: 8),
            Card(
              key: const Key('preview-transfer-summary-card'),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Khoản cần chuyển',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: ExmaColors.olive,
                            ),
                          ),
                        ),
                        Text(
                          formatVnd(p.totalTransferAmountVnd),
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    amountRow(
                      'Tổng hóa đơn (${p.selectedBillsCount} hóa đơn)',
                      p.selectedBillsTotalVnd,
                    ),
                    if (p.totalNettedVnd > 0)
                      amountRow('Triệt tiêu bù trừ chéo', p.totalNettedVnd),
                    if (p.isZeroNetting)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          'Nợ chéo triệt tiêu hoàn toàn về 0 đ — hoàn tất ngay, không cần chuyển khoản ngoài ứng dụng.',
                          style: TextStyle(
                            color: ExmaColors.olive,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    for (final tr in p.proposedTransfers)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          '${tr.fromDisplayName} trả ${tr.toDisplayName}: ${formatVnd(tr.amountVnd)}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (nameByUser.isNotEmpty) ...[
              const ExmaSectionLabel('BẢNG ỨNG / DÙNG THEO THÀNH VIÊN'),
              for (final uid in nameByUser.keys)
                Builder(builder: (context) {
                  final adv = advByUser[uid] ?? 0;
                  final used = usedByUser[uid] ?? 0;
                  final diff = adv - used;
                  return Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      leading: ExmaAvatar(nameByUser[uid]!),
                      title: Text(
                        nameByUser[uid]!,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        'Ứng ${formatVnd(adv)} · Dùng ${formatVnd(used)}',
                      ),
                      trailing: Text(
                        diff > 0 ? '+${formatVnd(diff)}' : formatVnd(diff),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: diff < 0
                              ? ExmaColors.dangerInk
                              : ExmaColors.olive,
                        ),
                      ),
                    ),
                  );
                }),
            ],
          ],
        ),
      );
    }

    // Step 0 (UI-23): Select source bills
    var selectedTotalVnd = 0;
    for (final bid in _selectedBillIds) {
      if (!openBillIds.contains(bid)) continue;
      final b = allBills.where((x) => x.id == bid).firstOrNull;
      selectedTotalVnd += b?.totalAmountVnd ?? (byBillRemaining[bid] ?? 0);
    }
    final activeSelectedCount =
        _selectedBillIds.where(openBillIds.contains).length;

    final selectedGroupDetail = _scope == 'GROUP' && _groupId != null
        ? groupDetails.where((g) => g.id == _groupId).firstOrNull
        : null;
    final isNonOwnerGroupMember = selectedGroupDetail != null &&
        session.userId != null &&
        selectedGroupDetail.ownerId != session.userId;

    return PopScope(
      canPop: !_busy,
      child: BillPage(
        title: 'Chọn hóa đơn',
        bottom: FilledButton(
          key: const Key('preview-settlement-cta'),
          onPressed: (_busy || isStaleOrOffline || activeSelectedCount == 0)
              ? null
              : () => _loadPreview(openBillIds.toList()),
          child: Text(_busy ? 'Đang tính…' : 'Xem cách tính khoản trả'),
        ),
        children: [
          OfflineBanner(
            key: const Key('settlement-step0-offline-banner'),
            isOffline: isStaleOrOffline,
            message:
                'Đang ngoại tuyến hoặc dữ liệu lưu tạm — vui lòng làm mới khi có mạng trước khi tất toán',
          ),
          const Text('Chọn các hóa đơn đã xác nhận có nghĩa vụ đang mở.'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (groups.isNotEmpty)
                ChoiceChip(
                  key: const Key('settlement-scope-group'),
                  label: const Text('Theo nhóm'),
                  selected: _scope == 'GROUP',
                  onSelected: (_) => setState(() {
                    _scope = 'GROUP';
                    _groupId ??= groups.first.id;
                    _initializedBills = false;
                    _selectedBillIds.clear();
                    _error = null;
                  }),
                ),
              ChoiceChip(
                key: const Key('settlement-scope-pair'),
                label: const Text('Theo cặp trực tiếp'),
                selected: _scope == 'PAIR',
                onSelected: (_) => setState(() {
                  _scope = 'PAIR';
                  _counterpartyId ??= counterparties.firstOrNull?.userId;
                  _initializedBills = false;
                  _selectedBillIds.clear();
                  _error = null;
                }),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_scope == 'GROUP' && groups.isNotEmpty)
            ExmaFieldCard(
              child: DropdownButtonFormField<String>(
                key: ValueKey('group-$_groupId'),
                initialValue: groups.any((g) => g.id == _groupId)
                    ? _groupId
                    : groups.first.id,
                isExpanded: true,
                decoration: exmaEmbeddedDecoration(labelText: 'Nhóm'),
                items: [
                  for (final g in groups)
                    DropdownMenuItem(
                      value: g.id,
                      child: Text(g.name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (v) => setState(() {
                  _groupId = v;
                  _initializedBills = false;
                  _selectedBillIds.clear();
                  _error = null;
                }),
              ),
            ),
          if (isNonOwnerGroupMember) ...[
            const SizedBox(height: 6),
            ExmaCalloutCard(
              accentBar: true,
              child: Column(
                key: const Key('step0-non-owner-group-hint'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Chủ nhóm (${selectedGroupDetail.ownerDisplayName}) phát hành đợt tất toán chung. Bạn có thể xem trước bù trừ nhóm hoặc chuyển sang Theo cặp trực tiếp để trả 1-1 ngay.',
                    style: const TextStyle(color: ExmaColors.pastelInk),
                  ),
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _switchToPairScope(counterparties),
                    icon: const Icon(Icons.people_outline_rounded, size: 18),
                    label: const Text('Chuyển sang Theo cặp trực tiếp'),
                  ),
                ],
              ),
            ),
          ],
          if (_scope == 'PAIR' && counterparties.isNotEmpty)
            ExmaFieldCard(
              child: DropdownButtonFormField<String>(
                key: ValueKey('pair-$_counterpartyId'),
                initialValue:
                    counterparties.any((c) => c.userId == _counterpartyId)
                        ? _counterpartyId
                        : counterparties.first.userId,
                isExpanded: true,
                decoration: exmaEmbeddedDecoration(labelText: 'Người đối ứng'),
                items: [
                  for (final cp in counterparties)
                    DropdownMenuItem(
                      value: cp.userId,
                      child: Text(
                        cp.netBalanceVnd == 0
                            ? cp.displayName
                            : '${cp.displayName} (${cp.netBalanceVnd > 0 ? '+' : ''}${formatVnd(cp.netBalanceVnd)})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (v) => setState(() {
                  _counterpartyId = v;
                  _initializedBills = false;
                  _selectedBillIds.clear();
                  _error = null;
                }),
              ),
            ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: const TextStyle(color: ExmaColors.dangerInk),
            ),
          ],
          const SizedBox(height: 12),
          if (openBillIds.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'Không có hóa đơn mở nào trong phạm vi này để tạo đợt thanh toán.',
              ),
            ),
          for (var i = 0; i < openBillIds.length; i++)
            Builder(builder: (context) {
              final bid = openBillIds.elementAt(i);
              final bill = candidateBills[i];
              final checked = _selectedBillIds.contains(bid);
              final remainingVnd = byBillRemaining[bid] ?? 0;
              final displayAmount = bill?.totalAmountVnd ?? remainingVnd;
              return Card(
                key: Key('select-source-bill-$bid'),
                child: CheckboxListTile(
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  value: checked,
                  onChanged: (v) {
                    setState(() {
                      if (v == true) {
                        _selectedBillIds.add(bid);
                      } else {
                        _selectedBillIds.remove(bid);
                      }
                    });
                  },
                  title: Text(
                    bill?.title ?? 'Hóa đơn nguồn',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Còn mở: ${formatVnd(remainingVnd)} · ${checked ? 'Đã chọn' : 'Chưa chọn'}',
                  ),
                  secondary: Text(
                    formatVnd(displayAmount),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: ExmaColors.olive,
                    ),
                  ),
                ),
              );
            }),
          Card(
            key: const Key('selected-sources-total-card'),
            color: ExmaColors.calloutBg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: ExmaColors.calloutBorder),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Tổng đã chọn',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text('$activeSelectedCount hóa đơn'),
                      ],
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      formatVnd(selectedTotalVnd),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: ExmaColors.olive,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
