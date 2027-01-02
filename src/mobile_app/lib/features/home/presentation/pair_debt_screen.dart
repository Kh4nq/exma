import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/api_error.dart';
import '../../../shared/vnd_format.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/presentation/bill_widgets.dart' show formatDateVi;
import '../../settlement/presentation/quick_pair_sheet.dart';
import '../../settlement/presentation/debt_reminder_button.dart';
import '../application/home_providers.dart';
import '../domain/pair_debt.dart';

class PairDebtScreen extends ConsumerWidget {
  const PairDebtScreen(
      {super.key, required this.counterpartyId, this.counterpartyName});
  final String counterpartyId;
  final String? counterpartyName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = pairDebtProvider(counterpartyId);
    final state = ref.watch(provider);
    final session = ref.watch(billSessionProvider);
    final env = state.asData?.value;
    final error = state.error;
    final denied = error is ApiError &&
        (error.statusCode == 403 || error.statusCode == 404);
    return Scaffold(
        key: const Key('pair-debt-screen'),
        appBar: AppBar(
            title: Text(env?.data.name ?? counterpartyName ?? 'Sổ nợ cá nhân',
                overflow: TextOverflow.ellipsis),
            actions: [
              IconButton(
                  tooltip: 'Tải lại',
                  onPressed:
                      state.isLoading ? null : () => ref.invalidate(provider),
                  icon: const Icon(Icons.refresh))
            ]),
        body: SafeArea(
            child: state.isLoading
                ? const Center(child: CircularProgressIndicator())
                : env == null || !session.isAuthenticated
                    ? Center(
                        child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                      denied
                                          ? 'Sổ nợ không tồn tại hoặc bạn không còn quyền xem.'
                                          : 'Chưa tải được sổ nợ. Hãy kiểm tra kết nối.',
                                      textAlign: TextAlign.center),
                                  TextButton(
                                      onPressed: () => ref.invalidate(provider),
                                      child: const Text('Thử lại'))
                                ])))
                    : _Ledger(
                        key: ObjectKey(env),
                        page: env.data,
                        offline: env.isFromStaleCache ||
                            session.isOffline ||
                            session.sessionExpired,
                        owner: session.userId!)));
  }
}

String _direction(int value) => value < 0
    ? 'Bạn cần trả'
    : value > 0
        ? 'Bạn cần nhận'
        : 'Đã cân bằng';

class _Ledger extends ConsumerStatefulWidget {
  const _Ledger(
      {super.key,
      required this.page,
      required this.offline,
      required this.owner});
  final PairDebt page;
  final bool offline;
  final String owner;
  @override
  ConsumerState<_Ledger> createState() => _LedgerState();
}

class _LedgerState extends ConsumerState<_Ledger> {
  late final bills = [...widget.page.bills];
  late bool more = widget.page.hasMore;
  bool loading = false;
  bool failed = false;
  PairDebt get page => widget.page;
  bool get current =>
      mounted && ref.read(billSessionProvider).userId == widget.owner;
  void refresh() {
    if (!current) return;
    ref.invalidate(pairDebtProvider(page.userId));
    ref.invalidate(debtCounterpartiesProvider);
  }

  Future<void> open(String path) async {
    await context.push(path);
    refresh();
  }

  Future<void> loadMore() async {
    if (loading || widget.offline) return;
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      final next = (await ref
              .read(remoteCounterpartyDebtRepositoryProvider)
              .pair(page.userId, offset: bills.length))
          .data;
      if (!current) return;
      final ids = bills.map((b) => b.id).toSet();
      if (next.total != page.total ||
          next.net != page.net ||
          next.available != page.available ||
          next.bills.any((b) => !ids.add(b.id))) {
        refresh();
        return;
      }
      setState(() {
        bills.addAll(next.bills);
        more = next.hasMore;
      });
    } catch (e) {
      if (!current) return;
      if (e is ApiError && (e.statusCode == 403 || e.statusCode == 404)) {
        refresh();
        return;
      }
      setState(() => failed = true);
    } finally {
      if (current) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final available = page.available;
    final sending = available < 0;
    final transfers = page.transfers;
    return ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          if (widget.offline)
            const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.cloud_off),
                title: Text('Ngoại tuyến • Dữ liệu có thể đã cũ'),
                subtitle: Text('Kết nối lại và tải lại trước khi giao dịch.')),
          Card(
              margin: EdgeInsets.zero,
              color: colors.primaryContainer,
              child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_direction(page.net),
                            style: theme.textTheme.titleMedium),
                        Text(formatVnd(page.net.abs()),
                            style: theme.textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colors.onPrimaryContainer)),
                        const Divider(height: 24),
                        Text(available == 0
                            ? 'Khả dụng: 0 đ'
                            : 'Có thể ${sending ? "trả" : "thu"}: ${formatVnd(available.abs())}'),
                      ]))),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 4, children: [
            FilledButton.icon(
                onPressed: () => open(Uri(path: '/bills/new', queryParameters: {
                      'scope': 'DIRECT',
                      'participantId': page.userId,
                      'participantName': page.name
                    }).toString()),
                icon: const Icon(Icons.add),
                label: const Text('Ghi khoản mới')),
            if (page.net > 0 && !widget.offline)
              DebtReminderButton(
                  owner: widget.owner, peer: page.userId, name: page.name),
            if (available != 0)
              OutlinedButton(
                  onPressed: widget.offline
                      ? null
                      : () async {
                          final result = await showQuickPairSheet(context,
                              owner: widget.owner, pair: page);
                          if (!current || result == null) return;
                          if (result.isEmpty) {
                            refresh();
                            return;
                          }
                          await open(
                              '/transfers/${Uri.encodeComponent(result)}');
                        },
                  child: Text(sending ? 'Trả nhanh' : 'Thu nhanh'))
          ]),
          if (transfers.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('Đang chờ (${transfers.length})',
                style: theme.textTheme.titleMedium),
            for (final t in transfers)
              ListTile(
                  key: Key('transfer-${t.id}'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                      '${t.fromUserId == widget.owner ? "Bạn trả" : "Bạn nhận"} ${formatVnd(t.amountVnd)}'),
                  subtitle: Text(switch (t.status) {
                    'PENDING_CONFIRMATION' => 'Chờ xác nhận',
                    'DISPUTED' => 'Đang đối soát',
                    _ => 'Chưa báo chuyển'
                  }),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: widget.offline
                      ? null
                      : () => open('/transfers/${Uri.encodeComponent(t.id)}'))
          ],
          const SizedBox(height: 16),
          Text('Lịch sử hóa đơn (${page.total})',
              style: theme.textTheme.titleMedium),
          if (bills.isEmpty) const Text('Chưa có hóa đơn chung.'),
          for (final b in bills)
            ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(b.title),
                subtitle: Text([
                  '${formatDateVi(b.date)} • ${_direction(b.remaining)}${b.remaining == 0 ? "" : " ${formatVnd(b.remaining.abs())}"}',
                  if (b.reserved > 0) 'Đang chờ: ${formatVnd(b.reserved)}'
                ].join('\n')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => open('/bills/${Uri.encodeComponent(b.id)}')),
          if (more)
            widget.offline
                ? const Text('Kết nối mạng để xem thêm hóa đơn.')
                : TextButton(
                    onPressed: loading ? null : loadMore,
                    child: Text(loading
                        ? 'Đang tải…'
                        : failed
                            ? 'Thử tải thêm'
                            : 'Xem thêm'))
        ]);
  }
}
