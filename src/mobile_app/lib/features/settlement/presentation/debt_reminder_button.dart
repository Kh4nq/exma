import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_error.dart';
import '../../../core/session/session_state.dart' show tokenStoreProvider;
import '../../bills/application/bill_providers.dart';
import '../application/quick_pair_providers.dart';

class DebtReminderButton extends ConsumerStatefulWidget {
  const DebtReminderButton(
      {super.key,
      required this.owner,
      required this.peer,
      required this.name,
      this.transferId,
      this.confirmation = false});
  final String owner, peer, name;
  final String? transferId;
  final bool confirmation;
  @override
  ConsumerState<DebtReminderButton> createState() => _DebtReminderButtonState();
}

class _DebtReminderButtonState extends ConsumerState<DebtReminderButton> {
  bool busy = false;
  Future<void> send() async {
    if (busy) return;
    final owner = widget.owner;
    final epoch = ref.read(tokenStoreProvider).sessionEpoch;
    final target = widget.peer;
    final transfer = widget.transferId;
    bool current() =>
        mounted &&
        widget.owner == owner &&
        widget.peer == target &&
        widget.transferId == transfer &&
        ref.read(tokenStoreProvider).sessionEpoch == epoch &&
        canSendFor(ref, owner);
    setState(() => busy = true);
    try {
      final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
                  title: Text('Gửi lời nhắc cho ${widget.name}?'),
                  content: Text(widget.confirmation
                      ? 'Nhắc xác nhận đã nhận tiền. Mỗi người chỉ nhận một lời nhắc trong 24 giờ.'
                      : 'Nhắc thanh toán khoản nợ. Mỗi người chỉ nhận một lời nhắc trong 24 giờ.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Hủy')),
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Gửi lời nhắc'))
                  ]));
      if (ok != true || !current()) return;
      final wait = await ref
          .read(quickPairRepositoryProvider)
          .remind(target, transferId: transfer);
      if (!current()) return;
      final message = wait == null
          ? 'Đã gửi lời nhắc.'
          : wait == Duration.zero
              ? 'Đang gửi lời nhắc.'
              : 'Bạn có thể nhắc lại sau ${(wait.inMilliseconds / 60000).ceil()} phút.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (e) {
      if (current()) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(e is ApiError
                ? e.message
                : 'Chưa xác nhận được việc gửi lời nhắc.')));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(billSessionProvider);
    if (!canSendFor(ref, widget.owner) || widget.peer == widget.owner)
      return const SizedBox.shrink();
    return TextButton.icon(
        onPressed: busy ? null : send,
        icon: const Icon(Icons.notifications_outlined),
        label: Text(widget.confirmation ? 'Nhắc xác nhận' : 'Nhắc trả tiền'));
  }
}
