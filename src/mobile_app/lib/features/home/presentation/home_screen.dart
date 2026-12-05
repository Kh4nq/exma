import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../bills/application/bill_providers.dart';

/// Authenticated home screen matching Figma `UI-04`.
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
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          session.displayName != null && session.displayName!.isNotEmpty
              ? 'Xin chào, ${session.displayName}'
              : 'ExMa',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          InkWell(
            key: const Key('home-search'),
            onTap: () => context.push('/search'),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E5D8)),
              ),
              child: Row(
                children: [
                  Icon(Icons.search, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 10),
                  Text(
                    'Tìm kiếm mặt hàng, hóa đơn...',
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFECF2C4),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE2E5D8)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Chia cùng nhau',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: const Color(0xFF232A16),
                            ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Ghi nhanh hóa đơn, tách từng món và theo dõi công nợ rõ ràng.',
                        style: TextStyle(color: Color(0xFF232A16)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  key: const Key('home-quick-add'),
                  onPressed: () => context.push('/bills/new'),
                  child: const Text('+ Hóa đơn'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Text('Nhóm', style: Theme.of(context).textTheme.titleLarge),
              const Spacer(),
              TextButton(
                key: const Key('home-all-groups'),
                onPressed: () => context.push('/groups'),
                child: const Text('Tất cả nhóm'),
              ),
              TextButton(
                key: const Key('home-new-group'),
                onPressed: () => context.push('/groups/new'),
                child: const Text('+ Nhóm'),
              ),
            ],
          ),
          if (groups.isEmpty)
            const Card(
              child: ListTile(
                leading: Icon(Icons.group_outlined),
                title: Text('Chưa có nhóm nào'),
                subtitle: Text('Tạo nhóm để chia hóa đơn và tất toán cùng nhau.'),
              ),
            )
          else
            for (final g in groups)
              Card(
                child: ListTile(
                  key: Key('home-group-${g.id}'),
                  leading: const CircleAvatar(child: Icon(Icons.group_outlined)),
                  title: Text(g.name),
                  subtitle: Text('${g.members.length} thành viên'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/groups/${g.id}'),
                ),
              ),
          const SizedBox(height: 20),
          Row(
            children: [
              Text(
                'Bạn bè và người quen',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const Spacer(),
              TextButton(
                key: const Key('home-add-person'),
                onPressed: () => context.push('/bills/new'),
                child: const Text('+ Người'),
              ),
            ],
          ),
          if (participants.isEmpty)
            const Card(
              child: ListTile(
                leading: Icon(Icons.person_outline),
                title: Text('Chưa có người quen'),
                subtitle: Text('Thêm người khi lập hóa đơn chia trực tiếp.'),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in participants)
                  ActionChip(
                    key: Key('home-person-${p.id}'),
                    avatar: const Icon(Icons.person_outline, size: 18),
                    label: Text(p.name),
                    onPressed: () => context.push('/bills/new'),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
