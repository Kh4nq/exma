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
          icon: const Icon(Icons.person_outline_rounded),
        ),
      ],
      bottom: session.isAuthenticated
          ? null
          : FilledButton.icon(
              onPressed: () => context.push('/bills/new'),
              icon: const Icon(Icons.add_rounded),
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
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Wrap(
            spacing: 8,
            runSpacing: 6,
            children: session.isGuest
                ? [
                    ActionChip(
                      key: const Key('vault-quick-stats'),
                      visualDensity: VisualDensity.compact,
                      avatar: const Icon(
                        Icons.bar_chart_rounded,
                        size: 16,
                        color: ExmaColors.olive,
                      ),
                      label: const Text('Thống kê tháng'),
                      onPressed: () => context.push('/stats'),
                    ),
                    ActionChip(
                      key: const Key('vault-quick-groups'),
                      visualDensity: VisualDensity.compact,
                      avatar: const Icon(
                        Icons.groups_outlined,
                        size: 16,
                        color: ExmaColors.olive,
                      ),
                      label: const Text('Nhóm'),
                      onPressed: () => context.push('/groups'),
                    ),
                    ActionChip(
                      key: const Key('vault-quick-login'),
                      visualDensity: VisualDensity.compact,
                      avatar: const Icon(
                        Icons.login_rounded,
                        size: 16,
                        color: ExmaColors.olive,
                      ),
                      label: const Text('Đăng nhập'),
                      onPressed: () => context.push('/login'),
                    ),
                  ]
                : [
                    ActionChip(
                      key: const Key('vault-quick-groups'),
                      visualDensity: VisualDensity.compact,
                      avatar: const Icon(
                        Icons.groups_outlined,
                        size: 16,
                        color: ExmaColors.olive,
                      ),
                      label: const Text('Nhóm'),
                      onPressed: () => context.push('/groups'),
                    ),
                    ActionChip(
                      key: const Key('vault-quick-debts'),
                      visualDensity: VisualDensity.compact,
                      avatar: const Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 16,
                        color: ExmaColors.olive,
                      ),
                      label: const Text('Công nợ'),
                      onPressed: () => context.push('/debts'),
                    ),
                    ActionChip(
                      key: const Key('vault-quick-stats'),
                      visualDensity: VisualDensity.compact,
                      avatar: const Icon(
                        Icons.bar_chart_rounded,
                        size: 16,
                        color: ExmaColors.olive,
                      ),
                      label: const Text('Thống kê'),
                      onPressed: () => context.push('/stats'),
                    ),
                  ],
          ),
        ),
        VaultSegmentedToggle(
          isTrashSelected: false,
          onSelectVault: null,
          onSelectTrash: () => context.go('/bills/trash'),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Tất cả hóa đơn',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: ExmaColors.pastelInk,
                ),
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
                  minimumSize: const Size(0, 38),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => const BillFilterDialog(),
                ),
                icon: const Icon(Icons.filter_list_rounded, size: 17),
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
          loading: () => [
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
          error: (e, st) => [
            billCard(
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Không tải được hóa đơn'),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => ref.invalidate(billListProvider),
                    child: const Text('Thử lại'),
                  ),
                ],
              ),
            ),
          ],
          data: (envelope) {
            final bills = [...envelope.data]
              ..sort((a, b) => b.purchaseDate.compareTo(a.purchaseDate));
            if (bills.isEmpty) {
              if (_hasActiveFilter(filter)) {
                return [
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: ExmaEmptyState(
                      mascotSize: 68,
                      title: 'Không có hóa đơn khớp bộ lọc hiện tại.',
                      action: OutlinedButton(
                        onPressed: () => ref
                            .read(billFilterProvider.notifier)
                            .state = const BillFilter(limit: 100),
                        child: const Text('Xóa bộ lọc'),
                      ),
                    ),
                  ),
                ];
              }
              return [
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: ExmaEmptyState(
                    mascotSize: 74,
                    title: 'Chưa có hóa đơn. Tạo hóa đơn đầu tiên để bắt đầu.',
                    action: session.isAuthenticated
                        ? FilledButton.icon(
                            onPressed: () => context.push('/bills/new'),
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('Tạo hóa đơn'),
                          )
                        : null,
                  ),
                ),
              ];
            }

            final grouped = <String, List<BillDetail>>{};
            for (final b in bills) {
              grouped.putIfAbsent(b.purchaseDate, () => []).add(b);
            }

            return [
              for (final entry in grouped.entries) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 16, bottom: 4),
                  child: Text(
                    formatDateVi(entry.key),
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.45,
                      color: ExmaColors.olive,
                    ),
                  ),
                ),
                ExmaAccentGroupCard(
                  children: [
                    for (final b in entry.value)
                      InkWell(
                        onTap: () => context.push('/bills/${b.id}'),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          child: Row(
                            children: [
                              ExmaAvatar(
                                _resolvePayerName(b, participants, session),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      b.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w700,
                                        color: ExmaColors.pastelInk,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${_resolvePayerName(b, participants, session)} ứng · ${scopeLabel(b.scope.jsonValue)}\n${b.status == BillStatus.confirmed ? '${statusLabel(b.status)} · ${paymentStatusLabel(b.paymentStatus)}' : statusLabel(b.status)}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: ExmaColors.mutedInk,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              ConstrainedBox(
                                constraints:
                                    const BoxConstraints(maxWidth: 124),
                                child: Text(
                                  _vaultTrailingLabel(b),
                                  textAlign: TextAlign.end,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: b.status == BillStatus.cancelled
                                        ? ExmaColors.dangerInk
                                        : ExmaColors.olive,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: exmaTabularFigures,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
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
    final minDate = DateTime(2000);
    final maxDate = DateTime(2100, 12, 31);
    final rawInitial = DateTime.tryParse(target.text.trim()) ?? DateTime.now();
    final initialDate = rawInitial.isBefore(minDate)
        ? minDate
        : (rawInitial.isAfter(maxDate) ? maxDate : rawInitial);
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: minDate,
      lastDate: maxDate,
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
    final isGuest = ref.watch(billSessionProvider).isGuest;
    final groups = ref.watch(billGroupsProvider);
    final participants = ref.watch(billParticipantsProvider);
    final safeGroup =
        !isGuest && groups.any((g) => g.id == group) ? group : null;
    final safePerson = participants.any((p) => p.id == person) ? person : null;

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      titlePadding: const EdgeInsets.fromLTRB(22, 18, 14, 4),
      title: Row(
        children: [
          const Expanded(
            child: Text(
              'Bộ lọc hóa đơn',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
            ),
          ),
          IconButton(
            tooltip: 'Đóng',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close_rounded, size: 20),
          ),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExmaFieldCard(
                child: TextField(
                  controller: from,
                  onChanged: (_) => setState(() => error = null),
                  decoration: exmaEmbeddedDecoration(
                    labelText: 'Từ ngày',
                    hintText: '2026-11-01',
                    helperText: RegExp(r'^\d{4}-\d{2}-\d{2}$')
                            .hasMatch(from.text.trim())
                        ? formatDateVi(from.text.trim())
                        : null,
                    suffixIcon: IconButton(
                      key: const Key('pick-filter-from-date'),
                      tooltip: 'Chọn từ ngày',
                      onPressed: () => _pickFilterDate(from),
                      icon: const Icon(
                        Icons.calendar_today_outlined,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ),
              ExmaFieldCard(
                child: TextField(
                  controller: to,
                  onChanged: (_) => setState(() => error = null),
                  decoration: exmaEmbeddedDecoration(
                    labelText: 'Đến ngày',
                    hintText: '2026-11-30',
                    helperText:
                        RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(to.text.trim())
                            ? formatDateVi(to.text.trim())
                            : null,
                    suffixIcon: IconButton(
                      key: const Key('pick-filter-to-date'),
                      tooltip: 'Chọn đến ngày',
                      onPressed: () => _pickFilterDate(to),
                      icon: const Icon(
                        Icons.calendar_today_outlined,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ),
              if (!isGuest)
                ExmaFieldCard(
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('filter-group-${groups.length}-$safeGroup'),
                    initialValue: safeGroup ?? '',
                    isExpanded: true,
                    decoration: exmaEmbeddedDecoration(labelText: 'Nhóm'),
                    items: [
                      const DropdownMenuItem(
                        value: '',
                        child: Text('Tất cả nhóm'),
                      ),
                      for (final g in groups)
                        DropdownMenuItem(
                          value: g.id,
                          child: Text(
                            g.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (v) =>
                        setState(() => group = v == '' ? null : v),
                  ),
                ),
              ExmaFieldCard(
                child: DropdownButtonFormField<String>(
                  key: ValueKey(
                    'filter-person-${participants.length}-$safePerson',
                  ),
                  initialValue: safePerson ?? '',
                  isExpanded: true,
                  decoration: exmaEmbeddedDecoration(labelText: 'Người hưởng'),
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
                  onChanged: (v) =>
                      setState(() => person = v == '' ? null : v),
                ),
              ),
              if (!isGuest)
                ExmaFieldCard(
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('filter-payment-$payment'),
                    initialValue: payment ?? '',
                    isExpanded: true,
                    decoration: exmaEmbeddedDecoration(labelText: 'Thanh toán'),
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
                    onChanged: (v) =>
                        setState(() => payment = v == '' ? null : v),
                  ),
                ),
              if (error != null) ...[
                const SizedBox(height: 8),
                Text(
                  error!,
                  style: const TextStyle(color: ExmaColors.dangerInk),
                ),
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
            final fromText = from.text.trim();
            final toText = to.text.trim();
            bool valid(String s) =>
                s.isEmpty ||
                (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(s) &&
                    DateTime.tryParse(s)?.toIso8601String().substring(0, 10) ==
                        s);
            if (!valid(fromText) ||
                !valid(toText) ||
                (fromText.isNotEmpty &&
                    toText.isNotEmpty &&
                    fromText.compareTo(toText) > 0)) {
              setState(() => error = 'Kiểm tra khoảng ngày');
              return;
            }
            ref.read(billFilterProvider.notifier).state = BillFilter(
              fromDate: fromText.isEmpty ? null : fromText,
              toDate: toText.isEmpty ? null : toText,
              groupId: isGuest ? null : safeGroup,
              participantId: safePerson,
              paymentStatus: isGuest ? null : payment,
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
