import '../../../core/network/api_error.dart';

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
