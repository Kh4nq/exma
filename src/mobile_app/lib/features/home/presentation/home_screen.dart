import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/main_shell.dart';
import '../../../app/theme.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/domain/bill_models.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../../groups/application/group_providers.dart';
import '../../settlement/application/settlement_providers.dart';
import '../application/home_providers.dart';
import '../domain/counterparty_debt.dart';

/// Authenticated home screen matching Figma `UI-04` (`node-id=102-5942`).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(billSessionProvider);
    final groups = ref.watch(billGroupsProvider);
    final vaultBills =
        ref.watch(unfilteredBillListProvider).valueOrNull?.data ??
            const <BillSummaryDto>[];
    final debts = ref.watch(myPersonalDebtsProvider).valueOrNull?.data;
    final counterparties =
        ref.watch(debtCounterpartiesProvider).valueOrNull?.data ??
            const <CounterpartyDebtDto>[];

    final billCountByGroup = <String, int>{};
    for (final bill in vaultBills) {
      final gid = bill.groupId;
      if (gid != null && gid.isNotEmpty) {
        billCountByGroup.update(gid, (v) => v + 1, ifAbsent: () => 1);
      }
    }

    return Scaffold(
      backgroundColor: ExmaColors.cream,
      body: Stack(
        children: [
          const ExmaWaveBackground(),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(unfilteredBillListProvider);
                    ref.invalidate(myPersonalDebtsProvider);
                    ref.invalidate(debtCounterpartiesProvider);
                    ref.invalidate(groupsListProvider);
                    try {
                      await Future.wait([
                        ref.read(unfilteredBillListProvider.future),
                        ref.read(myPersonalDebtsProvider.future),
                        ref.read(debtCounterpartiesProvider.future),
                      ]);
                    } catch (_) {}
                  },
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
                    child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                    // Pill search entry + top notification bell (UI-04)
                    Row(
                      children: [
                        Expanded(
                          child: Material(
                            color: Colors.white,
                            shape: const StadiumBorder(
                              side: BorderSide(color: ExmaColors.border),
                            ),
                            child: InkWell(
                              key: const Key('home-search'),
                              customBorder: const StadiumBorder(),
                              onTap: () => context.push('/search'),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 13,
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.search_rounded,
                                      size: 20,
                                      color: ExmaColors.mutedInk,
                                    ),
                                    const SizedBox(width: 10),
                                    const Expanded(
                                      child: Text(
                                        'Tìm kiếm mặt hàng, hóa đơn...',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: ExmaColors.mutedInk,
                                          fontSize: 14.5,
                                        ),
                                      ),
                                    ),
                                    if (session.displayName != null &&
                                        session.displayName!.trim().isNotEmpty)
                                      ExmaAvatar(session.displayName!, size: 28),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const MainShellNotificationBell(),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Frosted cream hero card ("Chia cùng nhau") matching UI-04
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 18, 16, 18),
                      decoration: BoxDecoration(
                        color: const Color(0xF2F7F9EC),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.92),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: ExmaColors.olive.withValues(alpha: 0.05),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Chia cùng nhau',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                    color: ExmaColors.pastelInk,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Theo người hoặc theo nhóm',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: ExmaColors.mutedInk,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: 8),
                          ExmaGhostMascot(
                            key: Key('home-mascot'),
                            size: 86,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _HomeDebtSummaryCard(
                      toReceiveVnd: debts?.myToReceiveVnd ?? 0,
                      toPayVnd: debts?.myToPayVnd ?? 0,
                      onTap: () => context.go('/debts'),
                    ),
                    const SizedBox(height: 20),
                    // Nhóm section header + pastel action pills
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Nhóm',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: ExmaColors.pastelInk,
                            ),
                          ),
                        ),
                        _SectionPillAction(
                          key: const Key('home-all-groups'),
                          label: 'Tất cả nhóm',
                          onTap: () => context.push('/groups'),
                        ),
                        const SizedBox(width: 8),
                        _SectionPillAction(
                          key: const Key('home-new-group'),
                          label: '+ Nhóm',
                          onTap: () => context.push('/groups/new'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (groups.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: ExmaColors.border),
                        ),
                        child: const Row(
                          children: [
                            ExmaBadgeIcon(Icons.groups_outlined),
                            SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Chưa có nhóm nào',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: ExmaColors.pastelInk,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Tạo nhóm để chia hóa đơn và tất toán cùng nhau.',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: ExmaColors.mutedInk,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      for (final g in groups) ...[
                        _HomeGroupCard(
                          group: g,
                          billCount: billCountByGroup[g.id] ?? 0,
                          onTap: () => context.push('/groups/${g.id}'),
                        ),
                        const SizedBox(height: 8),
                      ],
                    const SizedBox(height: 18),
                    // Bạn bè và người quen section (connected to /debts/counterparties)
                    const Text(
                      'Bạn bè và người quen',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: ExmaColors.pastelInk,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (counterparties.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: ExmaColors.border),
                        ),
                        child: const Row(
                          children: [
                            ExmaBadgeIcon(Icons.person_outline_rounded),
                            SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Chưa có người quen',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: ExmaColors.pastelInk,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Tạo hóa đơn chia chung để theo dõi công nợ 1-1.',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: ExmaColors.mutedInk,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: ExmaColors.border),
                        ),
                        child: Column(
                          children: [
                            for (var i = 0;
                                i < counterparties.length;
                                i++) ...[
                              if (i > 0)
                                const Divider(
                                  height: 1,
                                  thickness: 1,
                                  color: ExmaColors.divider,
                                  indent: 14,
                                  endIndent: 14,
                                ),
                              _HomeCounterpartyRow(
                                counterparty: counterparties[i],
                                onTap: () {
                                  final c = counterparties[i];
                                  final name = c.displayName.trim();
                                  context.push(
                                    Uri(
                                      path: '/debts/pair/${c.userId}',
                                      queryParameters: name.isNotEmpty
                                          ? {'name': name}
                                          : null,
                                    ).toString(),
                                  );
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              ),
                ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeDebtSummaryCard extends StatelessWidget {
  final int toReceiveVnd;
  final int toPayVnd;
  final VoidCallback onTap;

  const _HomeDebtSummaryCard({
    required this.toReceiveVnd,
    required this.toPayVnd,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSettled = toReceiveVnd == 0 && toPayVnd == 0;
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: ExmaColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const Key('home-debts-strip'),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                const ExmaBadgeIcon(
                  Icons.account_balance_wallet_outlined,
                  size: 38,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tổng hợp công nợ',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                          color: ExmaColors.pastelInk,
                        ),
                      ),
                      const SizedBox(height: 2),
                      if (isSettled)
                        const Text(
                          'Đã cân bằng · 0 đ',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: ExmaColors.olive,
                            fontFeatures: exmaTabularFigures,
                          ),
                        )
                      else
                        Wrap(
                          spacing: 10,
                          runSpacing: 2,
                          children: [
                            if (toReceiveVnd > 0)
                              Text(
                                'Nhận ${formatVnd(toReceiveVnd)}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: ExmaColors.olive,
                                  fontFeatures: exmaTabularFigures,
                                ),
                              ),
                            if (toPayVnd > 0)
                              Text(
                                'Trả ${formatVnd(toPayVnd)}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: ExmaColors.dangerInk,
                                  fontFeatures: exmaTabularFigures,
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: ExmaColors.olive,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionPillAction extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _SectionPillAction({
    super.key,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        child: Center(
          widthFactor: 1,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: ExmaColors.pastel,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: ExmaColors.pastelInk,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeGroupCard extends StatelessWidget {
  final BillGroup group;
  final int billCount;
  final VoidCallback onTap;

  const _HomeGroupCard({
    required this.group,
    required this.billCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final subtitle = billCount > 0
        ? '${group.members.length} thành viên · $billCount hóa đơn'
        : '${group.members.length} thành viên';

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: ExmaColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('home-group-${group.id}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: ExmaColors.pastel,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.groups_outlined,
                  size: 20,
                  color: ExmaColors.olive,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15.5,
                        color: ExmaColors.pastelInk,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: ExmaColors.mutedInk,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 18,
                color: ExmaColors.mutedInk,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeCounterpartyRow extends StatelessWidget {
  final CounterpartyDebtDto counterparty;
  final VoidCallback onTap;

  const _HomeCounterpartyRow({
    required this.counterparty,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final balance = counterparty.netBalanceVnd;
    final statusText = balance > 0
        ? 'Họ nợ bạn'
        : balance < 0
            ? 'Bạn nợ họ'
            : 'Đã cân bằng';
    final subtitle = counterparty.sharedBillCount > 0
        ? '$statusText · ${counterparty.sharedBillCount} hóa đơn chung'
        : statusText;
    final amountText = balance > 0
        ? '+${formatVnd(balance)}'
        : balance < 0
            ? '-${formatVnd(-balance)}'
            : '0 đ';
    final amountColor = balance > 0
        ? ExmaColors.olive
        : balance < 0
            ? ExmaColors.dangerInk
            : ExmaColors.mutedInk;

    return InkWell(
      key: Key('home-person-${counterparty.userId}'),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              ExmaAvatar(counterparty.displayName, size: 38),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      counterparty.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: ExmaColors.pastelInk,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: ExmaColors.mutedInk,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 118),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    amountText,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: amountColor,
                      fontFeatures: exmaTabularFigures,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: ExmaColors.mutedInk,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
