import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../../shared/vnd_format.dart';
import '../application/bill_providers.dart';
import '../domain/bill_repository.dart';
export '../../../shared/vnd_format.dart';

String scopeLabel(String scope) =>
    {
      'PERSONAL': 'Cá nhân',
      'DIRECT': 'Chia trực tiếp',
      'GROUP': 'Nhóm',
    }[scope] ??
    scope;

String statusLabel(BillStatus s) => {
      BillStatus.draft: 'Bản nháp',
      BillStatus.confirmed: 'Đã xác nhận',
      BillStatus.trashed: 'Thùng rác',
      BillStatus.cancelled: 'Đã hủy',
    }[s]!;

String paymentStatusLabel(BillPaymentStatus s) => {
      BillPaymentStatus.notApplicable: 'Không tạo nợ',
      BillPaymentStatus.unpaid: 'Chưa thanh toán',
      BillPaymentStatus.inProgress: 'Đang thanh toán',
      BillPaymentStatus.paid: 'Đã thanh toán',
    }[s]!;

String claimStatusLabel(BillClaimStatus s) => {
      BillClaimStatus.none: 'Chưa mở khai phần',
      BillClaimStatus.collecting: 'Đang thu thập khai phần',
      BillClaimStatus.closed: 'Đã đóng khai phần',
    }[s]!;

String categoryLabel(ItemCategory c) => {
      ItemCategory.foodDrink: 'Ăn uống',
      ItemCategory.groceries: 'Đi chợ',
      ItemCategory.transport: 'Di chuyển',
      ItemCategory.utilities: 'Sinh hoạt',
      ItemCategory.entertainment: 'Giải trí',
      ItemCategory.shopping: 'Mua sắm',
      ItemCategory.health: 'Sức khỏe',
      ItemCategory.travel: 'Du lịch',
      ItemCategory.uncategorized: 'Chưa phân loại',
    }[c]!;

/// Formats an ISO `YYYY-MM-DD` date string into `dd/MM/yyyy` for display.
String formatDateVi(String isoDate) {
  final trimmed = isoDate.trim();
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(trimmed)) {
    return isoDate;
  }
  final parts = trimmed.split('-');
  return '${parts[2]}/${parts[1]}/${parts[0]}';
}

/// Formats an ISO-8601 UTC/local timestamp into `dd/MM/yyyy HH:mm`.
String formatDateTimeVi(String rawTimestamp) {
  final parsed = DateTime.tryParse(rawTimestamp.trim());
  if (parsed == null) return rawTimestamp;
  final local = parsed.toLocal();
  final dd = local.day.toString().padLeft(2, '0');
  final mm = local.month.toString().padLeft(2, '0');
  final yyyy = local.year.toString().padLeft(4, '0');
  final hh = local.hour.toString().padLeft(2, '0');
  final min = local.minute.toString().padLeft(2, '0');
  return '$dd/$mm/$yyyy $hh:$min';
}

/// Resolves the effective user ID, including the `'guest_0001'` fallback in Guest mode.
String? effectiveSessionUserId(SessionState session) =>
    session.userId ?? (session.isGuest ? 'guest_0001' : null);

/// Maps [ApiError] codes into friendly Vietnamese user guidance without raw `(CODE)` suffixes.
String friendlyBillApiError(ApiError error, {String? fallback}) {
  switch (error.code) {
    case 'NETWORK_ERROR':
    case 'OFFLINE':
      return 'Không có kết nối mạng. Vui lòng kiểm tra kết nối rồi thử lại.';
    case 'VERSION_CONFLICT':
      return 'Dữ liệu đã được cập nhật từ thiết bị khác. Vui lòng tải lại trước khi thao tác.';
    case 'INVALID_STATE_TRANSITION':
      if (error.message.toLowerCase().contains('claim')) {
        return 'Đợt khai phần nhóm vẫn đang mở. Vui lòng đóng thu thập khai phần trước khi chốt hóa đơn.';
      }
      return 'Trạng thái hóa đơn đã thay đổi, không thể thực hiện thao tác này.';
    case 'FORBIDDEN':
      return 'Chỉ chủ hóa đơn hoặc người có quyền mới thực hiện được thao tác này.';
    case 'NOT_FOUND':
      return 'Không tìm thấy hóa đơn hoặc dữ liệu liên quan.';
    case 'UNAUTHORIZED':
      return 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.';
    case 'INTERNAL_ERROR':
      return fallback ?? 'Máy chủ tạm thời gián đoạn. Vui lòng thử lại.';
  }
  final msg = error.message.trim();
  if (msg.isNotEmpty) return msg;
  return fallback ?? 'Không thể hoàn tất thao tác. Vui lòng thử lại.';
}

String _resolveCurrentPath(BuildContext context, GoRouter router) {
  try {
    return GoRouterState.of(context).uri.path;
  } catch (_) {
    return router.routeInformationProvider.value.uri.path;
  }
}

bool _resolveIsGuest(BuildContext context) {
  try {
    return ProviderScope.containerOf(context, listen: false)
        .read(billSessionProvider)
        .isGuest;
  } catch (_) {
    return false;
  }
}

