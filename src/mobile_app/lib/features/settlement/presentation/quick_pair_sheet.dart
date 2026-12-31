import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/network/network_providers.dart';
import '../../../core/session/session_state.dart' show tokenStoreProvider;
import '../../../shared/vnd_format.dart';
import '../../bills/application/bill_providers.dart';
import '../../home/application/home_providers.dart';
import '../../home/domain/pair_debt.dart';
import '../application/settlement_providers.dart';
import '../domain/settlement_models.dart';

/// Returns a transfer ID, an empty string for a required refresh, or null on cancel.
Future<String?> showQuickPairSheet(BuildContext context,
    {required String owner, required PairDebt pair}) {
  final epoch = ProviderScope.containerOf(context, listen: false)
      .read(tokenStoreProvider)
      .sessionEpoch;
  return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _QuickPairSheet(owner: owner, pair: pair, epoch: epoch));
}

class _QuickPairSheet extends ConsumerStatefulWidget {
  const _QuickPairSheet(
      {required this.owner, required this.pair, required this.epoch});
  final int epoch;
  final String owner;
  final PairDebt pair;
  @override
  ConsumerState<_QuickPairSheet> createState() => _QuickPairSheetState();
}

class _QuickPairSheetState extends ConsumerState<_QuickPairSheet> {
  bool busy = false;
  final key = const Uuid().v4();
  bool get allowed {
    final s = ref.read(billSessionProvider);
    return ref.read(tokenStoreProvider).sessionEpoch == widget.epoch &&
        s.isAuthenticated &&
        !s.isOffline &&
        !s.sessionExpired &&
        s.userId == widget.owner &&
        !ref.read(demoModeProvider);
  }

  Future<void> submit() async {
    if (busy || !allowed) return;
    setState(() => busy = true);
    final pair = widget.pair;
    var id = '';
    var message = 'Số dư đã thay đổi. Hãy kiểm tra lại sổ nợ.';
    try {
      final fresh = await ref
          .read(remoteCounterpartyDebtRepositoryProvider)
          .pair(pair.userId);
      if (!mounted) return;
      if (allowed &&
          !fresh.isFromStaleCache &&
          fresh.data.available == pair.available) {
        final response =
            await ref.read(apiClientProvider).post('/settlements/quick-pair',
                body: {
                  'counterparty_id': pair.userId,
                  'amount_vnd': pair.available.abs(),
                },
                idempotencyKey: key);
        final batch = SettlementBatchDto.fromJson(response.data);
        id = batch.transfers.single.id;
      }
    } catch (_) {
      message =
          'Chưa xác nhận được kết quả. Kiểm tra giao dịch đang chờ trước khi thử lại.';
    }
    if (!mounted) return;
    if (allowed) {
      ref.invalidate(myPersonalDebtsProvider);
      ref.invalidate(debtsSummaryProvider);
      ref.invalidate(debtCounterpartiesProvider);
      ref.invalidate(billDetailProvider);
      if (id.isEmpty)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
    }
    Navigator.pop(context, allowed ? id : '');
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(billSessionProvider);
    final pair = widget.pair;
    final valid = session.userId == widget.owner && allowed;
    return PopScope(
        canPop: !busy,
        child: SafeArea(
            child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (valid) ...[
                        Text(
                            pair.available < 0
                                ? 'Bạn trả cho ${pair.name}'
                                : '${pair.name} trả cho bạn',
                            style: Theme.of(context).textTheme.titleLarge),
                        Text(formatVnd(pair.available.abs()),
                            style: Theme.of(context).textTheme.headlineMedium),
                        const Text(
                            'Tạo yêu cầu chuyển tiền. Số nợ chỉ giảm khi bên nhận xác nhận.'),
                      ] else
                        const Text(
                            'Phiên hoặc kết nối đã thay đổi. Hãy tải lại sổ nợ.'),
                      const SizedBox(height: 16),
                      FilledButton(
                          onPressed: valid && !busy ? submit : null,
                          child: Text(busy ? 'Đang kiểm tra…' : 'Tạo yêu cầu')),
                      TextButton(
                          onPressed: busy ? null : () => Navigator.pop(context),
                          child: const Text('Đóng'))
                    ]))));
  }
}
