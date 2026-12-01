import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/domain/bill_repository.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../application/settlement_providers.dart';

/// `/debts` screen (`UI-22` / `UC-13`): displays `Cần nhận` / `Cần trả`,
/// open obligation sources, active batches, group settlement shortcuts, and
/// `OfflineBanner` when offline / reading stale cache.
class DebtsScreen extends ConsumerStatefulWidget {
  const DebtsScreen({super.key});

  @override
  ConsumerState<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends ConsumerState<DebtsScreen> {
  String _scope = 'PERSONAL';
  String? _selectedGroupId;

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(billSessionProvider);
    final groups = ref.watch(billGroupsProvider);
    final billsMap = {
      for (final b in ref.watch(billListProvider).valueOrNull?.data ??
          const <BillSummaryDto>[])
        b.id: b,
    };

    final queryArgs = (
      scope: _scope,
      groupId: _scope == 'GROUP' ? _selectedGroupId : null,
      counterpartyId: null,
    );
    final summaryAsync = ref.watch(debtsSummaryProvider(queryArgs));
    final isStale = summaryAsync.valueOrNull?.isFromStaleCache ?? false;
    final isOffline = isStale || session.isOffline;

    return BillPage(
      title: 'Công nợ',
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
        child: const Text('Chọn hóa đơn cần trả'),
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
            final namesById = {
              for (final m in summary.memberBalances) m.userId: m.displayName,
              if (session.userId != null)
                session.userId!: session.displayName ?? 'Bạn',
            };

            return [
              Row(
                children: [
                  Expanded(
                    child: Card(
                      key: const Key('debts-to-receive-card'),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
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
                            Text(
                              formatVnd(summary.myToReceiveVnd),
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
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
                      child: Padding(
                        padding: const EdgeInsets.all(16),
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
                            Text(
                              formatVnd(summary.myToPayVnd),
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (summary.activeBatches.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Đợt thanh toán đang thực hiện',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                for (final ab in summary.activeBatches)
                  Card(
                    key: Key('active-batch-${ab.batchId}'),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      onTap: () => context.push('/settlements/${ab.batchId}'),
                      leading: const CircleAvatar(
                        backgroundColor: ExmaColors.pastel,
                        child: Icon(
                          Icons.sync_alt_rounded,
                          color: ExmaColors.olive,
                        ),
                      ),
                      title: const Text(
                        'Đợt tất toán đang mở',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        'Tiến độ: Đã nhận đủ ${ab.confirmedTransferCount}/${ab.totalTransferCount} khoản',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                    ),
                  ),
              ],
              if (summary.memberBalances.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Số dư ròng theo thành viên',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                for (final mb in summary.memberBalances)
                  Card(
                    key: Key('member-balance-${mb.userId}'),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      leading: const CircleAvatar(
                        backgroundColor: ExmaColors.pastel,
                        child: Icon(
                          Icons.person_outline_rounded,
                          color: ExmaColors.olive,
                        ),
                      ),
                      title: Text(
                        mb.displayName,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        mb.netBalanceVnd > 0
                            ? 'Cần nhận ròng'
                            : mb.netBalanceVnd < 0
                                ? 'Cần trả ròng'
                                : 'Đã cân bằng',
                      ),
                      trailing: Text(
                        mb.netBalanceVnd > 0
                            ? '+${formatVnd(mb.netBalanceVnd)}'
                            : formatVnd(mb.netBalanceVnd),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: mb.netBalanceVnd < 0
                              ? ExmaColors.dangerInk
                              : ExmaColors.olive,
                        ),
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 12),
              Text(
                'Khoản nghĩa vụ nguồn đang mở',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              if (summary.openSources.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    'Không còn nghĩa vụ mở nào cần tạo đợt mới.',
                  ),
                ),
              for (final src in summary.openSources)
                Card(
                  key: Key('open-source-${src.obligationId}'),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    onTap: () => context.push('/bills/${src.billId}'),
                    leading: const CircleAvatar(
                      backgroundColor: ExmaColors.pastel,
                      child: Icon(
                        Icons.south_west_rounded,
                        color: ExmaColors.olive,
                      ),
                    ),
                    title: Text(
                      '${namesById[src.debtorId] ?? src.debtorId} → ${namesById[src.creditorId] ?? src.creditorId}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      billsMap[src.billId]?.title ?? 'Hóa đơn nguồn',
                    ),
                    trailing: Text(
                      '${formatVnd(src.remainingAmountVnd)} ›',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: ExmaColors.olive,
                      ),
                    ),
                  ),
                ),
              if (groups.isNotEmpty && !isOffline) ...[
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
                      leading: const CircleAvatar(
                        backgroundColor: ExmaColors.pastel,
                        child: Icon(
                          Icons.swap_horiz_rounded,
                          color: ExmaColors.olive,
                        ),
                      ),
                      title: Text(
                        'Thanh toán trong nhóm ${g.name}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Bù trừ nợ chéo và tạo đợt thanh toán nhóm',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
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
