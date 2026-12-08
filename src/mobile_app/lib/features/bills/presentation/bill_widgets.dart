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
        return homeRoute;
      }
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
      return null;
    case 'search':
      return segments.length >= 2 ? '/search' : homeRoute;
    case 'stats':
      return isGuest ? '/guest-home' : '/profile';
    default:
      return homeRoute;
  }
}

/// Organic sage/cream wave background painter matching the canonical Figma theme.
class ExmaWaveBackground extends StatelessWidget {
  const ExmaWaveBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return const RepaintBoundary(
      child: IgnorePointer(
        child: CustomPaint(
          painter: _ExmaWavePainter(),
          child: SizedBox.expand(),
        ),
      ),
    );
  }
}

class _ExmaWavePainter extends CustomPainter {
  const _ExmaWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..color = ExmaColors.cream,
    );

    final topSagePaint = Paint()
      ..color = ExmaColors.waveSage.withValues(alpha: 0.72)
      ..style = PaintingStyle.fill;
    final topSagePath = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, 128)
      ..cubicTo(w * 0.72, 162, w * 0.34, 92, 0, 148)
      ..close();
    canvas.drawPath(topSagePath, topSagePaint);

    final topLimePaint = Paint()
      ..color = ExmaColors.waveLime.withValues(alpha: 0.85)
      ..style = PaintingStyle.fill;
    final topLimePath = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, 72)
      ..cubicTo(w * 0.65, 118, w * 0.30, 58, 0, 96)
      ..close();
    canvas.drawPath(topLimePath, topLimePaint);

    final contourPaint = Paint()
      ..color = const Color(0xFFFAFBF5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final topContour = Path()
      ..moveTo(0, 122)
      ..cubicTo(w * 0.32, 74, w * 0.68, 134, w, 92);
    canvas.drawPath(topContour, contourPaint);

    final bottomSagePaint = Paint()
      ..color = ExmaColors.waveLime.withValues(alpha: 0.82)
      ..style = PaintingStyle.fill;
    final bottomSagePath = Path()
      ..moveTo(0, h)
      ..lineTo(w, h)
      ..lineTo(w, h - 118)
      ..cubicTo(w * 0.68, h - 156, w * 0.30, h - 78, 0, h - 126)
      ..close();
    canvas.drawPath(bottomSagePath, bottomSagePaint);

    final bottomContour = Path()
      ..moveTo(0, h - 92)
      ..cubicTo(w * 0.34, h - 54, w * 0.70, h - 122, w, h - 84);
    canvas.drawPath(bottomContour, contourPaint);
  }

  @override
  bool shouldRepaint(covariant _ExmaWavePainter oldDelegate) => false;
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
          fixedSize: const Size(40, 40),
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
      final currentPath = _resolveCurrentPath(context, router);
      if (currentPath != '/bills' &&
          currentPath != '/guest-home' &&
          currentPath != '/home' &&
          currentPath != '/profile' &&
          currentPath != '/notifications') {
        effectiveFallback = fallbackRoute ??
            resolveLogicalParentRoute(
              currentPath,
              isGuest: _resolveIsGuest(context),
            );
      }
    }

    final showBack = canPopRoute || effectiveFallback != null;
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
              onTap: () {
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
              child: Container(
                width: 38,
                height: 38,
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
                backButton!,
                const Spacer(),
                _buildHeaderActions(context),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w800,
                height: 1.15,
                letterSpacing: -0.4,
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
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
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
                      fontSize: 29,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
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
          const Positioned.fill(child: ExmaWaveBackground()),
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

/// Person/group circular avatar with deterministic soft tint matching Figma cards.
class ExmaAvatar extends StatelessWidget {
  final String name;
  final double size;

  const ExmaAvatar(this.name, {super.key, this.size = 38});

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
    final letter = trimmed.isEmpty ? '?' : trimmed.substring(0, 1).toUpperCase();
    final idx = trimmed.isEmpty
        ? 0
        : trimmed.codeUnitAt(0).abs() % _palettes.length;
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
      padding: const EdgeInsets.only(top: 12, bottom: 6),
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
              color: active ? ExmaColors.pastel : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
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
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: ExmaColors.border),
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
