import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme.dart';
import '../../bills/domain/bill_repository.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../application/settlement_providers.dart';

/// `/transfers/:id/qr` screen (`UI-31`–`UI-32` / `UC-16`): fetches private QR
/// bytes via JWT (`ApiClient.getBytes`), surfaces recipient bank details + copy
/// shortcuts, and opens external banking app without mutating transfer state.
class TransferQrScreen extends ConsumerStatefulWidget {
  final String transferId;
  const TransferQrScreen({super.key, required this.transferId});

  @override
  ConsumerState<TransferQrScreen> createState() => _TransferQrScreenState();
}

class _TransferQrScreenState extends ConsumerState<TransferQrScreen> {
  String? _hint;

  Future<void> _copyToClipboard(String value, String snackMessage) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(snackMessage)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(transferDetailProvider(widget.transferId));
    final qrAsync = ref.watch(transferRecipientQrProvider(widget.transferId));

    final detail = detailAsync.valueOrNull?.data;
    final recipientName = detail?.recipientName ?? 'Người nhận';
    final cleanAccount =
        detail?.accountNumber?.replaceAll(RegExp(r'\s+'), '') ?? '';
    final memo = detail == null
        ? null
        : 'ExMa ${detail.fromDisplayName} chuyen $recipientName';

    return BillPage(
      title: 'Mã QR của $recipientName',
      bottom: FilledButton(
        key: const Key('qr-open-bank-app'),
        onPressed: () async {
          if (cleanAccount.isEmpty) {
            setState(() {
              _hint =
                  '$recipientName chưa cập nhật số tài khoản nhận tiền. Hãy quét mã QR trong ứng dụng ngân hàng hoặc hỏi trực tiếp.';
            });
            return;
          }
          final uri = buildVietQrQuickLinkUri(
            bankName: detail?.bankName,
            accountNumber: cleanAccount,
            amountVnd: detail?.amountVnd ?? 0,
            accountHolder: detail?.accountHolder,
            memo: memo,
          );
          await ref.read(externalBankLauncherProvider).openBankApp(uri);
          if (!mounted) return;
          setState(() {
            _hint =
                'Sau khi thanh toán trong ứng dụng ngân hàng, hãy quay lại màn khoản chuyển để bấm báo đã chuyển.';
          });
        },
        child: const Text('Mở ứng dụng ngân hàng'),
      ),
      children: [
        if (detail != null) ...[
          Text(
            '${detail.fromDisplayName} cần chuyển ${formatVnd(detail.amountVnd)} cho $recipientName',
          ),
          const SizedBox(height: 10),
          Card(
            key: const Key('qr-bank-summary-card'),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${detail.bankName ?? 'Chưa cập nhật ngân hàng'} · ${detail.accountHolder ?? recipientName}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Số tài khoản: ${detail.accountNumber ?? 'Chưa cập nhật'}',
                  ),
                  const SizedBox(height: 4),
                  Text('Số tiền: ${formatVnd(detail.amountVnd)}'),
                  if (memo != null) ...[
                    const SizedBox(height: 4),
                    Text('Nội dung gợi ý: $memo'),
                  ],
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.tonalIcon(
                        key: const Key('qr-copy-account-number'),
                        onPressed: cleanAccount.isEmpty
                            ? null
                            : () => _copyToClipboard(
                                  cleanAccount,
                                  'Đã sao chép số tài khoản',
                                ),
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        label: const Text('Sao chép STK'),
                      ),
                      FilledButton.tonalIcon(
                        key: const Key('qr-copy-amount'),
                        onPressed: () => _copyToClipboard(
                          '${detail.amountVnd}',
                          'Đã sao chép số tiền ${detail.amountVnd} đ',
                        ),
                        icon: const Icon(Icons.payments_outlined, size: 18),
                        label: const Text('Sao chép số tiền'),
                      ),
                      if (memo != null)
                        FilledButton.tonalIcon(
                          key: const Key('qr-copy-memo'),
                          onPressed: () => _copyToClipboard(
                            memo,
                            'Đã sao chép nội dung chuyển khoản',
                          ),
                          icon: const Icon(Icons.notes_rounded, size: 18),
                          label: const Text('Sao chép nội dung'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 6),
        const ExmaCalloutCard(
          title: 'Lưu ý khi quét mã QR',
          accentBar: true,
          child: Text(
            'Kiểm tra đúng tên người nhận và số tiền trong ứng dụng ngân hàng. Mở ứng dụng ngân hàng không tự đổi trạng thái khoản chuyển.',
            style: TextStyle(color: ExmaColors.pastelInk),
          ),
        ),
        if (_hint != null) ...[
          const SizedBox(height: 10),
          Text(
            _hint!,
            style: const TextStyle(
              color: ExmaColors.olive,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 12),
        qrAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) {
            final fallbackUri = cleanAccount.isEmpty
                ? null
                : buildVietQrQuickLinkUri(
                    bankName: detail?.bankName,
                    accountNumber: cleanAccount,
                    amountVnd: detail?.amountVnd ?? 0,
                    accountHolder: detail?.accountHolder,
                    memo: memo,
                  );
            if (fallbackUri != null) {
              return Card(
                key: const Key('recipient-vietqr-fallback-card'),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Image.network(
                        fallbackUri.toString(),
                        key: const Key('recipient-vietqr-image'),
                        width: 220,
                        height: 220,
                        cacheWidth: 660,
                        fit: BoxFit.contain,
                        loadingBuilder: (_, child, progress) {
                          if (progress == null) return child;
                          return const SizedBox(
                            width: 220,
                            height: 220,
                            child: Center(child: CircularProgressIndicator()),
                          );
                        },
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.qr_code_2_rounded,
                          size: 160,
                          color: ExmaColors.olive,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'VIETQR TỰ ĐỘNG · ${recipientName.toUpperCase()}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: ExmaColors.olive,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(
                      Icons.qr_code_scanner_rounded,
                      size: 48,
                      color: ExmaColors.olive,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      e is ApiError
                          ? e.message
                          : 'Người nhận chưa đăng tải mã QR hoặc bạn không có quyền xem.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          },
          data: (bytes) => Card(
            key: const Key('recipient-qr-image-card'),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Image.memory(
                    Uint8List.fromList(bytes),
                    key: const Key('recipient-qr-image'),
                    width: 220,
                    height: 220,
                    cacheWidth: 660,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.qr_code_2_rounded,
                      size: 160,
                      color: ExmaColors.olive,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'QR NHẬN TIỀN · ${recipientName.toUpperCase()}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: ExmaColors.olive,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
