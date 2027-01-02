import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../app/theme.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/domain/bill_repository.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../application/settlement_providers.dart';
import '../domain/settlement_models.dart';

/// `/payment-profile` screen (`UI-26`–`UI-28` / `UC-15`): edit bank name,
/// account holder, account number (`PUT` without touching `qr_storage_key`),
/// and preview/upload/delete private QR image safely across Mobile & Web.
class PaymentProfileScreen extends ConsumerStatefulWidget {
  const PaymentProfileScreen({super.key});

  @override
  ConsumerState<PaymentProfileScreen> createState() =>
      _PaymentProfileScreenState();
}

class _PaymentProfileScreenState extends ConsumerState<PaymentProfileScreen> {
  final _bankCtrl = TextEditingController();
  final _holderCtrl = TextEditingController();
  final _numberCtrl = TextEditingController();
  String? _hydratedUserId;
  int? _hydratedVersion;
  String _lastHydratedBank = '';
  String _lastHydratedHolder = '';
  String _lastHydratedNumber = '';
  bool _forceHydrateAll = false;
  ({String userId, int version, Uint8List bytes})? _localPreview;
  bool _busy = false;
  String? _feedback;
  bool _isError = false;
  String? _pendingSaveKey;
  String? _pendingUploadQrKey;
  String? _pendingUploadQrPath;
  String? _pendingDeleteQrKey;

  bool _shouldRetainIdempotencyKey(ApiError e) =>
      e.code == 'IDEMPOTENCY_IN_PROGRESS' ||
      e.code == 'NETWORK_ERROR' ||
      e.code == 'OFFLINE';

  @override
  void dispose() {
    _bankCtrl.dispose();
    _holderCtrl.dispose();
    _numberCtrl.dispose();
    super.dispose();
  }

  void _hydrateFrom(PaymentProfileDto dto) {
    if (_localPreview?.userId != dto.userId ||
        _localPreview?.version != dto.version ||
        dto.qrUnavailable ||
        !dto.hasQr) {
      _localPreview = null;
    }
    if (!_forceHydrateAll &&
        _hydratedUserId == dto.userId &&
        _hydratedVersion == dto.version) {
      return;
    }
    final serverBank = dto.bankName ?? '';
    final serverHolder = dto.accountHolder ?? '';
    final serverNumber = dto.accountNumber ?? '';
    final isInitialOrNewUser =
        _forceHydrateAll || _hydratedUserId != dto.userId;

    if (isInitialOrNewUser || _bankCtrl.text == _lastHydratedBank) {
      _bankCtrl.text = serverBank;
    }
    if (isInitialOrNewUser || _holderCtrl.text == _lastHydratedHolder) {
      _holderCtrl.text = serverHolder;
    }
    if (isInitialOrNewUser || _numberCtrl.text == _lastHydratedNumber) {
      _numberCtrl.text = serverNumber;
    }

    _hydratedUserId = dto.userId;
    _hydratedVersion = dto.version;
    _lastHydratedBank = serverBank;
    _lastHydratedHolder = serverHolder;
    _lastHydratedNumber = serverNumber;
    _forceHydrateAll = false;
  }

