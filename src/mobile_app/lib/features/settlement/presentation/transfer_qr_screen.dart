import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../application/settlement_providers.dart';
import 'qr_export.dart';

class TransferQrScreen extends ConsumerStatefulWidget {
  final String transferId;
  const TransferQrScreen({super.key, required this.transferId});
  @override
  ConsumerState<TransferQrScreen> createState() => _TransferQrScreenState();
}

class _TransferQrScreenState extends ConsumerState<TransferQrScreen> {
  bool busy = false;
  List<int>? _source;
  late Uint8List _image;

  // Keep the same decoded image while the save/share buttons change state.
  Uint8List imageBytes(List<int> bytes) {
    if (!identical(bytes, _source)) {
      _source = bytes;
      _image = Uint8List.fromList(bytes);
    }
    return _image;
  }

  void notify(String message) {
    if (mounted)
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> export(List<int> bytes, {required bool share}) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final exporter = ref.read(qrExportProvider);
      final data = Uint8List.fromList(bytes);
      if (share) {
        await exporter.share(data);
      } else {
        final saved = await exporter.save(data);
        notify(saved ? 'Đã lưu mã QR.' : 'Đã hủy lưu mã QR.');
      }
    } catch (_) {
      notify(share
          ? 'Không thể chia sẻ mã QR trên thiết bị này.'
          : 'Không thể lưu mã QR. Hãy kiểm tra quyền lưu tệp.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget line(String label, String? value, String key, {String? copy}) {
    final text = value?.trim() ?? '';
    return ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(label),
        subtitle: Text(text.isEmpty ? 'Chưa cập nhật' : text),
        trailing: IconButton(
            key: Key(key),
            tooltip: 'Sao chép $label',
            icon: const Icon(Icons.copy_rounded),
            onPressed: text.isEmpty
                ? null
                : () async {
                    try {
                      await Clipboard.setData(
                          ClipboardData(text: copy ?? text));
                      notify('Đã sao chép $label');
                    } catch (_) {
                      notify('Không thể sao chép.');
                    }
                  }));
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(billSessionProvider);
    final detailAsync = ref.watch(transferDetailProvider(widget.transferId));
    if (detailAsync.isLoading)
      return const BillPage(
          title: 'Mã QR',
          children: [Center(child: CircularProgressIndicator())]);
    final env = detailAsync.asData?.value;
    final t = env?.data;
    if (t == null ||
        t.id != widget.transferId ||
        t.toUserId != t.recipientId ||
        !session.isAuthenticated ||
        session.sessionExpired ||
        session.isOffline ||
        env!.isFromStaleCache ||
        (session.userId != t.fromUserId && session.userId != t.toUserId)) {
      return const BillPage(title: 'Mã QR', children: [
        Text(
            'Không thể xác minh quyền xem mã QR. Hãy kiểm tra kết nối và quyền truy cập.')
      ]);
    }
    final qr = ref.watch(transferRecipientQrProvider(widget.transferId));
    final memo = 'ExMa ${t.fromDisplayName} chuyen ${t.recipientName}';
    final account = t.accountNumber?.replaceAll(RegExp(r'\s+'), '') ?? '';
    final canLaunch = session.userId == t.fromUserId && canOpenVietQr(t);
    return BillPage(
        title: 'Mã QR của ${t.recipientName}',
        bottom: canLaunch
            ? FilledButton(
                key: const Key('qr-open-bank-app'),
                onPressed: () async {
                  final uri = buildVietQrQuickLinkUri(
                      bankName: t.bankName,
                      accountNumber: account,
                      amountVnd: t.amountVnd,
                      accountHolder: t.accountHolder,
                      memo: memo);
                  final opened = await ref
                      .read(externalBankLauncherProvider)
                      .openBankApp(uri);
                  notify(opened
                      ? 'Sau khi chuyển, hãy quay lại khoản chuyển để báo đã chuyển.'
                      : 'Không mở được VietQR. Hãy kiểm tra ứng dụng ngân hàng.');
                },
                child: const Text('Mở VietQR'))
            : null,
        children: [
          qr.when(
              skipLoadingOnRefresh: false,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => const ExmaCalloutCard(
                  child: Text(
                      'Không tải được ảnh QR. Hãy kiểm tra thông tin nhận tiền bên dưới.')),
              data: (bytes) {
                if (bytes.length < 8 ||
                    !(bytes.first == 0x89 && bytes[1] == 0x50 ||
                        bytes.first == 0xff && bytes[1] == 0xd8)) {
                  return const Text('Ảnh QR không hợp lệ.');
                }
                return Card(
                    key: const Key('recipient-qr-image-card'),
                    child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(children: [
                          Image.memory(imageBytes(bytes),
                              key: const Key('recipient-qr-image'),
                              width: 220,
                              height: 220,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) =>
                                  const Text('Không đọc được ảnh QR.'),
                              frameBuilder: (_, child, frame, __) => frame ==
                                      null
                                  ? child
                                  : Column(children: [
                                      child,
                                      Wrap(
                                          alignment: WrapAlignment.center,
                                          children: [
                                            TextButton.icon(
                                                onPressed: busy
                                                    ? null
                                                    : () => export(bytes,
                                                        share: false),
                                                icon: const Icon(
                                                    Icons.download_outlined),
                                                label: const Text('Lưu QR')),
                                            TextButton.icon(
                                                onPressed: busy
                                                    ? null
                                                    : () => export(bytes,
                                                        share: true),
                                                icon: const Icon(
                                                    Icons.share_outlined),
                                                label: const Text('Chia sẻ QR'))
                                          ])
                                    ])),
                        ])));
              }),
          const Text(
              'Kiểm tra người nhận và số tiền trong ứng dụng ngân hàng trước khi chuyển.'),
          Card(
              key: const Key('qr-bank-summary-card'),
              child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(children: [
                    line('Ngân hàng', t.bankName, 'qr-copy-bank'),
                    line('Chủ tài khoản', t.accountHolder ?? t.recipientName,
                        'qr-copy-holder'),
                    line('Số tài khoản', t.accountNumber,
                        'qr-copy-account-number',
                        copy: account),
                    line('Số tiền', formatVnd(t.amountVnd), 'qr-copy-amount',
                        copy: t.amountVnd.toString()),
                    line('Nội dung', memo, 'qr-copy-memo'),
                  ]))),
        ]);
  }
}
