import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme.dart';
import '../../../shared/vnd_format.dart';
import '../../../shared/widgets/exma_illustrations.dart';
import '../application/bill_providers.dart';
import '../domain/bill_repository.dart';
export '../../../shared/vnd_format.dart';
export '../../../shared/widgets/exma_illustrations.dart';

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

/// Formats a [DateTime] into `dd/MM/yyyy` for Vietnamese date input fields.
String formatDateInputVi(DateTime date) {
  final dd = date.day.toString().padLeft(2, '0');
  final mm = date.month.toString().padLeft(2, '0');
  final yyyy = date.year.toString().padLeft(4, '0');
  return '$dd/$mm/$yyyy';
}

/// Parses `dd/MM/yyyy` (also tolerating `d/M/yyyy`, `dd-MM-yyyy`, or ISO
/// `YYYY-MM-DD`) and returns normalized `YYYY-MM-DD`, or `null` if invalid.
String? parseFlexibleDateToIso(String raw) {
  final s = raw.trim();
  if (s.isEmpty) return null;

  int? year;
  int? month;
  int? day;
  final isoMatch = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(s);
  if (isoMatch != null) {
    year = int.tryParse(isoMatch.group(1)!);
    month = int.tryParse(isoMatch.group(2)!);
    day = int.tryParse(isoMatch.group(3)!);
  } else {
    final viMatch = RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{4})$').firstMatch(s);
    if (viMatch != null) {
      day = int.tryParse(viMatch.group(1)!);
      month = int.tryParse(viMatch.group(2)!);
      year = int.tryParse(viMatch.group(3)!);
    }
  }
  if (year == null || month == null || day == null) return null;
  if (year < 1 ||
      month < 1 ||
      month > 12 ||
      day < 1 ||
      day > 31) {
    return null;
  }
  final dt = DateTime(year, month, day);
  if (dt.year != year || dt.month != month || dt.day != day) return null;
  final yyyy = year.toString().padLeft(4, '0');
  final mm = month.toString().padLeft(2, '0');
  final dd = day.toString().padLeft(2, '0');
  return '$yyyy-$mm-$dd';
}

/// Parses a `dd/MM/yyyy` or ISO `YYYY-MM-DD` date string into a [DateTime].
DateTime? tryParseFlexibleDate(String raw) {
  final iso = parseFlexibleDateToIso(raw);
  if (iso == null) return null;
  return DateTime.tryParse(iso);
}

