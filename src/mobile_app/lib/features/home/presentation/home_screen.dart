import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/domain/bill_models.dart';
import '../../bills/presentation/bill_widgets.dart';

/// Authenticated home screen matching Figma `UI-04` (`node-id=102-5942`).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(billSessionProvider);
    final groups = ref.watch(billGroupsProvider);
    final participants = ref
        .watch(billParticipantsProvider)
        .where((p) => p.id != session.userId)
        .toList();
    final vaultBills =
        ref.watch(unfilteredBillListProvider).valueOrNull?.data ??
            const <BillSummaryDto>[];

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
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
                  children: [
                    // Pill search entry matching Figma UI-04 top search bar
                    Material(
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
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Chia cùng nhau',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                    color: ExmaColors.pastelInk,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Theo người hoặc theo nhóm',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: ExmaColors.mutedInk,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                InkWell(
                                  key: const Key('home-quick-add'),
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: () => context.push('/bills/new'),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: ExmaColors.olive,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.add_rounded,
                                          size: 16,
                                          color: Colors.white,
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          'Hóa đơn',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          const _HomeHeroEmblem(),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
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
                    // Bạn bè và người quen section
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Bạn bè và người quen',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: ExmaColors.pastelInk,
                            ),
                          ),
                        ),
                        _SectionPillAction(
                          key: const Key('home-add-person'),
                          label: '+ Người',
                          onTap: () => context.push('/bills/new'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (participants.isEmpty)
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
                                    'Thêm người khi lập hóa đơn chia trực tiếp.',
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
                            for (var i = 0; i < participants.length; i++) ...[
                              if (i > 0)
                                const Divider(
                                  height: 1,
                                  thickness: 1,
                                  color: ExmaColors.divider,
                                  indent: 14,
                                  endIndent: 14,
                                ),
                              _HomePersonRow(
                                participant: participants[i],
                                onTap: () => context.push('/bills/new'),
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
        ],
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
    return Material(
      color: ExmaColors.pastel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: ExmaColors.calloutBorder),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: ExmaColors.olive,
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
        borderRadius: BorderRadius.circular(20),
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
              const ExmaBadgeIcon(Icons.groups_outlined),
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

class _HomePersonRow extends StatelessWidget {
  final BillParticipant participant;
  final VoidCallback onTap;

  const _HomePersonRow({
    required this.participant,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: Key('home-person-${participant.id}'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            ExmaAvatar(participant.name, size: 38),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    participant.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: ExmaColors.pastelInk,
                    ),
                  ),
                  const Text(
                    'Chạm để chia nhanh hóa đơn trực tiếp',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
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
    );
  }
}

class _HomeHeroEmblem extends StatelessWidget {
  const _HomeHeroEmblem();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 78,
      height: 78,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: ExmaColors.pastel.withValues(alpha: 0.72),
              shape: BoxShape.circle,
            ),
          ),
          Transform.rotate(
            angle: 0.10,
            child: Container(
              width: 46,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: ExmaColors.calloutBorder),
                boxShadow: [
                  BoxShadow(
                    color: ExmaColors.olive.withValues(alpha: 0.10),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.receipt_long_rounded,
                    size: 22,
                    color: ExmaColors.olive,
                  ),
                  SizedBox(height: 3),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircleAvatar(radius: 2.5, backgroundColor: ExmaColors.olive),
                      SizedBox(width: 5),
                      CircleAvatar(radius: 2.5, backgroundColor: ExmaColors.olive),
                    ],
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
