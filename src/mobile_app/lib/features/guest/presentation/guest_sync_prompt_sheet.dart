import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../application/guest_sync_providers.dart';

/// One-time post-login modal sheet asking whether to export offline Guest
/// `PERSONAL` bills into the newly authenticated account (`DP15C`).
///
/// Explains why `DIRECT` guest bills stay local and guarantees original guest
/// SQLite records are never automatically deleted.
class GuestSyncPromptSheet extends ConsumerWidget {
  const GuestSyncPromptSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncState = ref.watch(guestSyncControllerProvider);
    final plan = syncState.plan;
    final result = syncState.lastResult;
    final pendingCount = plan?.pendingPersonalBills.length ?? 0;
    final alreadySyncedCount = plan?.alreadySyncedPersonalCount ?? 0;
    final directCount = plan?.localDirectBillCount ?? 0;
    final isComplete = result != null && result.isComplete;
    final hasFailure = result != null && result.failedCount > 0;
    final displayError = syncState.errorMessage;
    final progressTotal =
        syncState.totalCount > 0 ? syncState.totalCount : pendingCount;

    return PopScope(
      canPop: !syncState.isSyncing,
      child: SafeArea(
        child: SingleChildScrollView(
          key: const Key('guest-sync-sheet'),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: ExmaColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const ExmaBadgeIcon(Icons.cloud_upload_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isComplete
                              ? 'Đồng bộ hoàn tất'
                              : 'Đồng bộ hóa đơn cá nhân từ Chế độ Khách',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                            color: ExmaColors.pastelInk,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isComplete
                              ? 'Đã chuyển ${result.syncedCount} hóa đơn cá nhân vào tài khoản của bạn.'
                              : 'Phát hiện $pendingCount hóa đơn cá nhân chưa đồng bộ trên thiết bị này.',
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: ExmaColors.mutedInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (!isComplete) ...[
                ExmaCalloutCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Chỉ xuất hóa đơn cá nhân (PERSONAL): $pendingCount hóa đơn sẽ được chép sang tài khoản hiện tại.',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: ExmaColors.pastelInk,
                        ),
                      ),
                      if (alreadySyncedCount > 0) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Đã đồng bộ trước đó: $alreadySyncedCount hóa đơn (sẽ bỏ qua để tránh trùng lặp).',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: ExmaColors.mutedInk,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      const Text(
                        'Dữ liệu gốc ở Chế độ Khách sẽ được giữ nguyên, không tự xóa.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: ExmaColors.mutedInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (directCount > 0) ...[
                const SizedBox(height: 10),
                ExmaCalloutCard(
                  key: const Key('guest-sync-direct-notice'),
                  backgroundColor: ExmaColors.pastel,
                  borderColor: ExmaColors.calloutBorder,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: ExmaColors.olive,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '$directCount hóa đơn chia tiền trực tiếp (DIRECT) được giữ nguyên cục bộ ở Chế độ Khách vì bạn bè cục bộ chưa gắn tài khoản ExMa.',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: ExmaColors.olive,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (syncState.isSyncing) ...[
                const SizedBox(height: 12),
                ExmaCalloutCard(
                  key: const Key('guest-sync-progress'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Đang đồng bộ ${syncState.processedCount}/$progressTotal hóa đơn cá nhân...',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: ExmaColors.pastelInk,
                        ),
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: progressTotal > 0
                            ? (syncState.processedCount / progressTotal)
                                .clamp(0.0, 1.0)
                            : null,
                        color: ExmaColors.olive,
                        backgroundColor: ExmaColors.border,
                      ),
                    ],
                  ),
                ),
              ],
              if (displayError != null && !syncState.isSyncing) ...[
                const SizedBox(height: 12),
                ExmaCalloutCard(
                  key: const Key('guest-sync-error'),
                  backgroundColor: ExmaColors.dangerBg,
                  borderColor: ExmaColors.dangerInk.withValues(alpha: 0.25),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 18,
                        color: ExmaColors.dangerInk,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          hasFailure
                              ? 'Đồng bộ tạm dừng (${result.syncedCount} xong, ${result.failedCount} lỗi). $displayError Bạn có thể thử lại để tiếp tục đúng bước đang dở.'
                              : displayError,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: ExmaColors.dangerInk,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (isComplete) ...[
                const SizedBox(height: 12),
                ExmaCalloutCard(
                  key: const Key('guest-sync-success'),
                  backgroundColor: ExmaColors.pastel,
                  borderColor: ExmaColors.calloutBorder,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.check_circle_outline_rounded,
                        size: 18,
                        color: ExmaColors.olive,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Đã hoàn tất đồng bộ ${result.syncedCount} hóa đơn cá nhân'
                          '${result.alreadySyncedCount > 0 ? ' (${result.alreadySyncedCount} đã có sẵn trước đó)' : ''}. '
                          'Dữ liệu gốc ở Chế độ Khách vẫn được giữ nguyên.',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: ExmaColors.olive,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              if (isComplete)
                SizedBox(
                  height: 48,
                  child: FilledButton(
                    key: const Key('guest-sync-done'),
                    onPressed: () =>
                        ref.read(guestSyncControllerProvider.notifier).dismissPrompt(),
                    child: const Text('Hoàn tất'),
                  ),
                )
              else ...[
                SizedBox(
                  height: 48,
                  child: FilledButton(
                    key: const Key('guest-sync-confirm'),
                    onPressed: syncState.isSyncing
                        ? null
                        : () => ref
                            .read(guestSyncControllerProvider.notifier)
                            .syncNow(),
                    child: Text(hasFailure ? 'Thử lại' : 'Đồng bộ ngay'),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 48,
                  child: ExmaSecondaryPillButton(
                    key: const Key('guest-sync-decline'),
                    onPressed: syncState.isSyncing
                        ? null
                        : () => ref
                            .read(guestSyncControllerProvider.notifier)
                            .declinePrompt(),
                    child: const Text('Không đồng bộ'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
