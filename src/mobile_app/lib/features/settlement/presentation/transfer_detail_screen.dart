import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../app/theme.dart';
import '../../../core/session/session_state.dart' show tokenStoreProvider;
import '../../bills/application/bill_providers.dart';
import '../../bills/domain/bill_repository.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../application/settlement_providers.dart';
import '../application/quick_pair_providers.dart';
import 'debt_reminder_button.dart';
import '../domain/settlement_models.dart';

enum _PendingTransferMutation { reportPaid, confirmReceived, dispute }

/// `/transfers/:id` screen (`UI-29`–`UI-35`, `UI-61`–`UI-62`):
/// - Payer (`from_user_id`): copy space-stripped account number, exact integer VND,
///   and suggested memo; view QR; open bank app (without changing status); and
///   `report-paid` (`PENDING_CONFIRMATION`, balance unchanged; no `MR-05` withdraw).
/// - Payee (`to_user_id`): `confirm-received` (instant ledger deduction) or
///   `dispute` (`DISPUTED` with reason, balance unchanged).
/// - Timeout reconciliation (`UI-61`–`UI-62`) preserving original `Idempotency-Key`.
class TransferDetailScreen extends ConsumerStatefulWidget {
  final String transferId;
  const TransferDetailScreen({super.key, required this.transferId});

  @override
  ConsumerState<TransferDetailScreen> createState() =>
      _TransferDetailScreenState();
}

class _TransferDetailScreenState extends ConsumerState<TransferDetailScreen> {
  final _noteCtrl = TextEditingController();
  final _disputeCtrl = TextEditingController();
  bool _disputeMode = false;
  bool _busy = false;
  String? _feedback;
  bool _isError = false;

  NetworkUncertainException? _uncertain;
  _PendingTransferMutation? _pendingMutation;
  String? _pendingKey;
  int? _pendingVersion;
  String? _pendingOwner;
  int? _pendingEpoch;
  String? _pendingTransferId;
  String? _pendingReasonOrNote;

  @override
  void dispose() {
    _noteCtrl.dispose();
    _disputeCtrl.dispose();
    super.dispose();
  }

  String _suggestedMemo(TransferDetailDto t) =>
      'ExMa ${t.fromDisplayName} chuyen ${t.recipientName}';

