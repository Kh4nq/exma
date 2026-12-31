import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/network/api_error.dart';
import '../../../core/session/session_state.dart' show tokenStoreProvider;
import '../../../shared/vnd_format.dart';
import '../../bills/application/bill_providers.dart';
import '../../home/application/home_providers.dart';
import '../../home/domain/pair_debt.dart';
import '../application/quick_pair_providers.dart';

/// Transfer ID on success, empty on reconciliation, null on cancellation.
Future<String?> showQuickPairSheet(BuildContext context,
    {required String owner, required PairDebt pair}) {
  final epoch = ProviderScope.containerOf(context, listen: false)
      .read(tokenStoreProvider)
      .sessionEpoch;
  return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,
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
  bool uncertain = false;
  final requestKey = const Uuid().v4();
  late final amount =
      TextEditingController(text: widget.pair.available.abs().toString());
  final note = TextEditingController();
  @override
  void dispose() {
    amount.dispose();
    note.dispose();
    super.dispose();
  }

  int? get validAmount {
    final value = parseVndInput(amount.text);
    if (value == null ||
        value <= 0 ||
        value > widget.pair.available.abs() ||
        value > 1000000000000) return null;
    return value;
  }

  bool get allowed =>
      ref.read(tokenStoreProvider).sessionEpoch == widget.epoch &&
      canSendFor(ref, widget.owner);

  Future<void> submit() async {
    final value = validAmount;
    if (busy || value == null) return;
    if (!allowed) {
      Navigator.pop(context, '');
      return;
    }
    setState(() => busy = true);
    final pair = widget.pair;
    var id = '';
    var message = 'Số dư đã thay đổi. Hãy kiểm tra lại sổ nợ.';
    bool posted = false;
    try {
      final fresh = await ref
          .read(remoteCounterpartyDebtRepositoryProvider)
          .pair(pair.userId);
      if (!mounted) return;
      if (fresh.isFromStaleCache) {
        message = 'Dữ liệu đã cũ. Hãy kết nối lại trước khi giao dịch.';
      } else if (allowed && fresh.data.available == pair.available) {
        posted = true;
        final batch = await ref.read(quickPairRepositoryProvider).issue(
            peer: pair.userId,
            amount: value,
            expectedAvailableNetVnd: pair.available,
            note: note.text,
            key: requestKey);
        id = batch.transfers.single.id;
      }
    } catch (e) {
      if (!mounted) return;
      if (!allowed) {
        Navigator.pop(context, '');
        return;
      }
      if (posted &&
          (e is NetworkUncertainException ||
              e is ApiError &&
                  (e.code == 'IDEMPOTENCY_IN_PROGRESS' ||
                      e.code == 'NETWORK_ERROR' ||
                      (e.statusCode ?? 0) >= 500))) {
        setState(() {
          busy = false;
          uncertain = true;
        });
        return;
      }
      if (e is ApiError && (e.statusCode == 409 || e.statusCode == 422)) {
        message = e.code == 'PAIR_BALANCE_CHANGED'
            ? 'Số dư đã thay đổi. Hãy kiểm tra lại người trả và số tiền.'
            : 'Khoản nợ đã thay đổi hoặc không còn khả dụng. Kiểm tra lại trước khi tạo yêu cầu mới.';
        try {
          await ref
              .read(remoteCounterpartyDebtRepositoryProvider)
              .pair(pair.userId);
        } catch (_) {}
      } else {
        message =
            'Chưa xác nhận được kết quả. Kiểm tra giao dịch đang chờ trước khi thử lại.';
      }
    }
    if (!mounted) return;
    final active = allowed;
    if (active) {
      if (id.isEmpty)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      refreshSettlementViews(ref);
    }
    Navigator.pop(context, active ? id : '');
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(billSessionProvider);
    final pair = widget.pair;
    final valid = allowed;
    final limit = pair.available.abs();
    final value = validAmount;
    return PopScope(
        canPop: !busy,
        child: SafeArea(
            child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                    24, 20, 24, 16 + MediaQuery.viewInsetsOf(context).bottom),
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
                        const SizedBox(height: 8),
                        Text('Khả dụng: ${formatVnd(limit)}'),
                        const SizedBox(height: 12),
                        TextField(
                            key: const Key('quick-amount'),
                            controller: amount,
                            keyboardType: TextInputType.number,
                            readOnly: busy || uncertain,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                                labelText: 'Số tiền (VND)',
                                errorText: value == null
                                    ? 'Nhập từ 1 đến ${formatVnd(limit)}'
                                    : null,
                                suffixIcon: TextButton(
                                    onPressed: busy || uncertain
                                        ? null
                                        : () => setState(() =>
                                            amount.text = limit.toString()),
                                    child: const Text('Toàn bộ')))),
                        TextField(
                            key: const Key('quick-note'),
                            controller: note,
                            maxLength: 300,
                            readOnly: busy || uncertain,
                            decoration: const InputDecoration(
                                labelText: 'Ghi chú (tùy chọn)')),
                        if (value != null)
                          Text(
                              'Tạo yêu cầu ${formatVnd(value)}. Số nợ chỉ giảm khi bên nhận xác nhận.'),
                        if (uncertain)
                          const Text(
                              'Chưa rõ kết quả. Gửi lại cùng yêu cầu hoặc đóng để kiểm tra các giao dịch đang chờ.'),
                      ] else
                        const Text(
                            'Phiên hoặc kết nối đã thay đổi. Hãy tải lại sổ nợ.'),
                      const SizedBox(height: 16),
                      FilledButton(
                          onPressed:
                              valid && !busy && value != null ? submit : null,
                          child: Text(busy
                              ? 'Đang kiểm tra…'
                              : uncertain
                                  ? 'Gửi lại yêu cầu'
                                  : 'Tạo yêu cầu')),
                      TextButton(
                          onPressed: busy
                              ? null
                              : () {
                                  if (uncertain && allowed)
                                    refreshSettlementViews(ref);
                                  Navigator.pop(context, uncertain ? '' : null);
                                },
                          child: const Text('Đóng'))
                    ]))));
  }
}
