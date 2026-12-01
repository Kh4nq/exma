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
  final selfId = effectiveSessionUserId(session);
  if (selfId == bill.payerId &&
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

String _paymentFilterChipLabel(String code) => switch (code) {
      'UNPAID' => 'Chưa thanh toán',
      'IN_PROGRESS' => 'Đang thanh toán',
      'PAID' => 'Đã thanh toán',
      _ => code,
    };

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
      onRefresh: () async {
        ref.invalidate(billListProvider);
        ref.invalidate(unfilteredBillListProvider);
        try {
          await ref.read(billListProvider.future);
        } catch (_) {}
      },
      actions: [
        IconButton(
          key: const Key('vault-search-action'),
          tooltip: 'Tìm kiếm',
          onPressed: () => context.push('/search'),
          icon: const Icon(Icons.search_rounded),
        ),
        if (!session.isGuest)
          IconButton(
            key: const Key('vault-notifications-action'),
            tooltip: 'Thông báo',
            onPressed: () => context.push('/notifications'),
            icon: unreadCount > 0
                ? Badge.count(
                    count: unreadCount,
                    child: const Icon(Icons.notifications_outlined),
                  )
                : const Icon(Icons.notifications_outlined),
          ),
        IconButton(
          key: const Key('vault-profile-action'),
          tooltip: session.isGuest ? 'Đăng nhập' : 'Hồ sơ',
          onPressed: () => session.isGuest
              ? context.push('/login')
              : context.push('/profile'),
          icon: const Icon(Icons.person_outline),
        ),
      ],
      bottom: FilledButton.icon(
        onPressed: () => context.push('/bills/new'),
        icon: const Icon(Icons.add),
        label: const Text('Tạo hóa đơn'),
      ),
      children: [
        OfflineBanner(
          key: const Key('vault-offline-banner'),
          isOffline: showOffline,
          message: isStaleCache
              ? 'Đang ngoại tuyến — dữ liệu lưu có thể đã cũ'
              : 'Đang ngoại tuyến — hiển thị dữ liệu cục bộ',
        ),
        if (ref.watch(demoModeProvider))
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text('Dữ liệu demo • chưa kết nối tài khoản'),
          ),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: session.isGuest
                ? [
                    ActionChip(
                      key: const Key('vault-quick-stats'),
                      avatar: const Icon(Icons.bar_chart_rounded, size: 18),
                      label: const Text('Thống kê tháng'),
                      onPressed: () => context.push('/stats'),
                    ),
                    ActionChip(
                      key: const Key('vault-quick-groups'),
                      avatar: const Icon(Icons.groups_outlined, size: 18),
                      label: const Text('Nhóm'),
                      onPressed: () => context.push('/groups'),
                    ),
                    ActionChip(
                      key: const Key('vault-quick-login'),
                      avatar: const Icon(Icons.login_rounded, size: 18),
                      label: const Text('Đăng nhập'),
                      onPressed: () => context.push('/login'),
                    ),
                  ]
                : [
                    ActionChip(
                      key: const Key('vault-quick-groups'),
                      avatar: const Icon(Icons.groups_outlined, size: 18),
                      label: const Text('Nhóm'),
                      onPressed: () => context.push('/groups'),
                    ),
                    ActionChip(
                      key: const Key('vault-quick-debts'),
                      avatar: const Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 18,
                      ),
                      label: const Text('Công nợ'),
                      onPressed: () => context.push('/debts'),
                    ),
                    ActionChip(
                      key: const Key('vault-quick-stats'),
                      avatar: const Icon(Icons.bar_chart_rounded, size: 18),
                      label: const Text('Thống kê'),
                      onPressed: () => context.push('/stats'),
                    ),
                  ],
          ),
        ),
        VaultSegmentedToggle(
          isTrashSelected: false,
          onSelectVault: null,
          onSelectTrash: () => context.push('/bills/trash'),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Text(
                'Tất cả hóa đơn',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 8),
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
          ],
        ),
        if (_hasActiveFilter(filter)) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (filter.fromDate != null || filter.toDate != null)
                Chip(
                  label: Text(
                    'Ngày: ${filter.fromDate != null ? formatDateVi(filter.fromDate!) : '...'} → ${filter.toDate != null ? formatDateVi(filter.toDate!) : '...'}',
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
                Chip(
                  label: Text(
                    'TT: ${_paymentFilterChipLabel(filter.paymentStatus!)}',
                  ),
                ),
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
              child: const Text('Thử lại'),
            ),
          ],
          data: (envelope) {
            final bills = [...envelope.data]
              ..sort((a, b) => b.purchaseDate.compareTo(a.purchaseDate));
            if (bills.isEmpty) {
              if (_hasActiveFilter(filter)) {
                return [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 32,
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'Không có hóa đơn khớp bộ lọc hiện tại.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: () =>
                              ref.read(billFilterProvider.notifier).state =
                                  const BillFilter(limit: 100),
                          child: const Text('Xóa bộ lọc'),
                        ),
                      ],
                    ),
                  ),
                ];
              }
              return [
                const Padding(
                  padding: EdgeInsets.all(40),
                  child: Text(
                    'Chưa có hóa đơn. Tạo hóa đơn đầu tiên để bắt đầu.',
                  ),
                ),
              ];
            }
            String? day;
            return [
              for (final b in bills) ...[
                if (day != b.purchaseDate)
                  Padding(
                    padding: const EdgeInsets.only(top: 22, bottom: 6),
                    child: Text(
                      formatDateVi(day = b.purchaseDate),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    onTap: () => context.push('/bills/${b.id}'),
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFECF2C4),
                      child: Icon(Icons.receipt_long_outlined),
                    ),
                    title: Text(
                      b.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      '${_resolvePayerName(b, participants, session)} ứng • ${scopeLabel(b.scope.jsonValue)}\n${statusLabel(b.status)}',
                    ),
                    trailing: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 124),
                      child: Text(
                        _vaultTrailingLabel(b),
                        textAlign: TextAlign.end,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: b.status == BillStatus.cancelled
                              ? ExmaColors.olive
                              : ExmaColors.pastelInk,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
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
  Widget build(BuildContext context) {
    final groups = ref.watch(billGroupsProvider);
    final participants = ref.watch(billParticipantsProvider);
    final safeGroup = groups.any((g) => g.id == group) ? group : null;
    final safePerson = participants.any((p) => p.id == person) ? person : null;

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      title: const Text('Bộ lọc hóa đơn'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: from,
                decoration: InputDecoration(
                  labelText: 'Từ ngày (YYYY-MM-DD)',
                  suffixIcon: IconButton(
                    key: const Key('pick-filter-from-date'),
                    tooltip: 'Chọn từ ngày',
                    onPressed: () => _pickFilterDate(from),
                    icon: const Icon(Icons.calendar_today_outlined),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: to,
                decoration: InputDecoration(
                  labelText: 'Đến ngày (YYYY-MM-DD)',
                  suffixIcon: IconButton(
                    key: const Key('pick-filter-to-date'),
                    tooltip: 'Chọn đến ngày',
                    onPressed: () => _pickFilterDate(to),
                    icon: const Icon(Icons.calendar_today_outlined),
                  ),
                ),
              ),
              DropdownButtonFormField<String>(
                key: ValueKey('filter-group-${groups.length}-$safeGroup'),
                initialValue: safeGroup,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Nhóm'),
                items: [
                  const DropdownMenuItem(value: '', child: Text('Tất cả nhóm')),
                  for (final g in groups)
                    DropdownMenuItem(
                      value: g.id,
                      child: Text(
                        g.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (v) => setState(() => group = v == '' ? null : v),
              ),
              DropdownButtonFormField<String>(
                key: ValueKey(
                  'filter-person-${participants.length}-$safePerson',
                ),
                initialValue: safePerson,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Người hưởng'),
                items: [
                  const DropdownMenuItem(
                    value: '',
                    child: Text('Tất cả mọi người'),
                  ),
                  for (final p in participants)
                    DropdownMenuItem(
                      value: p.id,
                      child: Text(
                        p.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (v) => setState(() => person = v == '' ? null : v),
              ),
              DropdownButtonFormField<String>(
                initialValue: payment,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Thanh toán'),
                items: const [
                  DropdownMenuItem(
                    value: '',
                    child: Text('Tất cả trạng thái'),
                  ),
                  DropdownMenuItem(
                    value: 'UNPAID',
                    child: Text('Chưa thanh toán'),
                  ),
                  DropdownMenuItem(
                    value: 'IN_PROGRESS',
                    child: Text('Đang thanh toán'),
                  ),
                  DropdownMenuItem(
                    value: 'PAID',
                    child: Text('Đã thanh toán'),
                  ),
                ],
                onChanged: (v) => setState(() => payment = v == '' ? null : v),
              ),
              if (error != null) ...[
                const SizedBox(height: 8),
                Text(error!, style: const TextStyle(color: Colors.red)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            ref.read(billFilterProvider.notifier).state =
                const BillFilter(limit: 100);
            Navigator.pop(context);
          },
          child: const Text('Xóa bộ lọc'),
        ),
        FilledButton(
          onPressed: () {
            bool valid(String s) =>
                s.isEmpty ||
                (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(s) &&
                    DateTime.tryParse(s)?.toIso8601String().substring(0, 10) ==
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
              limit: 100,
            );
            Navigator.pop(context);
          },
          child: const Text('Áp dụng'),
        ),
      ],
    );
  }
}
