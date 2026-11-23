import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../application/bill_providers.dart';
import '../domain/bill_repository.dart';
import 'bill_widgets.dart';

class BillVaultScreen extends ConsumerWidget {
  const BillVaultScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(billListProvider);
    return BillPage(
        title: 'Kho hóa đơn',
        actions: [
          IconButton(
              tooltip: 'Bộ lọc',
              onPressed: () => showDialog<void>(
                  context: context, builder: (_) => const BillFilterDialog()),
              icon: const Icon(Icons.tune_rounded))
        ],
        bottom: FilledButton.icon(
            onPressed: () => context.push('/bills/new'),
            icon: const Icon(Icons.add),
            label: const Text('Tạo hóa đơn')),
        children: [
          if (ref.watch(demoModeProvider))
            const Text('Dữ liệu demo • chưa kết nối tài khoản'),
          Row(children: [
            const Expanded(child: Text('Những lần chi tiêu, cùng một nơi.')),
            TextButton(
                onPressed: () => context.push('/bills/trash'),
                child: const Text('Thùng rác'))
          ]),
          ...result.when(
              skipLoadingOnRefresh: false,
              loading: () => [const Center(child: CircularProgressIndicator())],
              error: (e, st) => [
                    const Text('Không tải được hóa đơn'),
                    OutlinedButton(
                        onPressed: () => ref.invalidate(billListProvider),
                        child: const Text('Thử lại'))
                  ],
              data: (envelope) {
                final bills = [...envelope.data]
                  ..sort((a, b) => b.purchaseDate.compareTo(a.purchaseDate));
                if (bills.isEmpty)
                  return [
                    const Padding(
                        padding: EdgeInsets.all(40),
                        child: Text(
                            'Chưa có hóa đơn. Tạo hóa đơn đầu tiên để bắt đầu.'))
                  ];
                String? day;
                return [
                  if (envelope.isFromStaleCache)
                    const Text('Ngoại tuyến — dữ liệu lưu có thể đã cũ'),
                  for (final b in bills) ...[
                    if (day != b.purchaseDate)
                      Padding(
                          padding: const EdgeInsets.only(top: 22, bottom: 6),
                          child: Text(day = b.purchaseDate,
                              style: Theme.of(context).textTheme.titleMedium)),
                    Card(
                        child: ListTile(
                            contentPadding: const EdgeInsets.all(16),
                            onTap: () => context.push('/bills/${b.id}'),
                            leading: const CircleAvatar(
                                backgroundColor: Color(0xFFECF2C4),
                                child: Icon(Icons.receipt_long_outlined)),
                            title: Text(b.title),
                            subtitle: Text(
                                '${ref.watch(billParticipantsProvider).where((p) => p.id == b.payerId).map((p) => p.name).firstOrNull ?? b.payerId} ứng • ${scopeLabel(b.scope.jsonValue)}\n${statusLabel(b.status)}'),
                            trailing: Text(formatVnd(b.totalAmountVnd),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)))),
                  ]
                ];
              }),
        ]);
  }
}

class BillFilterDialog extends ConsumerStatefulWidget {
  const BillFilterDialog({super.key});
  @override
  ConsumerState<BillFilterDialog> createState() => _BillFilterDialogState();
}

class _BillFilterDialogState extends ConsumerState<BillFilterDialog> {
  final from = TextEditingController(), to = TextEditingController();
  String? group, person, payment, error;
  @override
  void initState() {
    super.initState();
    final f = ref.read(billFilterProvider);
    from.text = f.fromDate ?? '';
    to.text = f.toDate ?? '';
    group = f.groupId;
    person = f.participantId;
    payment = f.paymentStatus;
  }

  @override
  void dispose() {
    from.dispose();
    to.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
          title: const Text('Bộ lọc hóa đơn'),
          content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
                controller: from,
                decoration:
                    const InputDecoration(labelText: 'Từ ngày (YYYY-MM-DD)')),
            const SizedBox(height: 12),
            TextField(
                controller: to,
                decoration:
                    const InputDecoration(labelText: 'Đến ngày (YYYY-MM-DD)')),
            DropdownButtonFormField<String>(
                initialValue: group,
                decoration: const InputDecoration(labelText: 'Nhóm'),
                items: [
                  const DropdownMenuItem(value: '', child: Text('Tất cả nhóm')),
                  for (final g in ref.read(billGroupsProvider))
                    DropdownMenuItem(value: g.id, child: Text(g.name))
                ],
                onChanged: (v) => group = v == '' ? null : v),
            DropdownButtonFormField<String>(
                initialValue: person,
                decoration: const InputDecoration(labelText: 'Người hưởng'),
                items: [
                  const DropdownMenuItem(
                      value: '', child: Text('Tất cả mọi người')),
                  for (final p in ref.read(billParticipantsProvider))
                    DropdownMenuItem(value: p.id, child: Text(p.name))
                ],
                onChanged: (v) => person = v == '' ? null : v),
            DropdownButtonFormField<String>(
                initialValue: payment,
                decoration: const InputDecoration(labelText: 'Thanh toán'),
                items: const [
                  DropdownMenuItem(value: '', child: Text('Tất cả trạng thái')),
                  DropdownMenuItem(
                      value: 'UNPAID', child: Text('Chưa thanh toán')),
                  DropdownMenuItem(
                      value: 'IN_PROGRESS', child: Text('Đang thanh toán')),
                  DropdownMenuItem(value: 'PAID', child: Text('Đã thanh toán'))
                ],
                onChanged: (v) => payment = v == '' ? null : v),
            if (error != null)
              Text(error!, style: const TextStyle(color: Colors.red)),
          ])),
          actions: [
            TextButton(
                onPressed: () {
                  ref.read(billFilterProvider.notifier).state =
                      const BillFilter(limit: 100);
                  Navigator.pop(context);
                },
                child: const Text('Xóa bộ lọc')),
            FilledButton(
                onPressed: () {
                  bool valid(String s) =>
                      s.isEmpty ||
                      (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(s) &&
                          DateTime.tryParse(s)
                                  ?.toIso8601String()
                                  .substring(0, 10) ==
                              s);
                  if (!valid(from.text) ||
                      !valid(to.text) ||
                      (from.text.isNotEmpty &&
                          to.text.isNotEmpty &&
                          from.text.compareTo(to.text) > 0)) {
                    setState(() => error = 'Kiểm tra khoảng ngày');
                    return;
                  }
                  ref.read(billFilterProvider.notifier).state = BillFilter(
                      fromDate: from.text.isEmpty ? null : from.text,
                      toDate: to.text.isEmpty ? null : to.text,
                      groupId: group,
                      participantId: person,
                      paymentStatus: payment,
                      limit: 100);
                  Navigator.pop(context);
                },
                child: const Text('Áp dụng'))
          ]);
}
