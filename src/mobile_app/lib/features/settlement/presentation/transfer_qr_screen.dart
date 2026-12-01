import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme.dart';
import '../../bills/domain/bill_repository.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../application/settlement_providers.dart';

/// `/transfers/:id/qr` screen (`UI-31`–`UI-32` / `UC-16`): fetches private QR
/// bytes via JWT (`ApiClient.getBytes`) and opens external banking app without
/// mutating transfer state when returning to ExMa.
class TransferQrScreen extends ConsumerStatefulWidget {
  final String transferId;
  const TransferQrScreen({super.key, required this.transferId});

  @override
  ConsumerState<TransferQrScreen> createState() => _TransferQrScreenState();
}

class _TransferQrScreenState extends ConsumerState<TransferQrScreen> {
  String? _hint;

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(transferDetailProvider(widget.transferId));
    final qrAsync = ref.watch(transferRecipientQrProvider(widget.transferId));

    final detail = detailAsync.valueOrNull?.data;
    final recipientName = detail?.recipientName ?? 'Người nhận';

    return BillPage(
      title: 'Mã QR của $recipientName',
      bottom: FilledButton(
        key: const Key('qr-open-bank-app'),
        onPressed: () async {
          final uri = Uri.parse(
            'https://img.vietqr.io/?account=${Uri.encodeComponent(detail?.accountNumber ?? '')}&amount=${detail?.amountVnd ?? 0}',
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
        if (detail != null)
          Text(
            '${detail.fromDisplayName} cần chuyển ${formatVnd(detail.amountVnd)} cho $recipientName',
          ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: ExmaColors.pastel,
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Lưu ý khi quét mã QR',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: ExmaColors.olive,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Kiểm tra đúng tên người nhận và số tiền trong ứng dụng ngân hàng. Mở ứng dụng ngân hàng không tự đổi trạng thái khoản chuyển.',
                style: TextStyle(color: ExmaColors.pastelInk),
              ),
            ],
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
          error: (e, _) => Card(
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
          ),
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