/// Match the four-digit year range supported by the API's calendar dates.
Future<DateTime?> pickBillDate(BuildContext context, String value) {
  return showDatePicker(
    context: context,
    initialDate: tryParseFlexibleDate(value) ?? DateTime.now(),
    firstDate: DateTime(1),
    lastDate: DateTime(9999, 12, 31),
  );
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
      final lower = error.message.toLowerCase();
      if (lower.contains('claim') ||
          lower.contains('khai phần') ||
          lower.contains('đề nghị')) {
        return error.message.trim().isNotEmpty &&
                (lower.contains('khai phần') || lower.contains('đề nghị'))
            ? error.message
            : 'Đợt khai phần nhóm vẫn đang mở. Vui lòng đóng thu thập khai phần trước khi chốt hóa đơn.';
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

final _syntheticUuidEmailPattern = RegExp(r'^[0-9a-fA-F-]{32,}@');
final _asciiEnglishErrorPattern = RegExp(
  r'^(Not found|Forbidden|Unauthorized|Conflict|Internal|Invalid|User not found|No claims|Claims still open)',
  caseSensitive: false,
);

/// Returns `true` when [email] looks like a synthetic `<uuid>@...` placeholder
/// rather than a real user-facing email address.
bool isSyntheticUuidEmail(String email) {
  final trimmed = email.trim();
  if (trimmed.isEmpty) return false;
  return _syntheticUuidEmailPattern.hasMatch(trimmed);
}

/// Formats an ISO-8601 date or timestamp (`2026-11-15T09:00:00Z`) to `dd/MM/yyyy`.
String? formatGroupShortDate(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  final parsed = DateTime.tryParse(trimmed);
  if (parsed != null) {
    final local = parsed.toLocal();
    final dd = local.day.toString().padLeft(2, '0');
    final mm = local.month.toString().padLeft(2, '0');
    final yyyy = local.year.toString().padLeft(4, '0');
    return '$dd/$mm/$yyyy';
  }
  if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(trimmed)) {
    final parts = trimmed.split('-');
    return '${parts[2]}/${parts[1]}/${parts[0]}';
  }
  return null;
}

/// Maps [ApiError] to clear Vietnamese user copy without raw `(${e.code})` suffixes.
String formatGroupApiError(
  ApiError e, {
  bool forInvite = false,
  bool forClaimSubmit = false,
  String fallback = 'Không thể thực hiện thao tác lúc này. Vui lòng thử lại.',
}) {
  switch (e.code) {
    case 'NETWORK_ERROR':
    case 'OFFLINE':
      return 'Không có kết nối mạng. Vui lòng kiểm tra kết nối và thử lại.';
    case 'ALREADY_MEMBER':
      return 'Người dùng này đã là thành viên của nhóm.';
    case 'CONTENT_VERSION_CONFLICT':
      return forClaimSubmit
          ? 'Hóa đơn vừa được cập nhật món hoặc giá. Đã tải lại danh sách mới — vui lòng kiểm tra và gửi lại.'
          : 'Nội dung hóa đơn vừa thay đổi. Đã tải lại phiên bản mới nhất — vui lòng thử lại.';
    case 'VERSION_CONFLICT':
      return 'Dữ liệu vừa được cập nhật ở nơi khác. Đã tải lại phiên bản mới nhất — vui lòng kiểm tra lại.';
    case 'INVALID_STATE_TRANSITION':
      if (forClaimSubmit) {
        return 'Đợt chọn món đã đóng hoặc hóa đơn không còn ở trạng thái nháp.';
      }
      break;
    case 'NOT_FOUND':
      if (forInvite) {
        return 'Chưa tìm thấy tài khoản đã xác minh với email này.';
      }
      break;
    case 'FORBIDDEN':
      if (_asciiEnglishErrorPattern.hasMatch(e.message.trim())) {
        return 'Bạn không có quyền thực hiện thao tác này.';
      }
      break;
    case 'MEMBER_HAS_OPEN_DEBT':
      return 'Không thể rời/gỡ thành viên khi vẫn còn công nợ chưa tất toán trong nhóm.';
    case 'MEMBER_IN_ACTIVE_SETTLEMENT':
      return 'Thành viên đang có khoản chuyển chưa hoàn tất trong đợt tất toán của nhóm.';
    case 'OWNER_CANNOT_LEAVE':
      return 'Chủ nhóm không thể rời nhóm khi vẫn còn thành viên khác.';
    case 'CANNOT_REMOVE_OWNER':
      return 'Không thể gỡ chủ nhóm khỏi nhóm.';
  }

  final msg = e.message.trim();
  if (msg.isEmpty || _asciiEnglishErrorPattern.hasMatch(msg)) {
    return fallback;
  }
  return msg;
}

/// Returns a clean user-facing Vietnamese error message without raw API error codes.
String friendlySearchStatsError(Object error, {required String fallback}) {
  if (error is ApiError && error.message.trim().isNotEmpty) {
    return error.message
        .replaceAll(RegExp(r'\s*\([A-Z0-9_]+\)\s*$'), '')
        .trim();
  }
  return fallback;
}

/// Home route respecting Guest Offline vs Authenticated mode.
String searchStatsHomeRoute(SessionState session) =>
    session.isGuest ? '/guest-home' : '/bills';

/// Checks whether the current route stack can pop safely.
bool canPopRoute(BuildContext context) =>
    GoRouter.maybeOf(context)?.canPop() ?? Navigator.of(context).canPop();

/// Pops when possible, otherwise navigates to [fallbackRoute] without trapping the user.
void popOrGo(BuildContext context, String fallbackRoute) {
  if (canPopRoute(context)) {
    context.pop();
  } else {
    context.go(fallbackRoute);
  }
}

String _resolveCurrentPath(GoRouter router) {
  // Read router state directly instead of GoRouterState.of(context) to avoid a
  // go_router 14.8.1 ShellRoute infinite loop during closing/pop transitions.
  final delegatePath = router.routerDelegate.currentConfiguration.uri.path;
  if (delegatePath.isNotEmpty) {
    return delegatePath;
  }
  return router.routeInformationProvider.value.uri.path;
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
  if ((normalized == '/bills' && !isGuest) ||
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
      if (segments.length <= 1) return isGuest ? '/guest-home' : null;
      if (segments.length == 2) {
        return homeRoute;
      }
      final billSegment = segments[1];
      return billSegment == 'new' ? '/bills/new' : '/bills/$billSegment';
    case 'groups':
      return segments.length >= 2 ? '/groups' : '/bills';
    case 'claims':
      return '/bills';
    case 'debts':
      if (segments.length >= 2) return '/debts';
      return isGuest ? '/guest-home' : '/bills';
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
      return null;
    case 'notifications':
      return '/home';
    case 'search':
      return segments.length >= 2 ? '/search' : homeRoute;
    case 'stats':
      return isGuest ? '/guest-home' : '/profile';
    default:
      return homeRoute;
  }
}

/// Visual backdrop variants matching Figma's layered topographic sage hills
/// and concentric contour rings (`UI-04`, `UI-40`, `UI-48`, `UI-64`).
enum ExmaWaveVariant { hills, topRightRings, bottomRings }

/// Organic sage/cream topographic wave background painter matching Figma.
class ExmaWaveBackground extends StatelessWidget {
  final ExmaWaveVariant variant;

  const ExmaWaveBackground({
    super.key,
    this.variant = ExmaWaveVariant.hills,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: IgnorePointer(
        child: CustomPaint(
          painter: _ExmaWavePainter(variant: variant),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _ExmaWavePainter extends CustomPainter {
  final ExmaWaveVariant variant;

  const _ExmaWavePainter({required this.variant});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..color = ExmaColors.cream,
    );

    final contourPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.78)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.35;

    final softContourPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.52)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15;

    switch (variant) {
      case ExmaWaveVariant.hills:
        // Top-right layered sage/lime hills + parallel white contour lines
        final topMidHill = Path()
          ..moveTo(w * 0.14, 0)
          ..lineTo(w, 0)
          ..lineTo(w, 128)
          ..cubicTo(w * 0.78, 148, w * 0.42, 62, w * 0.14, 0)
          ..close();
        canvas.drawPath(
          topMidHill,
          Paint()..color = ExmaColors.waveLime.withValues(alpha: 0.85),
        );

        final topRightSage = Path()
          ..moveTo(w * 0.48, 0)
          ..lineTo(w, 0)
          ..lineTo(w, 108)
          ..cubicTo(w * 0.82, 118, w * 0.62, 54, w * 0.48, 0)
          ..close();
        canvas.drawPath(
          topRightSage,
          Paint()..color = ExmaColors.waveSage.withValues(alpha: 0.68),
        );

        final topLeftTint = Path()
          ..moveTo(0, 0)
          ..lineTo(w * 0.46, 0)
          ..cubicTo(w * 0.34, 48, w * 0.16, 76, 0, 96)
          ..close();
        canvas.drawPath(
          topLeftTint,
          Paint()..color = ExmaColors.waveMid.withValues(alpha: 0.55),
        );

        canvas.drawPath(
          Path()
            ..moveTo(0, 86)
            ..cubicTo(w * 0.28, 34, w * 0.68, 124, w, 82),
          contourPaint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(w * 0.08, 0)
            ..cubicTo(w * 0.34, 62, w * 0.72, 140, w, 102),
          softContourPaint,
        );

        // Bottom layered organic sage hills + crisp contour lines (`UI-04`, `UI-48`)
        final bottomLime = Path()
          ..moveTo(0, h)
          ..lineTo(w, h)
          ..lineTo(w, h - 108)
          ..cubicTo(w * 0.70, h - 166, w * 0.28, h - 76, 0, h - 122)
          ..close();
        canvas.drawPath(
          bottomLime,
          Paint()..color = ExmaColors.waveMid.withValues(alpha: 0.82),
        );

        final bottomSage = Path()
          ..moveTo(0, h)
          ..lineTo(w, h)
          ..lineTo(w, h - 156)
          ..cubicTo(w * 0.76, h - 190, w * 0.48, h - 98, 0, h - 86)
          ..close();
        canvas.drawPath(
          bottomSage,
          Paint()..color = ExmaColors.waveSage.withValues(alpha: 0.72),
        );

        canvas.drawPath(
          Path()
            ..moveTo(0, h - 104)
            ..cubicTo(w * 0.36, h - 72, w * 0.68, h - 154, w, h - 120),
          contourPaint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(0, h - 74)
            ..cubicTo(w * 0.38, h - 42, w * 0.72, h - 128, w, h - 92),
          contourPaint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(w * 0.14, h)
            ..cubicTo(w * 0.45, h - 48, w * 0.76, h - 98, w, h - 66),
          softContourPaint,
        );

      case ExmaWaveVariant.topRightRings:
        // Soft concentric sage rings at top right (`UI-40` Notifications)
        final ringCenter = Offset(w * 0.86, 62);
        canvas.drawCircle(
          ringCenter,
          w * 0.44,
          Paint()..color = ExmaColors.waveLime.withValues(alpha: 0.78),
        );
        canvas.drawCircle(
          ringCenter,
          w * 0.34,
          Paint()..color = ExmaColors.waveSage.withValues(alpha: 0.48),
        );
        for (final r in [w * 0.23, w * 0.33, w * 0.43]) {
          canvas.drawCircle(ringCenter, r, contourPaint);
        }

        // Gentle bottom hills
        final bottomHill = Path()
          ..moveTo(0, h)
          ..lineTo(w, h)
          ..lineTo(w, h - 110)
          ..cubicTo(w * 0.68, h - 148, w * 0.30, h - 74, 0, h - 108)
          ..close();
        canvas.drawPath(
          bottomHill,
          Paint()..color = ExmaColors.waveMid.withValues(alpha: 0.72),
        );
        canvas.drawPath(
          Path()
            ..moveTo(0, h - 88)
            ..cubicTo(w * 0.32, h - 54, w * 0.68, h - 122, w, h - 84),
          contourPaint,
        );

      case ExmaWaveVariant.bottomRings:
        // Subtle top hill
        final topBand = Path()
          ..moveTo(0, 0)
          ..lineTo(w, 0)
          ..lineTo(w, 78)
          ..cubicTo(w * 0.65, 112, w * 0.32, 54, 0, 88)
          ..close();
        canvas.drawPath(
          topBand,
          Paint()..color = ExmaColors.waveLime.withValues(alpha: 0.76),
        );
        canvas.drawPath(
          Path()
            ..moveTo(0, 74)
            ..cubicTo(w * 0.34, 46, w * 0.68, 98, w, 66),
          softContourPaint,
        );

        // Large centered concentric sage dome at bottom (`UI-64` Profile)
        final domeCenter = Offset(w * 0.62, h + 24);
        canvas.drawCircle(
          domeCenter,
          w * 0.56,
          Paint()..color = ExmaColors.waveLime.withValues(alpha: 0.84),
        );
        canvas.drawCircle(
          domeCenter,
          w * 0.44,
          Paint()..color = ExmaColors.waveSage.withValues(alpha: 0.55),
        );
        for (final r in [w * 0.30, w * 0.41, w * 0.52]) {
          canvas.drawCircle(domeCenter, r, contourPaint);
        }
    }
  }

  @override
  bool shouldRepaint(covariant _ExmaWavePainter oldDelegate) =>
      oldDelegate.variant != variant;
}

class BillPage extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final Widget? bottom;
  final List<Widget>? actions;
  final Future<void> Function()? onRefresh;
  final String? fallbackRoute;
  final Key? fallbackBackKey;
  final bool showBackLabel;
  final VoidCallback? onBack;
  final ExmaWaveVariant waveVariant;

  const BillPage({
    super.key,
    required this.title,
    this.subtitle,
    required this.children,
    this.bottom,
    this.actions,
    this.onRefresh,
    this.fallbackRoute,
    this.fallbackBackKey,
    this.showBackLabel = true,
    this.onBack,
    this.waveVariant = ExmaWaveVariant.hills,
  });

  Widget _buildHeaderActions(BuildContext context) {
    final actionWidgets = actions;
    if (actionWidgets == null || actionWidgets.isEmpty) {
      return const SizedBox.shrink();
    }
    return IconButtonTheme(
      data: IconButtonThemeData(
        style: IconButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: ExmaColors.pastelInk,
          minimumSize: const Size(48, 48),
          fixedSize: const Size(48, 48),
          padding: EdgeInsets.zero,
          shape: const CircleBorder(
            side: BorderSide(color: ExmaColors.border),
          ),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < actionWidgets.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            actionWidgets[i],
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canPopNavigator = Navigator.of(context).canPop();
    final router = GoRouter.maybeOf(context);
    final canPopRoute = canPopNavigator || (router?.canPop() ?? false);
    final allowsPop =
        ModalRoute.of(context)?.popDisposition != RoutePopDisposition.doNotPop;

    String? effectiveFallback;
    if (!canPopRoute && allowsPop && router != null) {
      final currentPath = _resolveCurrentPath(router);
      final isGuest = _resolveIsGuest(context);
      if ((currentPath != '/bills' || isGuest) &&
          currentPath != '/guest-home' &&
          currentPath != '/home' &&
          currentPath != '/profile' &&
          (currentPath != '/debts' || isGuest)) {
        effectiveFallback = fallbackRoute ??
            resolveLogicalParentRoute(
              currentPath,
              isGuest: isGuest,
            );
      }
    }

    final showBack = onBack != null || canPopRoute || effectiveFallback != null;
    final Widget? backButton = !showBack
        ? null
        : Tooltip(
            message: canPopRoute
                ? MaterialLocalizations.of(context).backButtonTooltip
                : 'Quay lại',
            child: InkWell(
              key: canPopRoute
                  ? null
                  : (fallbackBackKey ?? const Key('bill-page-fallback-back')),
              borderRadius: BorderRadius.circular(999),
              onTap: onBack ?? () {
                if (canPopNavigator) {
                  Navigator.of(context).maybePop();
                  return;
                }
                if (ModalRoute.of(context)?.popDisposition ==
                    RoutePopDisposition.doNotPop) {
                  return;
                }
                if (router != null && router.canPop()) {
                  router.pop();
                  return;
                }
                router!.go(effectiveFallback!);
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.only(right: 8, top: 4, bottom: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: ExmaColors.pastel,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: ExmaColors.calloutBorder,
                          ),
                        ),
                        child: const Icon(
                          Icons.arrow_back_rounded,
                          size: 20,
                          color: ExmaColors.olive,
                        ),
                      ),
                      if (showBackLabel) ...[
                        const SizedBox(width: 8),
                        const Flexible(
                          child: Text(
                            'Quay lại',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: ExmaColors.olive,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );

    final Widget header;
    if (showBack) {
      header = Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: backButton!,
                  ),
                ),
                if (actions != null && actions!.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  _buildHeaderActions(context),
                ],
              ],
            ),
            const SizedBox(height: 6),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 26.5,
                fontWeight: FontWeight.w800,
                height: 1.15,
                letterSpacing: -0.45,
                color: ExmaColors.pastelInk,
              ),
            ),
            if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                subtitle!,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: ExmaColors.mutedInk,
                ),
              ),
            ],
          ],
        ),
      );
    } else {
      header = Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 29.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.55,
                      color: ExmaColors.pastelInk,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _buildHeaderActions(context),
              ],
            ),
            if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                subtitle!,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: ExmaColors.mutedInk,
                ),
              ),
            ],
          ],
        ),
      );
    }

    Widget listView = ListView(
      physics: onRefresh != null ? const AlwaysScrollableScrollPhysics() : null,
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      children: children,
    );
    if (onRefresh != null) {
      listView = RefreshIndicator(
        onRefresh: onRefresh!,
        child: listView,
      );
    }

    return Scaffold(
      backgroundColor: ExmaColors.cream,
      body: Stack(
        children: [
          Positioned.fill(child: ExmaWaveBackground(variant: waveVariant)),
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    header,
                    Expanded(child: listView),
                    if (bottom != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                        child: bottom,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget billCard(Widget child) =>
    Card(child: Padding(padding: const EdgeInsets.all(16), child: child));

Widget amountRow(String label, int amount) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: ExmaColors.mutedInk),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            formatVnd(amount),
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: ExmaColors.pastelInk,
              fontFeatures: exmaTabularFigures,
            ),
          ),
        ],
      ),
    );

