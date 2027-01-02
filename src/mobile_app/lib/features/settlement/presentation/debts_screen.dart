import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../../core/session/session_state.dart' show tokenStoreProvider;
import '../../../core/widgets/offline_banner.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/domain/bill_repository.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../../groups/application/group_providers.dart';
import '../../home/application/home_providers.dart';
import '../application/quick_pair_providers.dart';
import '../application/settlement_providers.dart';
import 'quick_pair_sheet.dart';

/// `/debts` screen (`UI-22` / `UC-13`): displays `Cần nhận` / `Cần trả`,
/// open obligation sources, active batches, group/pair settlement shortcuts,
/// creditor payment-profile setup nudge, and `OfflineBanner` when offline.
class DebtsScreen extends ConsumerStatefulWidget {
  final String? initialScope;
  final String? initialGroupId;
  const DebtsScreen({
    super.key,
    this.initialScope,
    this.initialGroupId,
  });

  @override
  ConsumerState<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends ConsumerState<DebtsScreen> {
  String _scope = 'PERSONAL';
  String? _selectedGroupId;
  String? _opening;

  Future<void> _quick(String peer, String owner) async {
    if (_opening != null || !canSendFor(ref, owner)) return;
    final store = ref.read(tokenStoreProvider);
    final epoch = store.sessionEpoch;
    bool current() =>
        mounted &&
        identical(store, ref.read(tokenStoreProvider)) &&
        store.sessionEpoch == epoch &&
        canSendFor(ref, owner);

    setState(() => _opening = peer);
    try {
      final env =
          await ref.read(remoteCounterpartyDebtRepositoryProvider).pair(peer);
      if (!current()) return;
      if (env.isFromStaleCache || env.data.available == 0) {
        await context.push('/debts/pair/${Uri.encodeComponent(peer)}');
        return;
      }
      final id =
          await showQuickPairSheet(context, owner: owner, pair: env.data);
      if (!current() || id == null || id.isEmpty) return;
      await context.push('/transfers/${Uri.encodeComponent(id)}');
    } catch (_) {
      if (current()) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Chưa tải được số khả dụng. Hãy tải lại sổ nợ.')));
      }
    } finally {
      if (mounted) setState(() => _opening = null);
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialScope?.toUpperCase() == 'GROUP' &&
        widget.initialGroupId != null &&
        widget.initialGroupId!.isNotEmpty) {
      _scope = 'GROUP';
      _selectedGroupId = widget.initialGroupId;
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(billSessionProvider);
    final groups = ref.watch(billGroupsProvider);
    final groupsAsync = ref.watch(groupsListProvider);
    final allBills = ref.watch(settlementAllBillsProvider).valueOrNull?.data ??
        const <BillSummaryDto>[];
    final billsMap = {
      for (final b in allBills) b.id: b,
    };

    final groupValid = _scope == 'GROUP' &&
        _selectedGroupId != null &&
        (groupsAsync.isLoading || groups.any((g) => g.id == _selectedGroupId));
    final effectiveScope =
        _scope == 'GROUP' && !groupValid ? 'PERSONAL' : _scope;
    final effectiveGroupId =
        effectiveScope == 'GROUP' ? _selectedGroupId : null;

    final queryArgs = (
      scope: effectiveScope,
      groupId: effectiveGroupId,
      counterpartyId: null,
    );
    final summaryAsync = ref.watch(debtsSummaryProvider(queryArgs));
    final isStale = summaryAsync.valueOrNull?.isFromStaleCache ?? false;
    final isOffline = isStale || session.isOffline || session.sessionExpired;
    final quick = effectiveScope == 'PERSONAL' &&
        !ref.watch(demoModeProvider) &&
        session.isAuthenticated &&
        session.userId != null;
    final myProfile = isOffline
        ? null
        : ref.watch(myPaymentProfileProvider).valueOrNull?.data;

    return BillPage(
      title: 'Công nợ',
      onRefresh: () async {
        ref.invalidate(debtsSummaryProvider(queryArgs));
        ref.invalidate(myPersonalDebtsProvider);
        ref.invalidate(settlementAllBillsProvider);
        ref.invalidate(groupsListProvider);
        try {
          await ref.read(debtsSummaryProvider(queryArgs).future);
        } catch (_) {}
      },
      actions: [
        IconButton(
          key: const Key('debts-go-bills-action'),
          tooltip: 'Kho hóa đơn',
          onPressed: () => context.go('/bills'),
          icon: const Icon(Icons.receipt_long_outlined),
        ),
        IconButton(
          key: const Key('debts-go-profile-action'),
          tooltip: 'Hồ sơ cá nhân',
          onPressed: () => context.push('/profile'),
          icon: const Icon(Icons.person_outline_rounded),
        ),
      ],
      bottom: FilledButton(
        key: const Key('open-new-settlement'),
        onPressed: isOffline
            ? null
            : () {
                final uri = Uri(
                  path: '/settlements/new',
                  queryParameters: {
                    if (_scope == 'GROUP' && _selectedGroupId != null) ...{
                      'scope': 'GROUP',
                      'groupId': _selectedGroupId!,
                    },
                  },
                );
                context.push(uri.toString());
              },
        child: Text(effectiveScope == 'GROUP'
            ? 'Tất toán nhóm'
            : 'Chọn hóa đơn cần trả'),
      ),
      children: [
        OfflineBanner(
          key: const Key('debts-offline-banner'),
          isOffline: isOffline,
          message:
              'Đang ngoại tuyến — chỉ xem số dư lưu tạm, không phát hành đợt tất toán khi mất mạng',
        ),
        Text(
          'Bạn là ${session.displayName ?? 'Người dùng'} · Số dư chỉ giảm sau khi bên nhận xác nhận đã nhận đủ.',
        ),
        if (groups.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                key: const Key('debts-scope-personal'),
                label: const Text('Tổng hợp của tôi'),
                selected: _scope == 'PERSONAL',
                onSelected: (_) => setState(() {
                  _scope = 'PERSONAL';
                  _selectedGroupId = null;
                }),
              ),
              for (final g in groups)
                ChoiceChip(
                  key: Key('debts-scope-group-${g.id}'),
                  label: Text('Nhóm ${g.name}'),
                  selected: _scope == 'GROUP' && _selectedGroupId == g.id,
                  onSelected: (_) => setState(() {
                    _scope = 'GROUP';
                    _selectedGroupId = g.id;
                  }),
                ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        ...summaryAsync.when(
          skipLoadingOnRefresh: false,
          loading: () => const [
            Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
          error: (e, _) => [
            Text(
              e is ApiError ? e.message : 'Không tải được tổng hợp công nợ.',
              style: const TextStyle(color: ExmaColors.dangerInk),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => ref.invalidate(debtsSummaryProvider(queryArgs)),
              child: const Text('Thử lại'),
            ),
          ],
          data: (env) {
            final summary = env.data;
            final balances =
                {for (final m in summary.memberBalances) m.userId: m}.values;
            final sources =
                {for (final s in summary.openSources) s.obligationId: s}.values;
            final batches = {
              for (final a in summary.activeBatches) a.batchId: a
            }.values.toList();
            final namesById = <String, String>{
              for (final g in groups)
                for (final m in g.members)
                  if (m.name.trim().isNotEmpty) m.id: m.name,
              for (final b in allBills)
                for (final p in b.participantSummaries)
                  if (p.displayName.trim().isNotEmpty) p.userId: p.displayName,
              for (final m in summary.memberBalances)
                if (m.displayName.trim().isNotEmpty) m.userId: m.displayName,
              if (session.userId != null)
                session.userId!: session.displayName ?? 'Bạn',
            };

            final missingPaymentSetup = myProfile != null &&
                !myProfile.hasQr &&
                (myProfile.accountNumber == null ||
                    myProfile.accountNumber!.trim().isEmpty);

            return [
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Card(
                        key: const Key('debts-to-receive-card'),
                        color: ExmaColors.mintReceiveBg,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: const BorderSide(
                            color: ExmaColors.mintReceiveBorder,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Tổng cần nhận',
                                style: TextStyle(
                                  color: ExmaColors.olive,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  formatVnd(summary.myToReceiveVnd),
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: exmaTabularFigures,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Card(
                        key: const Key('debts-to-pay-card'),
                        color: ExmaColors.warmPayBg,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: const BorderSide(
                            color: ExmaColors.warmPayBorder,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Tổng cần trả',
                                style: TextStyle(
                                  color: ExmaColors.dangerInk,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  formatVnd(summary.myToPayVnd),
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: exmaTabularFigures,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (summary.myToReceiveVnd > 0 &&
                  missingPaymentSetup &&
                  !isOffline)
                ExmaCalloutCard(
                  key: const Key('debts-payment-profile-nudge'),
                  accentBar: true,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    onTap: () => context.push('/payment-profile'),
                    leading: const ExmaBadgeIcon(
                      Icons.qr_code_2_rounded,
                      backgroundColor: Colors.white,
                      size: 38,
                    ),
                    title: const Text(
                      'Cập nhật tài khoản / mã QR nhận tiền',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: ExmaColors.pastelInk,
                      ),
                    ),
                    subtitle: const Text(
                      'Bạn đang có khoản cần nhận — thêm STK hoặc mã QR để người trả chuyển nhanh hơn.',
                      style: TextStyle(color: ExmaColors.mutedInk),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: ExmaColors.olive,
                    ),
                  ),
                ),
              if (summary.activeBatches.isNotEmpty) ...[
                const ExmaSectionLabel('ĐỢT THANH TOÁN ĐANG MỞ'),
                for (var i = 0; i < batches.length; i++)
                  Builder(builder: (context) {
                    final ab = batches[i];
                    final batchTitle = batches.length > 1
                        ? 'Đợt tất toán đang mở #${i + 1}'
                        : 'Đợt tất toán đang mở';
                    return Card(
                      key: Key('active-batch-${ab.batchId}'),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        onTap: () => context.push('/settlements/${ab.batchId}'),
                        leading: const ExmaBadgeIcon(Icons.sync_alt_rounded),
                        title: Text(
                          batchTitle,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          'Tiến độ: Đã nhận đủ ${ab.confirmedTransferCount}/${ab.totalTransferCount} khoản',
                        ),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          color: ExmaColors.olive,
                        ),
                      ),
                    );
                  }),
              ],
              if (balances.isNotEmpty) ...[
                const ExmaSectionLabel('SỐ DƯ RÒNG THEO THÀNH VIÊN'),
                for (final mb in balances)
                  Builder(builder: (context) {
                    final isSelf = mb.userId == session.userId;
                    final usePair = quick && !isSelf;
                    final canTapPair =
                        !isSelf && !isOffline && mb.netBalanceVnd != 0;
                    final baseStatus = mb.netBalanceVnd > 0
                        ? 'Cần nhận ròng'
                        : mb.netBalanceVnd < 0
                            ? 'Cần trả ròng'
                            : 'Đã cân bằng';
                    return Card(
                      key: Key('member-balance-${mb.userId}'),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        onTap: usePair
                            ? (isOffline || _opening != null
                                ? null
                                : () => _quick(mb.userId, session.userId!))
                            : canTapPair
                                ? () => context.push(
                                      Uri(
                                        path: '/settlements/new',
                                        queryParameters: {
                                          'scope': 'PAIR',
                                          'counterpartyId': mb.userId,
                                        },
                                      ).toString(),
                                    )
                                : null,
                        leading: ExmaAvatar(mb.displayName),
                        title: Text(
                          isSelf ? '${mb.displayName} (Bạn)' : mb.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          usePair
                              ? (_opening == mb.userId
                                  ? 'Đang kiểm tra…'
                                  : mb.netBalanceVnd == 0
                                      ? 'Xem sổ nợ'
                                      : mb.netBalanceVnd > 0
                                          ? 'Bạn cần trả · Trả nhanh'
                                          : 'Bạn cần nhận · Thu nhanh')
                              : canTapPair && mb.netBalanceVnd != 0
                                  ? '$baseStatus · Chạm để tất toán 1-1'
                                  : baseStatus,
                        ),
                        trailing: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 132),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              usePair
                                  ? formatVnd(mb.netBalanceVnd.abs())
                                  : mb.netBalanceVnd > 0
                                      ? '+${formatVnd(mb.netBalanceVnd)}'
                                      : formatVnd(mb.netBalanceVnd),
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: (usePair
                                            ? -mb.netBalanceVnd
                                            : mb.netBalanceVnd) <
                                        0
                                    ? ExmaColors.dangerInk
                                    : ExmaColors.olive,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
              ],
              const ExmaSectionLabel('KHOẢN NỢ TỪ HÓA ĐƠN ĐANG MỞ'),
              if (summary.openSources.isEmpty)
                if (summary.activeBatches.isNotEmpty)
                  Card(
                    key: const Key('reserved-obligations-hint-card'),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      onTap: () => context.push(
                        '/settlements/${summary.activeBatches.first.batchId}',
                      ),
                      leading: const ExmaBadgeIcon(Icons.info_outline_rounded),
                      title: const Text(
                        'Không còn khoản nợ mở nào cần tạo đợt mới.',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Số dư bên trên đang chờ xác nhận nhận tiền trong đợt thanh toán đang thực hiện.',
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: ExmaColors.olive,
                      ),
                    ),
                  )
                else
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                      'Không còn khoản nợ mở nào cần tạo đợt mới.',
                    ),
                  ),
              for (final src in sources)
                Card(
                  key: Key('open-source-${src.obligationId}'),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    onTap: () => context.push('/bills/${src.billId}'),
                    leading: const ExmaBadgeIcon(Icons.south_west_rounded),
                    title: Text(
                      '${namesById[src.debtorId] ?? 'Thành viên'} → ${namesById[src.creditorId] ?? 'Thành viên'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      billsMap[src.billId]?.title ?? 'Hóa đơn nguồn',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 132),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          '${formatVnd(src.remainingAmountVnd)} ›',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: ExmaColors.olive,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (groups.isNotEmpty &&
                  !isOffline &&
                  effectiveScope != 'GROUP') ...[
                const SizedBox(height: 10),
                for (final g in groups)
                  Card(
                    child: ListTile(
                      key: Key('group-settlement-entry-${g.id}'),
                      contentPadding: const EdgeInsets.all(16),
                      onTap: () => context.push(
                        Uri(
                          path: '/settlements/new',
                          queryParameters: {
                            'scope': 'GROUP',
                            'groupId': g.id,
                          },
                        ).toString(),
                      ),
                      leading: const ExmaBadgeIcon(Icons.swap_horiz_rounded),
                      title: Text(
                        'Thanh toán trong nhóm ${g.name}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Bù trừ nợ chéo và tạo đợt thanh toán nhóm',
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: ExmaColors.olive,
                      ),
                    ),
                  ),
              ],
            ];
          },
        ),
      ],
    );
  }
}