  Future<void> _saveBankDetails(PaymentProfileDto current) async {
    if (_busy) return;
    final key = _pendingSaveKey ?? const Uuid().v4();
    setState(() {
      _busy = true;
      _pendingSaveKey = key;
      _feedback = null;
      _isError = false;
    });
    final sanitizedNumber = _numberCtrl.text.replaceAll(RegExp(r'\s+'), '');
    try {
      final saved = await ref
          .read(paymentProfileRepositoryProvider)
          .updateMyPaymentProfile(
            expectedVersion: current.version,
            bankName: _bankCtrl.text,
            accountHolder: _holderCtrl.text,
            accountNumber: sanitizedNumber,
            idempotencyKey: key,
          );
      _pendingSaveKey = null;
      if (!mounted) return;
      _forceHydrateAll = true;
      _hydratedVersion = null;
      ref.invalidate(myPaymentProfileProvider);
      setState(() {
        _busy = false;
        _feedback = saved.hasQr && !saved.qrUnavailable
            ? 'Đã lưu thông tin ngân hàng (giữ nguyên mã QR hiện có).'
            : 'Đã lưu thông tin nhận tiền.';
        _isError = false;
      });
    } on NetworkUncertainException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _feedback = e.message;
        _isError = true;
      });
    } on ApiError catch (e) {
      if (!_shouldRetainIdempotencyKey(e)) _pendingSaveKey = null;
      if (!mounted) return;
      if (e.code == 'VERSION_CONFLICT') {
        _forceHydrateAll = true;
        _hydratedVersion = null;
        ref.invalidate(myPaymentProfileProvider);
      }
      setState(() {
        _busy = false;
        _feedback = e.message;
        _isError = true;
      });
    } catch (_) {
      _pendingSaveKey = null;
      if (!mounted) return;
      setState(() {
        _busy = false;
        _feedback = 'Không thể lưu thông tin nhận tiền lúc này.';
        _isError = true;
      });
    }
  }

  Future<void> _pickAndUploadQr() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _feedback = null;
      _isError = false;
    });
    final picker = ref.read(qrImagePickerProvider);
    String? path;
    Uint8List? pickedBytes;
    String? pickedFileName;
    try {
      if (picker is BytesQrImagePicker) {
        final picked = await picker.pickQrImageWithBytes();
        path = picked?.path;
        pickedBytes = picked?.bytes;
        pickedFileName = picked?.fileName;
      } else {
        path = await picker.pickQrImagePath();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _feedback = 'Không thể mở thư viện ảnh lúc này. Vui lòng thử lại.';
        _isError = true;
      });
      return;
    }
    if (path == null || path.isEmpty) {
      if (mounted) setState(() => _busy = false);
      return;
    }
    if (!mounted) return;

    final key = (_pendingUploadQrPath == path ? _pendingUploadQrKey : null) ??
        const Uuid().v4();
    setState(() {
      _pendingUploadQrPath = path;
      _pendingUploadQrKey = key;
    });

    try {
      final uploaded =
          await ref.read(paymentProfileRepositoryProvider).uploadMyQrImage(
            filePath: path,
            fileBytes: pickedBytes,
            fileName: pickedFileName,
            idempotencyKey: key,
          );
      _pendingUploadQrKey = null;
      _pendingUploadQrPath = null;
      if (!mounted) return;
      ref.invalidate(myPaymentProfileProvider);
      ref.invalidate(myQrImageBytesProvider);
      setState(() {
        _busy = false;
        _localPreview = pickedBytes == null
            ? null
            : (
                userId: uploaded.userId,
                version: uploaded.version,
                bytes: pickedBytes,
              );
        _feedback =
            'Đã tải lên ảnh QR nhận tiền. Ảnh chỉ chia sẻ cho người trả liên quan.';
        _isError = false;
      });
    } on NetworkUncertainException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _feedback = e.message;
        _isError = true;
      });
    } on ApiError catch (e) {
      if (!_shouldRetainIdempotencyKey(e)) {
        _pendingUploadQrKey = null;
        _pendingUploadQrPath = null;
      }
      if (!mounted) return;
      setState(() {
        _busy = false;
        _localPreview = null;
        _feedback = e.message;
        _isError = true;
      });
    } catch (_) {
      _pendingUploadQrKey = null;
      _pendingUploadQrPath = null;
      if (!mounted) return;
      setState(() {
        _busy = false;
        _localPreview = null;
        _feedback = 'Không thể tải ảnh QR lên máy chủ.';
        _isError = true;
      });
    }
  }

  Future<void> _deleteQr() async {
    if (_busy) return;
    final key = _pendingDeleteQrKey ?? const Uuid().v4();
    setState(() {
      _busy = true;
      _pendingDeleteQrKey = key;
      _feedback = null;
      _isError = false;
    });
    try {
      await ref
          .read(paymentProfileRepositoryProvider)
          .deleteMyQrImage(idempotencyKey: key);
      _pendingDeleteQrKey = null;
      if (!mounted) return;
      ref.invalidate(myPaymentProfileProvider);
      ref.invalidate(myQrImageBytesProvider);
      setState(() {
        _busy = false;
        _localPreview = null;
        _feedback = 'Đã xóa ảnh QR nhận tiền.';
        _isError = false;
      });
    } on NetworkUncertainException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _feedback = e.message;
        _isError = true;
      });
    } on ApiError catch (e) {
      if (!_shouldRetainIdempotencyKey(e)) _pendingDeleteQrKey = null;
      if (!mounted) return;
      setState(() {
        _busy = false;
        _feedback = e.message;
        _isError = true;
      });
    } catch (_) {
      _pendingDeleteQrKey = null;
      if (!mounted) return;
      setState(() {
        _busy = false;
        _feedback = 'Không thể xóa ảnh QR lúc này.';
        _isError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(billSessionProvider);
    final profileAsync = ref.watch(myPaymentProfileProvider);

    return profileAsync.when(
      skipLoadingOnRefresh: false,
      loading: () => const BillPage(
        title: 'Thông tin nhận tiền',
        children: [
          Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      ),
      error: (e, _) => BillPage(
        title: 'Thông tin nhận tiền',
        children: [
          Text(
            e is ApiError ? e.message : 'Không tải được hồ sơ nhận tiền.',
            style: const TextStyle(color: ExmaColors.dangerInk),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => ref.invalidate(myPaymentProfileProvider),
            child: const Text('Thử lại'),
          ),
        ],
      ),
      data: (env) {
        final profile = env.data;
        _hydrateFrom(profile);
        final isStale = env.isFromStaleCache;
        final serverQrAsync =
            (profile.hasQr && !profile.qrUnavailable && _localPreview == null)
                ? ref.watch(myQrImageBytesProvider)
                : null;

        return PopScope(
          canPop: !_busy,
          child: BillPage(
            title: 'Thông tin nhận tiền',
            onRefresh: _busy
                ? null
                : () async {
                    ref.invalidate(myPaymentProfileProvider);
                    ref.invalidate(myQrImageBytesProvider);
                    try {
                      final refreshed =
                          await ref.read(myPaymentProfileProvider.future);
                      if (mounted &&
                          !refreshed.isFromStaleCache &&
                          _localPreview != null) {
                        setState(() => _localPreview = null);
                      }
                    } catch (_) {}
                  },
            bottom: FilledButton(
              key: const Key('save-payment-profile'),
              onPressed:
                  (_busy || isStale) ? null : () => _saveBankDetails(profile),
              child: Text(_busy ? 'Đang lưu…' : 'Lưu thông tin'),
            ),
            children: [
              OfflineBanner(
                isOffline: isStale,
                message:
                    'Đang ngoại tuyến — chỉ xem thông tin nhận tiền đã lưu',
              ),
              Text(
                '${session.displayName ?? profile.displayName} · Chỉ bên trả có khoản nợ hoặc khoản chuyển mở mới xem được.',
              ),
              if (_feedback != null) ...[
                const SizedBox(height: 6),
                ExmaCalloutCard(
                  backgroundColor:
                      _isError ? ExmaColors.dangerBg : ExmaColors.calloutBg,
                  borderColor: _isError
                      ? const Color(0xFFF3C8C2)
                      : ExmaColors.calloutBorder,
                  child: Text(
                    _feedback!,
                    style: TextStyle(
                      color: _isError
                          ? ExmaColors.dangerInk
                          : ExmaColors.pastelInk,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              ExmaFieldCard(
                child: TextField(
                  key: const Key('payment-bank-name'),
                  controller: _bankCtrl,
                  enabled: !isStale && !_busy,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => _pendingSaveKey = null,
                  decoration: exmaEmbeddedDecoration(
                    labelText: 'Ngân hàng',
                    hintText: 'Ví dụ: Vietcombank, Techcombank...',
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 6),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final bank in const [
                      'Vietcombank',
                      'Techcombank',
                      'MB Bank',
                      'ACB',
                      'BIDV',
                      'VietinBank',
                      'TPBank',
                      'VPBank',
                    ])
                      ActionChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(bank),
                        onPressed: (!isStale && !_busy)
                            ? () => setState(() {
                                  _bankCtrl.text = bank;
                                  _pendingSaveKey = null;
                                })
                            : null,
                      ),
                  ],
                ),
              ),
              ExmaFieldCard(
                child: TextField(
                  key: const Key('payment-account-holder'),
                  controller: _holderCtrl,
                  enabled: !isStale && !_busy,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => _pendingSaveKey = null,
                  decoration: exmaEmbeddedDecoration(
                    labelText: 'Chủ tài khoản',
                    hintText: 'NGUYEN VAN AN',
                  ),
                ),
              ),
              ExmaFieldCard(
                child: TextField(
                  key: const Key('payment-account-number'),
                  controller: _numberCtrl,
                  enabled: !isStale && !_busy,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) => _pendingSaveKey = null,
                  decoration: exmaEmbeddedDecoration(
                    labelText: 'Số tài khoản',
                    hintText: '000000002036',
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Card(
                key: const Key('payment-qr-card'),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const ExmaBadgeIcon(Icons.qr_code_2_rounded),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Mã QR nhận tiền',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  profile.qrUnavailable
                                      ? 'Tạm thời chưa kiểm tra được mã QR. Kéo xuống để thử lại.'
                                      : profile.hasQr
                                          ? 'Đã lưu ảnh QR — chỉ hiển thị cho người cần chuyển tiền cho bạn'
                                          : 'Thêm ảnh QR PNG/JPEG (tối đa 5 MB) từ thư viện',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (_localPreview != null) ...[
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.memory(
                            _localPreview!.bytes,
                            key: const Key('local-qr-preview-image'),
                            height: 180,
                            cacheWidth: 660,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.qr_code_2_rounded,
                              size: 96,
                              color: ExmaColors.olive,
                            ),
                          ),
                        ),
                      ] else if (profile.hasQr && serverQrAsync != null) ...[
                        const SizedBox(height: 12),
                        serverQrAsync.when(
                          skipLoadingOnRefresh: false,
                          loading: () => Container(
                            key: const Key('server-qr-loading'),
                            height: 140,
                            decoration: BoxDecoration(
                              color: ExmaColors.cream,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: ExmaColors.border),
                            ),
                            alignment: Alignment.center,
                            child: const CircularProgressIndicator(),
                          ),
                          error: (_, __) => _ActiveQrFallbackCard(
                            canRetry: !isStale && !_busy,
                            onRetry: () =>
                                ref.invalidate(myQrImageBytesProvider),
                          ),
                          data: (bytes) {
                            if (bytes == null || bytes.isEmpty) {
                              return const _ActiveQrFallbackCard();
                            }
                            return Container(
                              key: const Key('server-qr-preview-card'),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: ExmaColors.cream,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: ExmaColors.border),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.memory(
                                  bytes,
                                  key: const Key('server-qr-preview-image'),
                                  height: 200,
                                  cacheWidth: 660,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.qr_code_2_rounded,
                                    size: 96,
                                    color: ExmaColors.olive,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                      const SizedBox(height: 14),
                      ExmaSecondaryPillButton(
                        key: const Key('upload-qr-button'),
                        onPressed:
                            (_busy || isStale) ? null : _pickAndUploadQr,
                        icon: const Icon(Icons.upload_file_outlined),
                        child: Text(
                          profile.hasQr
                              ? 'Thay ảnh QR khác'
                              : 'Chọn ảnh QR từ thiết bị',
                        ),
                      ),
                      if (profile.hasQr) ...[
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          key: const Key('delete-qr-button'),
                          onPressed: (_busy || isStale) ? null : _deleteQr,
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Xóa mã QR'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ActiveQrFallbackCard extends StatelessWidget {
  final bool canRetry;
  final VoidCallback? onRetry;

  const _ActiveQrFallbackCard({
    this.canRetry = false,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('active-qr-status-card'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ExmaColors.pastel,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.verified_outlined,
                color: ExmaColors.olive,
                size: 20,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Mã QR đã lưu trên máy chủ',
                  style: TextStyle(
                    color: ExmaColors.pastelInk,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (canRetry && onRetry != null) ...[
            const SizedBox(height: 6),
            TextButton.icon(
              key: const Key('retry-load-my-qr'),
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Tải lại ảnh QR'),
            ),
          ],
        ],
      ),
    );
  }
}