/// Rounded-square `#ECF2C4` 40×40 icon badge matching Figma list rows.
class ExmaBadgeIcon extends StatelessWidget {
  final IconData icon;
  final Color? backgroundColor;
  final Color? iconColor;
  final double size;

  const ExmaBadgeIcon(
    this.icon, {
    super.key,
    this.backgroundColor,
    this.iconColor,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor ?? ExmaColors.pastel,
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Icon(
        icon,
        size: size * 0.52,
        color: iconColor ?? ExmaColors.olive,
      ),
    );
  }
}

/// Person/group circular avatar matching Figma illustrated character badges (`UI-48`, `UI-64`).
class ExmaAvatar extends StatelessWidget {
  final String name;
  final double size;
  final bool illustrated;

  const ExmaAvatar(
    this.name, {
    super.key,
    this.size = 38,
    this.illustrated = true,
  });

  static const _palettes = [
    (Color(0xFFECF2C4), Color(0xFF3F4B25)),
    (Color(0xFFE7EFFA), Color(0xFF284B70)),
    (Color(0xFFF6EFE0), Color(0xFF6B4C1E)),
    (Color(0xFFEAF3E6), Color(0xFF2D5930)),
    (Color(0xFFFCEBE6), Color(0xFF7D2E1D)),
  ];

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    if (illustrated) {
      return Semantics(
        label: trimmed.isEmpty ? 'Ảnh đại diện' : trimmed,
        child: RepaintBoundary(
          child: SizedBox(
            width: size,
            height: size,
            child: CustomPaint(
              painter: ExmaCharacterAvatarPainter(seedText: trimmed),
            ),
          ),
        ),
      );
    }
    final letter = trimmed.isEmpty ? '?' : trimmed.substring(0, 1).toUpperCase();
    final idx =
        trimmed.isEmpty ? 0 : trimmed.codeUnitAt(0).abs() % _palettes.length;
    final (bg, fg) = _palettes[idx];
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Text(
        letter,
        style: TextStyle(
          color: fg,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.42,
        ),
      ),
    );
  }
}

