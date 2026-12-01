import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../notifications/application/notification_controller.dart';
import '../application/bill_providers.dart';
import '../domain/bill_repository.dart';
import 'bill_widgets.dart';

String _resolvePayerName(
  BillDetail bill,
  List<BillParticipant> participants,
  SessionState session,
) {
  final fromSummary = bill.participantSummaries
      .where((p) => p.userId == bill.payerId && p.displayName.trim().isNotEmpty)
      .map((p) => p.displayName)
      .firstOrNull;
  if (fromSummary != null && fromSummary != bill.payerId) {
    return fromSummary;
  }
  final fromParticipants = participants
      .where((p) => p.id == bill.payerId && p.name.trim().isNotEmpty)
      .map((p) => p.name)
      .firstOrNull;
  if (fromParticipants != null) return fromParticipants;
  if (session.userId == bill.payerId &&
      session.displayName != null &&
      session.displayName!.trim().isNotEmpty) {
    return session.displayName!;
  }
  return fromSummary ?? bill.payerId;
}

String _vaultTrailingLabel(BillDetail bill) {
  return switch (bill.status) {
    BillStatus.draft => 'Nháp ›',
    BillStatus.cancelled => 'Đã hủy · 0 đ còn mở ›',
    _ => '${formatVnd(bill.totalAmountVnd)} ›',
  };
}

bool _hasActiveFilter(BillFilter f) =>
    f.fromDate != null ||
    f.toDate != null ||
    f.groupId != null ||
    f.participantId != null ||
    f.paymentStatus != null;

class BillVaultScreen extends ConsumerWidget {
  const BillVaultScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(billListProvider);
    final filter = ref.watch(billFilterProvider);
    final session = ref.watch(billSessionProvider);
    final participants = ref.watch(billParticipantsProvider);
    final groups = ref.watch(billGroupsProvider);
    final unreadCount = ref.watch(unreadNotificationCountProvider);
    final isStaleCache = result.valueOrNull?.isFromStaleCache ?? false;
    final showOffline = session.isOffline || isStaleCache;

    return BillPage(
        title: 'Hóa đơn',
        actions: [
          IconButton(
              key: const Key('vault-search-action'),
              tooltip: 'Tìm kiếm',
              onPressed: () => context.push('/search'),
              icon: const Icon(Icons.search_rounded)),
          IconButton(
              key: const Key('vault-notifications-action'),
              tooltip: 'Thông báo',
              onPressed: () => context.push('/notifications'),
              icon: unreadCount > 0
                  ? Badge.count(
                      count: unreadCount,
                      child: const Icon(Icons.notifications_outlined),
                    )
                  : const Icon(Icons.notifications_outlined)),
          IconButton(
              key: const Key('vault-profile-action'),
              tooltip: session.isGuest ? 'Đăng nhập' : 'Hồ sơ',
              onPressed: () => session.isGuest
                  ? context.go('/login')
                  : context.push('/profile'),
              icon: const Icon(Icons.person_outline)),
        ],
        bottom: FilledButton.icon(
            onPressed: () => context.push('/bills/new'),
            icon: const Icon(Icons.add),
            label: const Text('Tạo hóa đơn')),
        children: [
          OfflineBanner(
            key: const Key('vault-offline-banner'),
            isOffline: showOffline,
            message: isStaleCache
                ? 'Đang ngoại tuyến — dữ liệu lưu có thể đã cũ'
                : 'Đang ngoại tuyến — hiển thị dữ liệu cục bộ',
          ),
          if (ref.watch(demoModeProvider))
            const Text('Dữ liệu demo • chưa kết nối tài khoản'),
          VaultSegmentedToggle(
            isTrashSelected: false,
            onSelectVault: null,
            onSelectTrash: () => context.push('/bills/trash'),
          ),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: Text(
                'Tất cả hóa đơn',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            Tooltip(
              message: 'Bộ lọc',
              child: FilledButton.icon(
                key: const Key('vault-filter-pill'),
                style: FilledButton.styleFrom(
                  backgroundColor: ExmaColors.pastel,
                  foregroundColor: ExmaColors.pastelInk,
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                ),
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => const BillFilterDialog(),
                ),
                icon: const Icon(Icons.filter_list_rounded, size: 18),
                label: const Text('Bộ lọc'),
              ),
            ),
          ]),
          if (_hasActiveFilter(filter)) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (filter.fromDate != null || filter.toDate != null)
                  Chip(
                    label: Text(
                      'Ngày: ${filter.fromDate ?? '...'} → ${filter.toDate ?? '...'}',
                    ),
                  ),
                if (filter.groupId != null)
                  Chip(
                    label: Text(
                      'Nhóm: ${groups.where((g) => g.id == filter.groupId).map((g) => g.name).firstOrNull ?? filter.groupId}',
                    ),
                  ),
                if (filter.participantId != null)
                  Chip(
                    label: Text(
                      'Người: ${participants.where((p) => p.id == filter.participantId).map((p) => p.name).firstOrNull ?? filter.participantId}',
                    ),
                  ),
                if (filter.paymentStatus != null)
                  Chip(label: Text('TT: ${filter.paymentStatus}')),
                ActionChip(
                  key: const Key('clear-active-vault-filter'),
                  label: const Text('Xóa lọc'),
                  onPressed: () => ref.read(billFilterProvider.notifier).state =
                      const BillFilter(limit: 100),
                ),
              ],
            ),
          ],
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
                if (bills.isEmpty) {
                  return [
                    const Padding(
                        padding: EdgeInsets.all(40),
                        child: Text(
                            'Chưa có hóa đơn. Tạo hóa đơn đầu tiên để bắt đầu.'))
                  ];
                }
                String? day;
                return [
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
                                '${_resolvePayerName(b, participants, session)} ứng • ${scopeLabel(b.scope.jsonValue)}\n${statusLabel(b.status)}'),
                            trailing: Text(_vaultTrailingLabel(b),
                                style: TextStyle(
                                    color: b.status == BillStatus.cancelled
                                        ? ExmaColors.olive
                                        : ExmaColors.pastelInk,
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

  Future<void> _pickFilterDate(TextEditingController target) async {
    final parsed = DateTime.tryParse(target.text.trim());
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: parsed ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
    );
    if (picked == null || !mounted) return;
    final yyyy = picked.year.toString().padLeft(4, '0');
    final mm = picked.month.toString().padLeft(2, '0');
    final dd = picked.day.toString().padLeft(2, '0');
    setState(() {
      target.text = '$yyyy-$mm-$dd';
      error = null;
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
          title: const Text('Bộ lọc hóa đơn'),
          content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
                controller: from,
                decoration: InputDecoration(
                    labelText: 'Từ ngày (YYYY-MM-DD)',
                    suffixIcon: IconButton(
                        key: const Key('pick-filter-from-date'),
                        tooltip: 'Chọn từ ngày',
                        onPressed: () => _pickFilterDate(from),
                        icon: const Icon(Icons.calendar_today_outlined)))),
            const SizedBox(height: 12),
            TextField(
                controller: to,
                decoration: InputDecoration(
                    labelText: 'Đến ngày (YYYY-MM-DD)',
                    suffixIcon: IconButton(
                        key: const Key('pick-filter-to-date'),
                        tooltip: 'Chọn đến ngày',
                        onPressed: () => _pickFilterDate(to),
                        icon: const Icon(Icons.calendar_today_outlined)))),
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