  Future<void> _copyToClipboard(String value, String snackMessage) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(snackMessage)),
    );
  }

  Future<void> _openExternalBankApp(TransferDetailDto t) async {
    final cleanAccount = t.accountNumber?.replaceAll(RegExp(r'\s+'), '') ?? '';
    if (!canOpenVietQr(t)) {
      setState(() {
        _feedback =
            '${t.recipientName} chưa có thông tin VietQR hợp lệ. Hãy chuyển khoản thủ công trong ứng dụng ngân hàng rồi bấm báo đã chuyển bên dưới.';
        _isError = false;
      });
      return;
    }
    // UC-16: Opening an external banking app NEVER mutates transfer status.
    final uri = buildVietQrQuickLinkUri(
      bankName: t.bankName,
      accountNumber: cleanAccount,
      amountVnd: t.amountVnd,
      accountHolder: t.accountHolder,
      memo: _suggestedMemo(t),
    );
    final launched =
        await ref.read(externalBankLauncherProvider).openBankApp(uri);
    if (!mounted) return;
    setState(() {
      _feedback = launched
          ? 'Đã mở ứng dụng ngoài. Sau khi chuyển xong, hãy quay lại ExMa để bấm báo đã chuyển.'
          : 'Hãy mở ứng dụng ngân hàng trên thiết bị, chuyển khoản rồi bấm nút báo đã chuyển bên dưới.';
      _isError = false;
    });
  }

  // A logout followed by login can retain the same user ID. Never apply a
  // previous session's response or replay its operation on another transfer.
  bool _pendingStillCurrent() {
    if (!mounted) return false;
    final session = ref.read(billSessionProvider);
    if (session.isAuthenticated &&
        session.userId == _pendingOwner &&
        ref.read(tokenStoreProvider).sessionEpoch == _pendingEpoch &&
        widget.transferId == _pendingTransferId) {
      return true;
    }
    setState(() {
      _busy = false;
      _feedback = 'Phiên hoặc khoản chuyển đã thay đổi. Hãy mở lại khoản chuyển.';
      _isError = true;
    });
    return false;
  }

  Future<void> _mutate(
    TransferDetailDto t,
    _PendingTransferMutation mutation,
  ) async {
    if (_busy || _uncertain != null) return;
    if (mutation == _PendingTransferMutation.dispute &&
        _disputeCtrl.text.trim().isEmpty) {
      setState(() {
        _feedback = 'Vui lòng nhập lý do cần đối chiếu (chưa thấy tiền).';
        _isError = true;
      });
      return;
    }

    final key = const Uuid().v4();
    final text = mutation == _PendingTransferMutation.reportPaid
        ? _noteCtrl.text.trim()
        : _disputeCtrl.text.trim();

    setState(() {
      _busy = true;
      _feedback = null;
      _isError = false;
      _pendingMutation = mutation;
      _pendingKey = key;
      _pendingVersion = t.version;
      _pendingOwner = ref.read(billSessionProvider).userId;
      _pendingEpoch = ref.read(tokenStoreProvider).sessionEpoch;
      _pendingTransferId = t.id;
      _pendingReasonOrNote = text;
    });

    try {
      final repo = ref.read(settlementRepositoryProvider);
      switch (mutation) {
        case _PendingTransferMutation.reportPaid:
          await repo.reportPaid(
            t.id,
            expectedVersion: t.version,
            note: text.isEmpty ? null : text,
            idempotencyKey: key,
          );
        case _PendingTransferMutation.confirmReceived:
          await repo.confirmReceived(
            t.id,
            expectedVersion: t.version,
            idempotencyKey: key,
          );
        case _PendingTransferMutation.dispute:
          await repo.disputeTransfer(
            t.id,
            expectedVersion: t.version,
            reason: text,
            idempotencyKey: key,
          );
      }
      if (!_pendingStillCurrent()) return;
      _clearPending();
      if (mutation == _PendingTransferMutation.reportPaid) {
        _noteCtrl.clear();
      } else if (mutation == _PendingTransferMutation.dispute) {
        _disputeCtrl.clear();
      }
      refreshSettlementViews(ref);
      setState(() {
        _busy = false;
        _disputeMode = false;
        _feedback = switch (mutation) {
          _PendingTransferMutation.reportPaid =>
            'Đã báo chuyển tiền. Số dư công nợ giữ nguyên cho tới khi ${t.toDisplayName} xác nhận nhận đủ.',
          _PendingTransferMutation.confirmReceived =>
            'Đã xác nhận nhận đủ ${formatVnd(t.amountVnd)} và khấu trừ công nợ tức thì.',
          _PendingTransferMutation.dispute =>
            'Đã chuyển sang Cần đối chiếu và thông báo cho ${t.fromDisplayName}. Số dư giữ nguyên.',
        };
        _isError = false;
      });
    } on NetworkUncertainException catch (e) {
      if (!_pendingStillCurrent()) return;
      setState(() {
        _busy = false;
        _uncertain = e;
      });
    } on ApiError catch (e) {
      if (!_pendingStillCurrent()) return;
      if (e.code == 'IDEMPOTENCY_IN_PROGRESS') {
        setState(() {
          _busy = false;
          _uncertain = NetworkUncertainException(
            idempotencyKey: key,
            endpoint: '/transfers/${t.id}',
            message: e.message,
          );
        });
        return;
      }
      _clearPending();
      if (e.code == 'VERSION_CONFLICT') {
        refreshSettlementViews(ref);
      }
      setState(() {
        _busy = false;
        _feedback = e.message;
        _isError = true;
      });
    } catch (_) {
      if (!_pendingStillCurrent()) return;
      _clearPending();
      setState(() {
        _busy = false;
        _feedback = 'Không thể cập nhật khoản chuyển lúc này.';
        _isError = true;
      });
    }
  }

  Future<void> _reconcileUncertain() async {
    final mut = _pendingMutation;
    final key = _pendingKey;
    final ver = _pendingVersion;
    final text = _pendingReasonOrNote ?? '';
    if (_busy || mut == null || key == null || ver == null) return;
    if (!_pendingStillCurrent()) return;

    setState(() {
      _busy = true;
      _feedback = null;
    });
    try {
      final repo = ref.read(settlementRepositoryProvider);
      final latestEnv = await repo.getTransferDetail(widget.transferId);
      if (!_pendingStillCurrent()) return;
      final current = ref.read(billSessionProvider);
      if (current.isOffline ||
          current.sessionExpired ||
          latestEnv.data.id != widget.transferId ||
          latestEnv.isFromStaleCache) {
        setState(() {
          _busy = false;
          _feedback = 'Hãy kiểm tra lại phiên đăng nhập và kết nối mạng.';
        });
        return;
      }
      final latest = latestEnv.data;

      final targetStatus = switch (mut) {
        _PendingTransferMutation.reportPaid => 'PENDING_CONFIRMATION',
        _PendingTransferMutation.confirmReceived => 'CONFIRMED',
        _PendingTransferMutation.dispute => 'DISPUTED',
      };

      if (latest.status == targetStatus) {
        _clearPending();
        if (!mounted) return;
        refreshSettlementViews(ref);
        setState(() {
          _busy = false;
          _uncertain = null;
          _disputeMode = false;
          _feedback = 'Đã đồng bộ kết quả thành công từ máy chủ.';
          _isError = false;
        });
        return;
      }

      if (latest.version != ver) {
        _clearPending();
        if (!mounted) return;
        refreshSettlementViews(ref);
        setState(() {
          _busy = false;
          _uncertain = null;
          _feedback =
              'Khoản chuyển đã được cập nhật từ thiết bị khác. Vui lòng kiểm tra lại.';
          _isError = true;
        });
        return;
      }

      // Replay with the exact original Idempotency-Key!
      switch (mut) {
        case _PendingTransferMutation.reportPaid:
          await repo.reportPaid(
            latest.id,
            expectedVersion: ver,
            note: text.isEmpty ? null : text,
            idempotencyKey: key,
          );
        case _PendingTransferMutation.confirmReceived:
          await repo.confirmReceived(
            latest.id,
            expectedVersion: ver,
            idempotencyKey: key,
          );
        case _PendingTransferMutation.dispute:
          await repo.disputeTransfer(
            latest.id,
            expectedVersion: ver,
            reason: text,
            idempotencyKey: key,
          );
      }
      if (!_pendingStillCurrent()) return;
      _clearPending();
      refreshSettlementViews(ref);
      setState(() {
        _busy = false;
        _uncertain = null;
        _disputeMode = false;
        _feedback = 'Đã hoàn tất thao tác sau khi kiểm tra trạng thái.';
        _isError = false;
      });
    } on NetworkUncertainException catch (e) {
      if (!_pendingStillCurrent()) return;
      setState(() {
        _busy = false;
        _uncertain = e;
        _feedback =
            'Chưa nhận được phản hồi chắc chắn từ máy chủ. Vui lòng thử lại.';
        _isError = true;
      });
    } on ApiError catch (e) {
      if (!_pendingStillCurrent()) return;
      if (e.code == 'NETWORK_ERROR' ||
          e.code == 'OFFLINE' ||
          e.code == 'IDEMPOTENCY_IN_PROGRESS') {
        setState(() {
          _busy = false;
          _feedback = e.message;
          _isError = true;
        });
        return;
      }
      _clearPending();
      setState(() {
        _busy = false;
        _uncertain = null;
        _feedback = e.message;
        _isError = true;
      });
    } catch (_) {
      if (!_pendingStillCurrent()) return;
      setState(() {
        _busy = false;
        _feedback =
            'Không thể kết nối máy chủ để kiểm tra trạng thái. Vui lòng thử lại hoặc quay lại sau.';
        _isError = true;
      });
    }
  }

  void _clearPending() {
    _pendingMutation = null;
    _pendingKey = null;
    _pendingVersion = null;
    _pendingOwner = null;
    _pendingEpoch = null;
    _pendingTransferId = null;
    _pendingReasonOrNote = null;
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(billSessionProvider);
    final detailAsync = ref.watch(transferDetailProvider(widget.transferId));

    if (_uncertain != null) {
      return PopScope(
        canPop: false,
        child: BillPage(
          title: 'Chưa rõ kết quả giao dịch',
          bottom: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton(
                key: const Key('transfer-check-status'),
                onPressed: _busy ||
                        session.isOffline ||
                        session.sessionExpired ||
                        session.userId != _pendingOwner
                    ? null
                    : _reconcileUncertain,
                child: Text(_busy ? 'Đang kiểm tra…' : 'Kiểm tra trạng thái'),
              ),
              const SizedBox(height: 8),
              ExmaSecondaryPillButton(
                key: const Key('transfer-uncertain-exit'),
                onPressed: _busy
                    ? null
                    : () {
                        refreshSettlementViews(ref);
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/debts');
                        }
                      },
                child: const Text('Quay lại kiểm tra sau'),
              ),
            ],
          ),
          children: [
            billCard(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.hourglass_top_rounded,
                    size: 44,
                    color: ExmaColors.olive,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Yêu cầu có thể đã được ghi nhận trên máy chủ. Hãy kiểm tra trạng thái trước khi gửi lại để không ghi trùng.',
                  ),
                  if (_feedback != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _feedback!,
                      style: const TextStyle(color: ExmaColors.dangerInk),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }

    return detailAsync.when(
      skipLoadingOnRefresh: false,
      loading: () => const BillPage(
        title: 'Khoản chuyển',
        children: [
          Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      ),
      error: (e, _) => BillPage(
        title: 'Khoản chuyển',
        children: [
          Text(
            e is ApiError
                ? e.message
                : 'Không tải được khoản chuyển hoặc bạn không có quyền xem.',
            style: const TextStyle(color: ExmaColors.dangerInk),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () =>
                ref.invalidate(transferDetailProvider(widget.transferId)),
            child: const Text('Thử lại'),
          ),
        ],
      ),
      data: (env) {
        final t = env.data;
        final isPayer = session.userId == t.fromUserId;
        final isPayee = session.userId == t.toUserId;
        if (!session.isAuthenticated ||
            (!isPayee && !isPayer) ||
            t.id != widget.transferId ||
            t.recipientId != t.toUserId) {
          return const BillPage(
              title: 'Khoản chuyển',
              children: [Text('Bạn không có quyền xem khoản chuyển này.')]);
        }
        final cleanAccount =
            t.accountNumber?.replaceAll(RegExp(r'\s+'), '') ?? '';
        final memo = _suggestedMemo(t);

        final readOnly =
            env.isFromStaleCache || session.isOffline || session.sessionExpired;
        var hasBottomBatchButton = false;
        Widget bottomActions;
        if (readOnly) {
          bottomActions =
              const Text('Kết nối lại và tải dữ liệu mới trước khi giao dịch.');
        } else if (isPayer &&
            (t.status == 'UNREPORTED' || t.status == 'DISPUTED')) {
          bottomActions = FilledButton(
            key: const Key('report-paid-button'),
            onPressed: _busy
                ? null
                : () => _mutate(t, _PendingTransferMutation.reportPaid),
            child: Text(
              _busy ? 'Đang gửi…' : 'Tôi đã chuyển ${formatVnd(t.amountVnd)}',
            ),
          );
        } else if (isPayee &&
            (t.status == 'PENDING_CONFIRMATION' || t.status == 'DISPUTED')) {
          bottomActions = _disputeMode
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton(
                      key: const Key('submit-dispute-transfer'),
                      onPressed: _busy
                          ? null
                          : () => _mutate(t, _PendingTransferMutation.dispute),
                      child: const Text('Gửi yêu cầu đối chiếu'),
                    ),
                    const SizedBox(height: 8),
                    ExmaSecondaryPillButton(
                      onPressed: _busy
                          ? null
                          : () => setState(() {
                                _disputeMode = false;
                                _disputeCtrl.clear();
                              }),
                      child: const Text('Hủy'),
                    ),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton(
                      key: const Key('confirm-received-button'),
                      onPressed: _busy
                          ? null
                          : () => _mutate(
                                t,
                                _PendingTransferMutation.confirmReceived,
                              ),
                      child: Text(
                        _busy
                            ? 'Đang xác nhận…'
                            : 'Tôi đã nhận ${formatVnd(t.amountVnd)}',
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (t.status == 'PENDING_CONFIRMATION')
                      ExmaSecondaryPillButton(
                        key: const Key('dispute-transfer-button'),
                        onPressed: _busy
                            ? null
                            : () => setState(() => _disputeMode = true),
                        child: const Text('Chưa thấy tiền'),
                      ),
                  ],
                );
        } else {
          hasBottomBatchButton = true;
          bottomActions = ExmaSecondaryPillButton(
            key: const Key('transfer-open-batch'),
            onPressed:
                _busy ? null : () => context.push('/settlements/${t.batchId}'),
            child: const Text('Xem tiến độ đợt thanh toán'),
          );
        }

        final titleText = isPayer
            ? 'Chuyển cho ${t.recipientName}'
            : t.status == 'PENDING_CONFIRMATION'
                ? '${t.fromDisplayName} đã báo chuyển'
                : 'Khoản từ ${t.fromDisplayName}';

        return PopScope(
          canPop: !_busy,
          child: BillPage(
            title: titleText,
            onRefresh: _busy
                ? null
                : () async {
                    ref.invalidate(transferDetailProvider(widget.transferId));
                    try {
                      await ref.read(
                        transferDetailProvider(widget.transferId).future,
                      );
                    } catch (_) {}
                  },
            bottom: bottomActions,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${t.fromDisplayName} → ${t.toDisplayName} · Đợt ${t.scope == 'GROUP' ? 'Nhóm' : 'Trực tiếp'}',
                    ),
                  ),
                  if (!hasBottomBatchButton)
                    TextButton(
                      key: const Key('transfer-inline-batch-link'),
                      onPressed: _busy
                          ? null
                          : () => context.push('/settlements/${t.batchId}'),
                      child: const Text('Xem đợt ›'),
                    ),
                ],
              ),
              if (!env.isFromStaleCache &&
                  !_busy &&
                  t.batchStatus == 'ISSUED' &&
                  ((isPayee &&
                          (t.status == 'UNREPORTED' ||
                              t.status == 'DISPUTED')) ||
                      (isPayer && t.status == 'PENDING_CONFIRMATION')))
                DebtReminderButton(
                    owner: session.userId!,
                    peer: isPayer ? t.toUserId : t.fromUserId,
                    name: isPayer ? t.toDisplayName : t.fromDisplayName,
                    transferId: t.id,
                    confirmation: isPayer),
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
              Card(
                key: const Key('transfer-amount-card'),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isPayee ? 'Số tiền cần kiểm tra' : 'Số tiền cần chuyển',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: ExmaColors.olive,
                        ),
                      ),
                      const SizedBox(height: 6),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          formatVnd(t.amountVnd),
                          style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                            fontFeatures: exmaTabularFigures,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        switch (t.status) {
                          'UNREPORTED' => 'Chưa báo chuyển',
                          'PENDING_CONFIRMATION' =>
                            'Đang chờ ${t.toDisplayName} xác nhận nhận đủ (số dư vẫn giữ nguyên)',
                          'DISPUTED' =>
                            'Cần đối chiếu lại${t.disputeReason != null ? ': ${t.disputeReason}' : ''}',
                          'CONFIRMED' => 'Đã xác nhận nhận đủ tiền',
                          _ => t.status,
                        },
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: t.status == 'DISPUTED'
                              ? ExmaColors.dangerInk
                              : ExmaColors.olive,
                        ),
                      ),
                      if (t.reportNote != null &&
                          t.reportNote!.trim().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text('Ghi chú chuyển: ${t.reportNote}'),
                      ],
                    ],
                  ),
                ),
              ),
              if (isPayer && t.status != 'CONFIRMED') ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Chuyển trong ứng dụng ngân hàng',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${t.bankName ?? 'Chưa cập nhật ngân hàng'} · ${t.accountHolder ?? t.recipientName}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Số tài khoản: ${t.accountNumber ?? 'Chưa cập nhật'}',
                        ),
                        const SizedBox(height: 4),
                        Text('Nội dung gợi ý: $memo'),
                        if (t.qrUnavailable) ...[
                          const SizedBox(height: 8),
                          const Text(
                              'Tạm thời chưa kiểm tra được mã QR. Hãy xác minh thông tin người nhận trước khi chuyển tiền.'),
                        ] else if (cleanAccount.isEmpty && !t.hasQr) ...[
                          const SizedBox(height: 8),
                          ExmaCalloutCard(
                            key: const Key('payee-missing-bank-hint'),
                            accentBar: true,
                            child: Text(
                              '${t.recipientName} chưa thiết lập STK / mã QR trên ExMa. Hãy hỏi trực tiếp thông tin nhận tiền rồi bấm báo đã chuyển bên dưới.',
                              style: const TextStyle(
                                color: ExmaColors.pastelInk,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final row in [
                              ('ngân hàng', t.bankName),
                              (
                                'chủ tài khoản',
                                t.accountHolder ?? t.recipientName
                              )
                            ])
                              if (row.$2?.trim().isNotEmpty == true)
                                TextButton.icon(
                                    onPressed: () => _copyToClipboard(
                                        row.$2!.trim(),
                                        'Đã sao chép ${row.$1}'),
                                    icon: const Icon(Icons.copy),
                                    label: Text('Sao chép ${row.$1}')),
                            FilledButton.tonalIcon(
                              key: const Key('copy-account-number'),
                              style: exmaSecondaryPillStyle().copyWith(
                                minimumSize:
                                    const WidgetStatePropertyAll(Size(0, 42)),
                              ),
                              onPressed: cleanAccount.isEmpty
                                  ? null
                                  : () => _copyToClipboard(
                                        cleanAccount,
                                        'Đã sao chép số tài khoản',
                                      ),
                              icon: const Icon(Icons.copy_rounded, size: 17),
                              label: const Text('Sao chép số tài khoản'),
                            ),
                            FilledButton.tonalIcon(
                              key: const Key('copy-transfer-amount'),
                              style: exmaSecondaryPillStyle().copyWith(
                                minimumSize:
                                    const WidgetStatePropertyAll(Size(0, 42)),
                              ),
                              onPressed: () => _copyToClipboard(
                                '${t.amountVnd}',
                                'Đã sao chép số tiền ${t.amountVnd} đ',
                              ),
                              icon: const Icon(
                                Icons.payments_outlined,
                                size: 17,
                              ),
                              label: const Text('Sao chép số tiền'),
                            ),
                            FilledButton.tonalIcon(
                              key: const Key('copy-transfer-memo'),
                              style: exmaSecondaryPillStyle().copyWith(
                                minimumSize:
                                    const WidgetStatePropertyAll(Size(0, 42)),
                              ),
                              onPressed: () => _copyToClipboard(
                                memo,
                                'Đã sao chép nội dung chuyển khoản',
                              ),
                              icon: const Icon(
                                Icons.notes_rounded,
                                size: 17,
                              ),
                              label: const Text('Sao chép nội dung'),
                            ),
                            FilledButton.tonalIcon(
                              key: const Key('open-transfer-qr'),
                              style: exmaSecondaryPillStyle().copyWith(
                                minimumSize:
                                    const WidgetStatePropertyAll(Size(0, 42)),
                              ),
                              onPressed: () =>
                                  context.push('/transfers/${t.id}/qr'),
                              icon:
                                  const Icon(Icons.qr_code_2_rounded, size: 17),
                              label: const Text('Xem mã QR ›'),
                            ),
                            OutlinedButton.icon(
                              key: const Key('open-bank-app'),
                              onPressed: canOpenVietQr(t) && !readOnly
                                  ? () => _openExternalBankApp(t)
                                  : null,
                              icon: const Icon(
                                Icons.open_in_new_rounded,
                                size: 17,
                              ),
                              label: const Text('Mở ứng dụng ngân hàng'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (t.status == 'UNREPORTED' || t.status == 'DISPUTED') ...[
                  const SizedBox(height: 6),
                  ExmaFieldCard(
                    child: TextField(
                      key: const Key('report-paid-note-field'),
                      controller: _noteCtrl,
                      decoration: exmaEmbeddedDecoration(
                        labelText: 'Ghi chú chuyển khoản (không bắt buộc)',
                        hintText: 'Ví dụ: Đã chuyển qua VCB lúc 20:15',
                      ),
                    ),
                  ),
                ],
              ],
              if (isPayee && _disputeMode) ...[
                const SizedBox(height: 6),
                ExmaFieldCard(
                  child: TextField(
                    key: const Key('dispute-reason-field'),
                    controller: _disputeCtrl,
                    maxLines: 2,
                    decoration: exmaEmbeddedDecoration(
                      labelText: 'Lý do chưa thấy tiền / cần đối chiếu',
                      hintText: 'Ví dụ: Chưa thấy tiền vào tài khoản ngân hàng',
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