/// Date-grouped white card with left dark-olive vertical bar and 1px dividers (`UI-48`).
class ExmaAccentGroupCard extends StatelessWidget {
  final List<Widget> children;

  const ExmaAccentGroupCard({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: ExmaColors.border),
        ),
        child: Stack(
          children: [
            const Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 4,
              child: ColoredBox(color: ExmaColors.olive),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < children.length; i++) ...[
                    if (i > 0)
                      const Divider(
                        height: 1,
                        thickness: 1,
                        color: ExmaColors.divider,
                        indent: 14,
                        endIndent: 14,
                      ),
                    children[i],
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Soft lime-pastel callout banner matching Figma callouts (`UI-09`, `UI-13`, `UI-29`, `UI-64`).
class ExmaCalloutCard extends StatelessWidget {
  final String? title;
  final Widget child;
  final bool accentBar;
  final Color? backgroundColor;
  final Color? borderColor;

  const ExmaCalloutCard({
    super.key,
    this.title,
    required this.child,
    this.accentBar = false,
    this.backgroundColor,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ?? ExmaColors.calloutBg;
    final border = borderColor ?? ExmaColors.calloutBorder;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Material(
        color: bg,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: border),
        ),
        child: Stack(
          children: [
            if (accentBar)
              const Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 4,
                child: ColoredBox(color: ExmaColors.olive),
              ),
            Padding(
              padding: EdgeInsets.fromLTRB(accentBar ? 18 : 16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (title != null) ...[
                    Text(
                      title!,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: ExmaColors.olive,
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                  child,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// White rounded input container wrapping a borderless [TextField] / [DropdownButtonFormField].
class ExmaFieldCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;

  const ExmaFieldCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ExmaColors.border),
      ),
      child: child,
    );
  }
}

/// Uppercase tracked section header matching Figma section labels.
class ExmaSectionLabel extends StatelessWidget {
  final String text;
  const ExmaSectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          letterSpacing: 0.55,
          fontWeight: FontWeight.w800,
          color: ExmaColors.olive,
        ),
      ),
    );
  }
}

/// Compact rounded pill status badge.
class ExmaPillBadge extends StatelessWidget {
  final String label;
  final Color? backgroundColor;
  final Color? textColor;

  const ExmaPillBadge(
    this.label, {
    super.key,
    this.backgroundColor,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor ?? ExmaColors.pastel,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: textColor ?? ExmaColors.olive,
        ),
      ),
    );
  }
}

/// 3-segment Figma capsule step bar for multi-step flows.
class ExmaStepProgressBar extends StatelessWidget {
  final int currentStep;
  final int totalSteps;

  const ExmaStepProgressBar({
    super.key,
    required this.currentStep,
    this.totalSteps = 3,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < totalSteps; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 6,
              decoration: BoxDecoration(
                color: i <= currentStep ? ExmaColors.olive : ExmaColors.mutedBg,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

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
              borderRadius: BorderRadius.circular(14),
              boxShadow: active
                  ? [
                      BoxShadow(
                        color: ExmaColors.olive.withValues(alpha: 0.06),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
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
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                color: active ? ExmaColors.pastelInk : ExmaColors.mutedInk,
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
        borderRadius: BorderRadius.circular(18),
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