/// Computes the logical parent route when a screen is reached via `context.go`
/// or deep link (`!Navigator.of(context).canPop()`).
String? resolveLogicalParentRoute(String path, {required bool isGuest}) {
  final normalized = path.isEmpty ? '/' : path;
  if (normalized == '/bills' ||
      normalized == '/guest-home' ||
      normalized == '/home') {
    return null;
  }
  final homeRoute = isGuest ? '/guest-home' : '/bills';
  final segments =
      normalized.split('/').where((segment) => segment.isNotEmpty).toList();
  if (segments.isEmpty) return homeRoute;

  switch (segments.first) {
    case 'bills':
      if (segments.length <= 1) return null;
      if (segments.length == 2) {
        // /bills/new, /bills/trash, /bills/:id
        return homeRoute;
      }
      // /bills/:id/edit, /bills/:id/claims, /bills/:id/cancel, /bills/:id/ocr
      final billSegment = segments[1];
      return billSegment == 'new' ? '/bills/new' : '/bills/$billSegment';
    case 'groups':
      return segments.length >= 2 ? '/groups' : '/bills';
    case 'claims':
      return '/bills';
    case 'debts':
      return '/bills';
    case 'settlements':
      return '/debts';
    case 'transfers':
      if (segments.length >= 3 && segments[2] == 'qr') {
        return '/transfers/${segments[1]}';
      }
      return '/debts';
    case 'payment-profile':
      return '/profile';
    case 'profile':
    case 'notifications':
      return '/bills';
    case 'search':
      return segments.length >= 2 ? '/search' : homeRoute;
    case 'stats':
      return isGuest ? '/guest-home' : '/profile';
    default:
      return homeRoute;
  }
}

class BillPage extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final Widget? bottom;
  final List<Widget>? actions;
  final Future<void> Function()? onRefresh;
  final String? fallbackRoute;

  const BillPage({
    super.key,
    required this.title,
    required this.children,
    this.bottom,
    this.actions,
    this.onRefresh,
    this.fallbackRoute,
  });

  @override
  Widget build(BuildContext context) {
    final canPopNavigator = Navigator.of(context).canPop();
    final allowsPop =
        ModalRoute.of(context)?.popDisposition != RoutePopDisposition.doNotPop;
    final router = GoRouter.maybeOf(context);

    String? effectiveFallback;
    if (!canPopNavigator && allowsPop && router != null) {
      final currentPath = _resolveCurrentPath(context, router);
      if (currentPath != '/bills' &&
          currentPath != '/guest-home' &&
          currentPath != '/home') {
        effectiveFallback = fallbackRoute ??
            resolveLogicalParentRoute(
              currentPath,
              isGuest: _resolveIsGuest(context),
            );
      }
    }

    Widget listView = ListView(
      physics: onRefresh != null ? const AlwaysScrollableScrollPhysics() : null,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: children,
    );
    if (onRefresh != null) {
      listView = RefreshIndicator(
        onRefresh: onRefresh!,
        child: listView,
      );
    }

    return Scaffold(
      appBar: AppBar(
        leading: effectiveFallback != null
            ? BackButton(
                key: const Key('bill-page-fallback-back'),
                onPressed: () {
                  if (ModalRoute.of(context)?.popDisposition ==
                      RoutePopDisposition.doNotPop) {
                    return;
                  }
                  router!.go(effectiveFallback!);
                },
              )
            : null,
        title: Text(title),
        actions: actions,
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: listView,
        ),
      ),
      bottomNavigationBar: bottom == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: bottom,
              ),
            ),
    );
  }
}

Widget billCard(Widget child) =>
    Card(child: Padding(padding: const EdgeInsets.all(18), child: child));

Widget amountRow(String label, int amount) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 12),
          Text(
            formatVnd(amount),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );

/// Segmented pill toggle `[ Kho hóa đơn | Thùng rác ]` matching Figma (`UI-48`, `UI-70`).
class VaultSegmentedToggle extends StatelessWidget {
  final bool isTrashSelected;
  final VoidCallback? onSelectVault;
  final VoidCallback? onSelectTrash;

  const VaultSegmentedToggle({
    super.key,
    required this.isTrashSelected,
    required this.onSelectVault,
    required this.onSelectTrash,
  });

  @override
  Widget build(BuildContext context) {
    Widget buildTab({
      required Key tabKey,
      required String label,
      required bool active,
      required VoidCallback? onTap,
    }) {
      return Expanded(
        child: GestureDetector(
          key: tabKey,
          behavior: HitTestBehavior.opaque,
          onTap: active ? null : onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            decoration: BoxDecoration(
              color: active ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
              boxShadow: active
                  ? const [
                      BoxShadow(
                        color: Color(0x12000000),
                        blurRadius: 4,
                        offset: Offset(0, 1),
                      ),
                    ]
                  : null,
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                color: ExmaColors.pastelInk,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: ExmaColors.mutedBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          buildTab(
            tabKey: const Key('segment-vault-tab'),
            label: 'Kho hóa đơn',
            active: !isTrashSelected,
            onTap: onSelectVault,
          ),
          buildTab(
            tabKey: const Key('segment-trash-tab'),
            label: 'Thùng rác',
            active: isTrashSelected,
            onTap: onSelectTrash,
          ),
        ],
      ),
    );
  }
}
