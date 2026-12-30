import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../app/theme.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/domain/bill_repository.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../../settlement/application/settlement_providers.dart';
import '../../settlement/domain/settlement_models.dart';
import '../application/group_providers.dart';
import '../domain/group_models.dart';

/// Group detail screen (`FE-K1`):
/// - Default tab `Chi tiêu & Công nợ`: group bill/debt shortcuts, debt summary,
///   and group bills list.
/// - `Thành viên` tab: member roster (with `Gỡ` tucked into `⋮` menu for owners),
///   owner-only 8-char invite-code generator + copy, group edit, email invites,
///   and non-owner `Rời nhóm`.
class GroupDetailScreen extends ConsumerStatefulWidget {
  final String groupId;
  final DateTime Function()? nowProvider;
  const GroupDetailScreen({
    super.key,
    required this.groupId,
    this.nowProvider,
  });

  @override
  ConsumerState<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends ConsumerState<GroupDetailScreen> {
  final _inviteEmailCtrl = TextEditingController();
  final Map<String, String> _invitedEmailsByInvId = {};
  final Map<String, String> _invitedEmailsByUserId = {};
  int _selectedTab = 0; // 0 = Chi tiêu & Công nợ, 1 = Thành viên
  int _sessionGeneration = 0;
  int _inviteCodeRequestSeq = 0;
  bool _sendingInvite = false;
  bool _savingInfo = false;
  bool _leavingGroup = false;
  bool _generatingInviteCode = false;
  String? _removingMemberId;
  bool _showEditForm = false;
  String? _pendingInviteKey;
  String? _pendingSaveInfoKey;
  String? _pendingInviteCodeKey;
  GroupInviteCodeDto? _inviteCode;
  String? _inviteCodeOwnerId;
  String? _inviteCodeError;
  final _editNameCtrl = TextEditingController();
  final _editDescCtrl = TextEditingController();
  String? _statusMessage;
  String? _statusOwnerId;
  bool _isError = false;

  DateTime _nowUtc() => (widget.nowProvider?.call() ?? DateTime.now()).toUtc();

  bool get _anyBusy =>
      _sendingInvite ||
      _savingInfo ||
      _leavingGroup ||
      _generatingInviteCode ||
      _removingMemberId != null;

  bool _shouldRetainIdempotencyKey(ApiError e) =>
      e.code == 'IDEMPOTENCY_IN_PROGRESS' ||
      e.code == 'NETWORK_ERROR' ||
      e.code == 'OFFLINE' ||
      e.statusCode == 408 ||
      (e.statusCode != null && e.statusCode! >= 500);

  bool _didSessionChange(SessionState? prev, SessionState next) {
    if (prev == null) return false;
    return prev.mode != next.mode ||
        prev.userId != next.userId ||
        prev.scopeNamespace != next.scopeNamespace ||
        prev.sessionExpired != next.sessionExpired;
  }

  void _resetSessionScopedState({bool resetTab = false}) {
    _sessionGeneration++;
    _inviteCodeRequestSeq++;
    if (resetTab) _selectedTab = 0;
    _sendingInvite = false;
    _savingInfo = false;
    _leavingGroup = false;
    _generatingInviteCode = false;
    _removingMemberId = null;
    _showEditForm = false;
    _pendingInviteKey = null;
    _pendingSaveInfoKey = null;
    _pendingInviteCodeKey = null;
    _inviteCode = null;
    _inviteCodeOwnerId = null;
    _inviteCodeError = null;
    _statusMessage = null;
    _statusOwnerId = null;
    _isError = false;
    _invitedEmailsByInvId.clear();
    _invitedEmailsByUserId.clear();
    _inviteEmailCtrl.clear();
    _editNameCtrl.clear();
    _editDescCtrl.clear();
    if (mounted) {
      ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    }
  }

  @override
  void didUpdateWidget(covariant GroupDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.groupId != widget.groupId) {
      _resetSessionScopedState(resetTab: true);
    }
  }

  @override
  void dispose() {
    _inviteEmailCtrl.dispose();
    _editNameCtrl.dispose();
    _editDescCtrl.dispose();
    super.dispose();
  }

  DebtsQueryArgs get _groupDebtsArgs => (
        scope: 'GROUP',
        groupId: widget.groupId,
        counterpartyId: null,
      );

  Future<void> _refreshGroup() async {
    ref.invalidate(groupDetailProvider(widget.groupId));
    ref.invalidate(groupBillsProvider(widget.groupId));
    ref.invalidate(groupsListProvider);
    ref.invalidate(unfilteredBillListProvider);
    ref.invalidate(debtsSummaryProvider(_groupDebtsArgs));
    try {
      await ref.read(groupDetailProvider(widget.groupId).future);
    } catch (_) {}
  }

  bool _isSameActiveUser(String expectedUserId, {String? expectedNamespace}) {
    final current = ref.read(billSessionProvider);
    return current.isAuthenticated &&
        !current.sessionExpired &&
        current.userId == expectedUserId &&
        (expectedNamespace == null ||
            current.scopeNamespace == expectedNamespace);
  }

  String _formatInviteCodeError(ApiError e) {
    if (e.statusCode == 403 || e.code == 'FORBIDDEN') {
      return 'Chỉ chủ nhóm mới có quyền tạo mã mời nhóm.';
    }
    if (e.code == 'GROUP_ARCHIVED') {
      return 'Nhóm đã được lưu trữ, không thể tạo mã mời.';
    }
    if (e.code == 'INVITE_CODE_GENERATION_FAILED') {
      return 'Không thể tạo mã mời nhóm lúc này. Vui lòng thử lại.';
    }
    return formatGroupApiError(
      e,
      fallback: 'Không thể tạo mã mời nhóm lúc này.',
    );
  }

  Future<void> _generateInviteCode(GroupDetailDto group) async {
    if (_anyBusy) return;
    final session = ref.read(billSessionProvider);
    if (!session.isAuthenticated ||
        session.sessionExpired ||
        session.userId == null ||
        session.userId!.isEmpty ||
        group.id != widget.groupId) {
      return;
    }
    if (session.userId != group.ownerId) {
      setState(() {
        _inviteCodeError = 'Chỉ chủ nhóm mới có quyền tạo mã mời nhóm.';
        _statusMessage = _inviteCodeError;
        _statusOwnerId = session.userId;
        _isError = true;
      });
      return;
    }
    ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    final expectedGen = _sessionGeneration;
    final expectedSeq = ++_inviteCodeRequestSeq;
    final expectedUserId = session.userId!;
    final expectedNamespace = session.scopeNamespace;
    final expectedGroupId = group.id;
    final key = _pendingInviteCodeKey ?? const Uuid().v4();
    setState(() {
      _generatingInviteCode = true;
      _pendingInviteCodeKey = key;
      _inviteCodeError = null;
      _statusMessage = null;
      _statusOwnerId = null;
      _isError = false;
    });
    try {
      final result =
          await ref.read(groupRepositoryProvider).getOrCreateInviteCode(
                expectedGroupId,
                idempotencyKey: key,
              );
      if (!mounted ||
          expectedGen != _sessionGeneration ||
          expectedSeq != _inviteCodeRequestSeq ||
          widget.groupId != expectedGroupId) {
        return;
      }
      _pendingInviteCodeKey = null;
      final currentSession = ref.read(billSessionProvider);
      if (!currentSession.isAuthenticated ||
          currentSession.sessionExpired ||
          currentSession.userId != expectedUserId ||
          currentSession.scopeNamespace != expectedNamespace ||
          currentSession.userId != group.ownerId) {
        setState(() {
          _generatingInviteCode = false;
          _inviteCode = null;
          _inviteCodeOwnerId = null;
          _inviteCodeError = null;
          _statusMessage = null;
          _statusOwnerId = null;
        });
        return;
      }
      if (result.groupId != expectedGroupId || result.code.isEmpty) {
        setState(() {
          _generatingInviteCode = false;
          _inviteCode = null;
          _inviteCodeOwnerId = null;
          _inviteCodeError = 'Mã mời nhóm trả về không khớp. Vui lòng thử lại.';
          _statusMessage = _inviteCodeError;
          _statusOwnerId = expectedUserId;
          _isError = true;
        });
        return;
      }
      if (result.isExpiredAt(_nowUtc())) {
        setState(() {
          _generatingInviteCode = false;
          _inviteCode = null;
          _inviteCodeOwnerId = null;
          _inviteCodeError = 'Mã mời nhóm đã hết hạn. Vui lòng tạo mã mới.';
          _statusMessage = _inviteCodeError;
          _statusOwnerId = expectedUserId;
          _isError = true;
        });
        return;
      }
      setState(() {
        _generatingInviteCode = false;
        _inviteCode = result;
        _inviteCodeOwnerId = expectedUserId;
        _inviteCodeError = null;
        _statusMessage = 'Đã sẵn sàng mã mời nhóm.';
        _statusOwnerId = expectedUserId;
        _isError = false;
      });
    } on NetworkUncertainException catch (e) {
      if (!mounted ||
          expectedGen != _sessionGeneration ||
          expectedSeq != _inviteCodeRequestSeq ||
          widget.groupId != expectedGroupId ||
          !_isSameActiveUser(
            expectedUserId,
            expectedNamespace: expectedNamespace,
          )) {
        return;
      }
      setState(() {
        _generatingInviteCode = false;
        _inviteCodeError = e.message;
        _statusMessage = e.message;
        _statusOwnerId = expectedUserId;
        _isError = true;
      });
    } on ApiError catch (e) {
      if (!mounted ||
          expectedGen != _sessionGeneration ||
          expectedSeq != _inviteCodeRequestSeq ||
          widget.groupId != expectedGroupId ||
          !_isSameActiveUser(
            expectedUserId,
            expectedNamespace: expectedNamespace,
          )) {
        return;
      }
      if (!_shouldRetainIdempotencyKey(e)) {
        _pendingInviteCodeKey = null;
      }
      if (e.statusCode == 404) {
        ref.invalidate(groupsListProvider);
        ref.invalidate(groupDetailProvider(expectedGroupId));
        ref.invalidate(groupBillsProvider(expectedGroupId));
        ref.invalidate(billListProvider);
        ref.invalidate(unfilteredBillListProvider);
        ref.invalidate(debtsSummaryProvider);
        ref.invalidate(myPersonalDebtsProvider);
      } else if (e.statusCode == 403) {
        ref.invalidate(groupDetailProvider(expectedGroupId));
      }
      final msg = _formatInviteCodeError(e);
      setState(() {
        _generatingInviteCode = false;
        _inviteCodeError = msg;
        _statusMessage = msg;
        _statusOwnerId = expectedUserId;
        _isError = true;
      });
    } catch (_) {
      if (!mounted ||
          expectedGen != _sessionGeneration ||
          expectedSeq != _inviteCodeRequestSeq ||
          widget.groupId != expectedGroupId ||
          !_isSameActiveUser(
            expectedUserId,
            expectedNamespace: expectedNamespace,
          )) {
        return;
      }
      _pendingInviteCodeKey = null;
      const msg = 'Không thể tạo mã mời nhóm lúc này.';
      setState(() {
        _generatingInviteCode = false;
        _inviteCodeError = msg;
        _statusMessage = msg;
        _statusOwnerId = expectedUserId;
        _isError = true;
      });
    }
  }

  Future<void> _copyInviteCode(
    GroupDetailDto group,
    GroupInviteCodeDto inviteCode,
  ) async {
    final session = ref.read(billSessionProvider);
    final expectedGen = _sessionGeneration;
    if (!session.isAuthenticated ||
        session.sessionExpired ||
        session.userId == null ||
        session.userId != group.ownerId ||
        _inviteCodeOwnerId != session.userId ||
        inviteCode.groupId != widget.groupId) {
      setState(() {
        _inviteCode = null;
        _inviteCodeOwnerId = null;
      });
      return;
    }
    if (inviteCode.isExpiredAt(_nowUtc())) {
      setState(() {
        _inviteCode = null;
        _inviteCodeOwnerId = null;
        _inviteCodeError = 'Mã mời nhóm đã hết hạn. Vui lòng tạo mã mới.';
        _statusMessage = _inviteCodeError;
        _statusOwnerId = session.userId;
        _isError = true;
      });
      return;
    }
    await Clipboard.setData(ClipboardData(text: inviteCode.code));
    if (!mounted || expectedGen != _sessionGeneration) return;
    final currentSession = ref.read(billSessionProvider);
    if (!currentSession.isAuthenticated ||
        currentSession.sessionExpired ||
        currentSession.userId != session.userId) {
      return;
    }
    setState(() {
      _statusMessage = 'Đã sao chép mã mời nhóm.';
      _statusOwnerId = currentSession.userId;
      _isError = false;
    });
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      const SnackBar(content: Text('Đã sao chép mã mời nhóm.')),
    );
  }

  Future<void> _sendInvitation(GroupDetailDto group) async {
    if (_anyBusy) return;
    final session = ref.read(billSessionProvider);
    if (!session.isAuthenticated ||
        session.sessionExpired ||
        session.userId == null ||
        session.userId != group.ownerId) {
      return;
    }
    final email = _inviteEmailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() {
        _statusMessage = 'Vui lòng nhập email hợp lệ để gửi lời mời.';
        _statusOwnerId = session.userId;
        _isError = true;
      });
      return;
    }
    final expectedGen = _sessionGeneration;
    final expectedUserId = session.userId!;
    final key = _pendingInviteKey ?? const Uuid().v4();
    setState(() {
      _sendingInvite = true;
      _pendingInviteKey = key;
      _statusMessage = null;
      _statusOwnerId = null;
      _isError = false;
    });
    try {
      final createdInv = await ref.read(groupRepositoryProvider).inviteMember(
            group.id,
            email: email,
            idempotencyKey: key,
          );
      if (!mounted ||
          expectedGen != _sessionGeneration ||
          !_isSameActiveUser(expectedUserId)) {
        return;
      }
      _pendingInviteKey = null;
      final normalized = email.toLowerCase();
      _invitedEmailsByInvId[createdInv.id] = normalized;
      _invitedEmailsByUserId[createdInv.inviteeUserId] = normalized;
      _inviteEmailCtrl.clear();
      ref.invalidate(groupDetailProvider(widget.groupId));
      setState(() {
        _sendingInvite = false;
        _statusMessage =
            'Đã gửi lời mời tới $email. Người nhận cần chấp nhận để trở thành thành viên.';
        _statusOwnerId = expectedUserId;
        _isError = false;
      });
    } on NetworkUncertainException catch (e) {
      if (!mounted ||
          expectedGen != _sessionGeneration ||
          !_isSameActiveUser(expectedUserId)) {
        return;
      }
      setState(() {
        _sendingInvite = false;
        _statusMessage = e.message;
        _statusOwnerId = expectedUserId;
        _isError = true;
      });
    } on ApiError catch (e) {
      if (!mounted ||
          expectedGen != _sessionGeneration ||
          !_isSameActiveUser(expectedUserId)) {
        return;
      }
      if (!_shouldRetainIdempotencyKey(e)) {
        _pendingInviteKey = null;
      }
      setState(() {
        _sendingInvite = false;
        _statusMessage = formatGroupApiError(
          e,
          forInvite: true,
          fallback: 'Không thể gửi lời mời lúc này.',
        );
        _statusOwnerId = expectedUserId;
        _isError = true;
      });
    } catch (_) {
      if (!mounted ||
          expectedGen != _sessionGeneration ||
          !_isSameActiveUser(expectedUserId)) {
        return;
      }
      _pendingInviteKey = null;
      setState(() {
        _sendingInvite = false;
        _statusMessage = 'Không thể gửi lời mời lúc này.';
        _statusOwnerId = expectedUserId;
        _isError = true;
      });
    }
  }

  Future<void> _saveGroupInfo(GroupDetailDto group) async {
    if (_anyBusy) return;
    final session = ref.read(billSessionProvider);
    if (!session.isAuthenticated ||
        session.sessionExpired ||
        session.userId == null ||
        session.userId != group.ownerId) {
      return;
    }
    final name = _editNameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() {
        _statusMessage = 'Tên nhóm không được để trống.';
        _statusOwnerId = session.userId;
        _isError = true;
      });
      return;
    }
    final expectedGen = _sessionGeneration;
    final expectedUserId = session.userId!;
    final key = _pendingSaveInfoKey ?? const Uuid().v4();
    setState(() {
      _savingInfo = true;
      _pendingSaveInfoKey = key;
      _statusMessage = null;
      _statusOwnerId = null;
      _isError = false;
    });
    try {
      await ref.read(groupRepositoryProvider).updateGroup(
            group.id,
            expectedVersion: group.version,
            name: name,
            description: _editDescCtrl.text,
            idempotencyKey: key,
          );
      if (!mounted ||
          expectedGen != _sessionGeneration ||
          !_isSameActiveUser(expectedUserId)) {
        return;
      }
      _pendingSaveInfoKey = null;
      ref.invalidate(groupDetailProvider(widget.groupId));
      ref.invalidate(groupBillsProvider(widget.groupId));
      ref.invalidate(groupsListProvider);
      ref.invalidate(billListProvider);
      ref.invalidate(unfilteredBillListProvider);
      ref.invalidate(myPersonalDebtsProvider);
      ref.invalidate(debtsSummaryProvider);
      setState(() {
        _savingInfo = false;
        _showEditForm = false;
        _statusMessage = 'Đã cập nhật thông tin nhóm.';
        _statusOwnerId = expectedUserId;
        _isError = false;
      });
    } on NetworkUncertainException catch (e) {
      if (!mounted ||
          expectedGen != _sessionGeneration ||
          !_isSameActiveUser(expectedUserId)) {
        return;
      }
      setState(() {
        _savingInfo = false;
        _statusMessage = e.message;
        _statusOwnerId = expectedUserId;
        _isError = true;
      });
    } on ApiError catch (e) {
      if (!mounted ||
          expectedGen != _sessionGeneration ||
          !_isSameActiveUser(expectedUserId)) {
        return;
      }
      if (!_shouldRetainIdempotencyKey(e)) {
        _pendingSaveInfoKey = null;
      }
      if (e.code == 'VERSION_CONFLICT') {
        ref.invalidate(groupDetailProvider(widget.groupId));
        ref.invalidate(groupsListProvider);
      }
      setState(() {
        _savingInfo = false;
        _statusMessage = formatGroupApiError(
          e,
          fallback: 'Không thể cập nhật thông tin nhóm.',
        );
        _statusOwnerId = expectedUserId;
        _isError = true;
      });
    } catch (_) {
      if (!mounted ||
          expectedGen != _sessionGeneration ||
          !_isSameActiveUser(expectedUserId)) {
        return;
      }
      _pendingSaveInfoKey = null;
      setState(() {
        _savingInfo = false;
        _statusMessage = 'Không thể cập nhật thông tin nhóm.';
        _statusOwnerId = expectedUserId;
        _isError = true;
      });
    }
  }

  String _pendingInviteeLabel(GroupInvitationDto inv) {
    final directEmail = inv.inviteeEmail?.trim();
    if (directEmail != null &&
        directEmail.isNotEmpty &&
        !isSyntheticUuidEmail(directEmail)) {
      return directEmail;
    }
    final cached = _invitedEmailsByInvId[inv.id] ??
        _invitedEmailsByUserId[inv.inviteeUserId];
    if (cached != null && cached.isNotEmpty) {
      return cached;
    }
    final displayName = inv.inviteeDisplayName?.trim();
    if (displayName != null && displayName.isNotEmpty) {
      return displayName;
    }
    return 'Thành viên được mời';
  }

  Future<void> _confirmRemoveMember(
    GroupDetailDto group,
    GroupMemberDto member,
  ) async {
    if (_anyBusy) return;
    final session = ref.read(billSessionProvider);
    final expectedGen = _sessionGeneration;
    if (!session.isAuthenticated ||
        session.sessionExpired ||
        session.userId == null ||
        session.userId != group.ownerId) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Gỡ thành viên khỏi nhóm?'),
        content: Text(
          'Gỡ ${member.displayName} khỏi "${group.name}"? Chỉ có thể gỡ khi thành viên không còn công nợ mở hoặc tất toán đang chờ.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            key: const Key('confirm-remove-member'),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Gỡ'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || expectedGen != _sessionGeneration) {
      return;
    }
    final currentSession = ref.read(billSessionProvider);
    if (!currentSession.isAuthenticated ||
        currentSession.sessionExpired ||
        currentSession.userId != session.userId) {
      return;
    }
    setState(() {
      _removingMemberId = member.userId;
      _statusMessage = null;
      _statusOwnerId = null;
      _isError = false;
    });
    try {
      await ref.read(groupRepositoryProvider).removeMember(
            group.id,
            member.userId,
            idempotencyKey: const Uuid().v4(),
          );
      if (!mounted ||
          expectedGen != _sessionGeneration ||
          !_isSameActiveUser(session.userId!)) {
        return;
      }
      ref.invalidate(groupDetailProvider(widget.groupId));
      ref.invalidate(groupBillsProvider(widget.groupId));
      ref.invalidate(groupsListProvider);
      ref.invalidate(billListProvider);
      ref.invalidate(unfilteredBillListProvider);
      ref.invalidate(debtsSummaryProvider);
      ref.invalidate(myPersonalDebtsProvider);
      setState(() {
        _removingMemberId = null;
        _statusMessage = 'Đã gỡ ${member.displayName} khỏi nhóm.';
        _statusOwnerId = session.userId;
        _isError = false;
      });
    } on NetworkUncertainException catch (e) {
      if (!mounted ||
          expectedGen != _sessionGeneration ||
          !_isSameActiveUser(session.userId!)) {
        return;
      }
      setState(() {
        _removingMemberId = null;
        _statusMessage = e.message;
        _statusOwnerId = session.userId;
        _isError = true;
      });
    } on ApiError catch (e) {
      if (!mounted ||
          expectedGen != _sessionGeneration ||
          !_isSameActiveUser(session.userId!)) {
        return;
      }
      setState(() {
        _removingMemberId = null;
        _statusMessage = e.message.trim().isNotEmpty
            ? e.message
            : formatGroupApiError(
                e,
                fallback: 'Không thể gỡ thành viên lúc này.',
              );
        _statusOwnerId = session.userId;
        _isError = true;
      });
    } catch (_) {
      if (!mounted ||
          expectedGen != _sessionGeneration ||
          !_isSameActiveUser(session.userId!)) {
        return;
      }
      setState(() {
        _removingMemberId = null;
        _statusMessage = 'Không thể gỡ thành viên lúc này.';
        _statusOwnerId = session.userId;
        _isError = true;
      });
    }
  }

  Future<void> _confirmLeaveGroup(GroupDetailDto group) async {
    if (_anyBusy) return;
    final session = ref.read(billSessionProvider);
    final expectedGen = _sessionGeneration;
    if (!session.isAuthenticated ||
        session.sessionExpired ||
        session.userId == null) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rời khỏi nhóm?'),
        content: Text(
          'Bạn có chắc chắn muốn rời nhóm "${group.name}"? Chỉ có thể rời khi bạn không còn công nợ mở hoặc tất toán đang chờ.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            key: const Key('confirm-leave-group'),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Rời nhóm'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || expectedGen != _sessionGeneration) {
      return;
    }
    final currentSession = ref.read(billSessionProvider);
    if (!currentSession.isAuthenticated ||
        currentSession.sessionExpired ||
        currentSession.userId != session.userId) {
      return;
    }
    setState(() {
      _leavingGroup = true;
      _statusMessage = null;
      _statusOwnerId = null;
      _isError = false;
    });
    try {
      await ref.read(groupRepositoryProvider).leaveGroup(
            group.id,
            idempotencyKey: const Uuid().v4(),
          );
      if (!mounted ||
          expectedGen != _sessionGeneration ||
          !_isSameActiveUser(session.userId!)) {
        return;
      }
      ref.invalidate(groupsListProvider);
      ref.invalidate(groupDetailProvider(widget.groupId));
      ref.invalidate(groupBillsProvider(widget.groupId));
      ref.invalidate(billListProvider);
      ref.invalidate(unfilteredBillListProvider);
      ref.invalidate(debtsSummaryProvider);
      ref.invalidate(myPersonalDebtsProvider);
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/groups');
      }
    } on NetworkUncertainException catch (e) {
      if (!mounted ||
          expectedGen != _sessionGeneration ||
          !_isSameActiveUser(session.userId!)) {
        return;
      }
      setState(() {
        _leavingGroup = false;
        _statusMessage = e.message;
        _statusOwnerId = session.userId;
        _isError = true;
      });
    } on ApiError catch (e) {
      if (!mounted ||
          expectedGen != _sessionGeneration ||
          !_isSameActiveUser(session.userId!)) {
        return;
      }
      setState(() {
        _leavingGroup = false;
        _statusMessage = e.message.trim().isNotEmpty
            ? e.message
            : formatGroupApiError(
                e,
                fallback: 'Không thể rời nhóm lúc này.',
              );
        _statusOwnerId = session.userId;
        _isError = true;
      });
    } catch (_) {
      if (!mounted ||
          expectedGen != _sessionGeneration ||
          !_isSameActiveUser(session.userId!)) {
        return;
      }
      setState(() {
        _leavingGroup = false;
        _statusMessage = 'Không thể rời nhóm lúc này.';
        _statusOwnerId = session.userId;
        _isError = true;
      });
    }
  }

  Widget _buildTabBar() {
    Widget tabButton({
      required Key tabKey,
      required String label,
      required int index,
    }) {
      final active = _selectedTab == index;
      return Expanded(
        child: Semantics(
          button: true,
          selected: active,
          child: GestureDetector(
            key: tabKey,
            behavior: HitTestBehavior.opaque,
            onTap: active ? null : () => setState(() => _selectedTab = index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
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
          tabButton(
            tabKey: const Key('group-tab-activity'),
            label: 'Chi tiêu & Công nợ',
            index: 0,
          ),
          tabButton(
            tabKey: const Key('group-tab-members'),
            label: 'Thành viên',
            index: 1,
          ),
        ],
      ),
    );
  }

  Widget _buildInviteCodeCard(
    BuildContext context,
    GroupDetailDto group, {
    required bool isOffline,
    required String? currentUserId,
  }) {
    final matchingCode = _inviteCode != null &&
            _inviteCode!.groupId == group.id &&
            _inviteCodeOwnerId == currentUserId
        ? _inviteCode
        : null;
    final isExpiredCode =
        matchingCode != null && matchingCode.isExpiredAt(_nowUtc());
    final activeCode =
        matchingCode != null && !isExpiredCode ? matchingCode : null;
    final expiresLabel = activeCode != null && activeCode.expiresAt.isNotEmpty
        ? formatDateTimeVi(activeCode.expiresAt)
        : null;

    return Card(
      key: const Key('group-invite-code-card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const ExmaBadgeIcon(Icons.vpn_key_outlined),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mã mời nhóm',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const Text(
                        'Chia sẻ mã 8 ký tự để bạn bè tham gia nhanh (hiệu lực 7 ngày).',
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (isOffline)
              const Text(
                'Cần kết nối mạng để tạo hoặc lấy mã mời nhóm.',
                style: TextStyle(color: ExmaColors.mutedInk),
              )
            else if (activeCode != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: ExmaColors.calloutBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: ExmaColors.calloutBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectableText(
                      activeCode.code,
                      key: const Key('group-invite-code-value'),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2.2,
                        color: ExmaColors.pastelInk,
                      ),
                    ),
                    if (expiresLabel != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Hiệu lực đến $expiresLabel',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (context, constraints) {
                  final copyBtn = FilledButton.icon(
                    key: const Key('copy-invite-code-button'),
                    onPressed: _anyBusy
                        ? null
                        : () => _copyInviteCode(group, activeCode),
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: const Text(
                      'Sao chép mã',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                  final refreshBtn = OutlinedButton.icon(
                    key: const Key('generate-invite-code-button'),
                    onPressed: _anyBusy
                        ? null
                        : () => _generateInviteCode(group),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(
                      _generatingInviteCode ? 'Đang lấy…' : 'Cập nhật mã',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                  if (constraints.maxWidth < 340) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        copyBtn,
                        const SizedBox(height: 8),
                        refreshBtn,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: copyBtn),
                      const SizedBox(width: 8),
                      Expanded(child: refreshBtn),
                    ],
                  );
                },
              ),
            ] else ...[
              if (isExpiredCode) ...[
                const Text(
                  'Mã mời nhóm trước đó đã hết hạn. Hãy tạo mã mới.',
                  key: Key('group-invite-code-expired'),
                  style: TextStyle(
                    color: ExmaColors.dangerInk,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              FilledButton.icon(
                key: const Key('generate-invite-code-button'),
                onPressed: _anyBusy ? null : () => _generateInviteCode(group),
                icon: const Icon(Icons.add_link_rounded, size: 19),
                label: Text(
                  _generatingInviteCode
                      ? 'Đang tạo mã…'
                      : (isExpiredCode ? 'Tạo mã mời mới' : 'Tạo mã mời nhóm'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
            if (!isOffline && _inviteCodeError != null) ...[
              const SizedBox(height: 8),
              Text(
                _inviteCodeError!,
                key: const Key('group-invite-code-error'),
                style: const TextStyle(
                  color: ExmaColors.dangerInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildManageCard(GroupDetailDto group) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const ExmaBadgeIcon(Icons.manage_accounts_outlined),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Quản lý nhóm',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text('Dành cho chủ nhóm'),
                    ],
                  ),
                ),
                TextButton(
                  key: const Key('toggle-edit-group'),
                  onPressed: _anyBusy
                      ? null
                      : () {
                          setState(() {
                            _showEditForm = !_showEditForm;
                            _editNameCtrl.text = group.name;
                            _editDescCtrl.text = group.description ?? '';
                          });
                        },
                  child: Text(_showEditForm ? 'Đóng' : 'Sửa'),
                ),
              ],
            ),
            if (_showEditForm) ...[
              const SizedBox(height: 10),
              ExmaFieldCard(
                child: TextField(
                  key: const Key('edit-group-name'),
                  controller: _editNameCtrl,
                  onChanged: (_) => _pendingSaveInfoKey = null,
                  decoration: exmaEmbeddedDecoration(labelText: 'Tên nhóm'),
                ),
              ),
              ExmaFieldCard(
                child: TextField(
                  key: const Key('edit-group-description'),
                  controller: _editDescCtrl,
                  onChanged: (_) => _pendingSaveInfoKey = null,
                  decoration: exmaEmbeddedDecoration(labelText: 'Mô tả'),
                ),
              ),
              const SizedBox(height: 10),
              FilledButton(
                key: const Key('save-group-info'),
                onPressed: _anyBusy ? null : () => _saveGroupInfo(group),
                child: Text(
                  _savingInfo ? 'Đang lưu…' : 'Lưu thay đổi nhóm',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInviteCard(BuildContext context, GroupDetailDto group) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Mời bằng email',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Nhập email tài khoản đã xác minh. Chỉ khi người nhận chấp nhận mới tạo tư cách thành viên.',
            ),
            const SizedBox(height: 10),
            ExmaFieldCard(
              child: TextField(
                key: const Key('invite-member-email'),
                controller: _inviteEmailCtrl,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.send,
                onChanged: (_) => _pendingInviteKey = null,
                onSubmitted: _anyBusy ? null : (_) => _sendInvitation(group),
                decoration: exmaEmbeddedDecoration(
                  labelText: 'Email người được mời',
                  hintText: 'mai@example.com',
                ),
              ),
            ),
            const SizedBox(height: 10),
            FilledButton(
              key: const Key('send-group-invitation'),
              onPressed: _anyBusy ? null : () => _sendInvitation(group),
              child: Text(
                _sendingInvite ? 'Đang gửi…' : 'Gửi lời mời',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (group.pendingInvitations.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Divider(),
              const Text(
                'Lời mời đang chờ phản hồi',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              for (final inv in group.pendingInvitations)
                Builder(
                  builder: (context) {
                    final sentDate = formatGroupShortDate(inv.createdAt);
                    return Padding(
                      key: Key('pending-invitation-${inv.id}'),
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.schedule_outlined,
                            size: 18,
                            color: ExmaColors.olive,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _pendingInviteeLabel(inv),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (sentDate != null)
                                  Text(
                                    'Đã gửi $sentDate',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Chờ phản hồi',
                            style: TextStyle(
                              color: ExmaColors.olive,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _pushAndRefreshGroupActivity(String location) async {
    final expectedGen = _sessionGeneration;
    final expectedGroupId = widget.groupId;
    await context.push(location);
    if (!mounted ||
        expectedGen != _sessionGeneration ||
        widget.groupId != expectedGroupId) {
      return;
    }
    final currentSession = ref.read(billSessionProvider);
    if (!currentSession.isAuthenticated || currentSession.sessionExpired) {
      return;
    }
    ref.invalidate(groupBillsProvider(expectedGroupId));
    ref.invalidate(debtsSummaryProvider(_groupDebtsArgs));
  }

  List<Widget> _buildActivityTab(
    BuildContext context,
    GroupDetailDto group, {
    required bool isStale,
    required String? currentUserId,
  }) {
    final debtsAsync = ref.watch(debtsSummaryProvider(_groupDebtsArgs));
    final billsAsync = ref.watch(groupBillsProvider(group.id));

    final createBillBtn = FilledButton.icon(
      key: const Key('group-create-bill'),
      style: exmaSecondaryPillStyle(),
      onPressed: isStale
          ? null
          : () => _pushAndRefreshGroupActivity(
                '/bills/new?scope=GROUP&groupId=${group.id}',
              ),
      icon: const Icon(Icons.post_add_rounded, size: 19),
      label: const Text(
        'Tạo hóa đơn nhóm',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
    final groupDebtsBtn = OutlinedButton.icon(
      key: const Key('group-open-debts'),
      onPressed: () => _pushAndRefreshGroupActivity(
        '/debts?scope=GROUP&groupId=${group.id}',
      ),
      icon: const Icon(Icons.account_balance_wallet_outlined, size: 19),
      label: const Text(
        'Công nợ nhóm',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );

    return [
      LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 380) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                createBillBtn,
                const SizedBox(height: 8),
                groupDebtsBtn,
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: createBillBtn),
              const SizedBox(width: 10),
              Expanded(child: groupDebtsBtn),
            ],
          );
        },
      ),
      const SizedBox(height: 12),
      Card(
        key: const Key('group-debts-overview-card'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Tóm tắt công nợ nhóm',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              ...debtsAsync.when(
                skipLoadingOnRefresh: true,
                loading: () => const [
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: LinearProgressIndicator(),
                  ),
                ],
                error: (_, __) => [
                  const Text('Chưa tải được tổng hợp công nợ nhóm.'),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () =>
                          ref.invalidate(debtsSummaryProvider(_groupDebtsArgs)),
                      child: const Text('Thử lại'),
                    ),
                  ),
                ],
                data: (debtsEnv) {
                  final DebtsSummaryDto summary = debtsEnv.data;
                  final hasOpenBalance = summary.myToReceiveVnd > 0 ||
                      summary.myToPayVnd > 0 ||
                      summary.memberBalances.any((m) => m.netBalanceVnd != 0);
                  return [
                    amountRow('Bạn cần nhận', summary.myToReceiveVnd),
                    amountRow('Bạn cần trả', summary.myToPayVnd),
                    if (!hasOpenBalance)
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text('Chưa có công nợ mở trong nhóm này.'),
                      )
                    else if (summary.memberBalances.isNotEmpty) ...[
                      const Divider(height: 16),
                      for (final mb in summary.memberBalances)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  mb.displayName.trim().isNotEmpty
                                      ? mb.displayName
                                      : mb.userId,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                mb.netBalanceVnd > 0
                                    ? '+${formatVnd(mb.netBalanceVnd)}'
                                    : formatVnd(mb.netBalanceVnd),
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: mb.netBalanceVnd < 0
                                      ? ExmaColors.dangerInk
                                      : ExmaColors.pastelInk,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                    if (debtsEnv.isFromStaleCache)
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text(
                          'Số dư hiển thị từ dữ liệu đã lưu tạm.',
                          style: TextStyle(color: ExmaColors.mutedInk),
                        ),
                      ),
                  ];
                },
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      const ExmaSectionLabel('HÓA ĐƠN TRONG NHÓM'),
      const SizedBox(height: 4),
      ...billsAsync.when(
        skipLoadingOnRefresh: true,
        loading: () => const [
          Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
        error: (_, __) => [
          ExmaCalloutCard(
            child: Row(
              children: [
                const Expanded(
                  child: Text('Không tải được danh sách hóa đơn nhóm.'),
                ),
                TextButton(
                  onPressed: () => ref.invalidate(groupBillsProvider(group.id)),
                  child: const Text('Thử lại'),
                ),
              ],
            ),
          ),
        ],
        data: (billsEnv) {
          final groupBills = billsEnv.data
              .where(
                (b) =>
                    b.scope == BillScopeType.group &&
                    b.groupId == group.id &&
                    b.status != BillStatus.trashed,
              )
              .toList();
          if (groupBills.isEmpty) {
            return [
              ExmaCalloutCard(
                key: const Key('group-bills-empty'),
                child: Text(
                  billsEnv.isFromStaleCache || isStale
                      ? 'Chưa có hóa đơn nhóm nào được lưu tạm ngoại tuyến.'
                      : 'Chưa có hóa đơn nào trong nhóm này. Bấm "Tạo hóa đơn nhóm" để thêm khoản chi đầu tiên.',
                ),
              ),
            ];
          }
          return [
            if (billsEnv.isFromStaleCache)
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  'Danh sách hóa đơn hiển thị từ dữ liệu đã lưu tạm.',
                  key: Key('group-bills-stale-notice'),
                  style: TextStyle(color: ExmaColors.mutedInk),
                ),
              ),
            if (billsEnv.data.length >= 100)
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  'Đang hiển thị 100 hóa đơn gần nhất của nhóm.',
                  key: Key('group-bills-limit-notice'),
                  style: TextStyle(color: ExmaColors.mutedInk),
                ),
              ),
            for (final b in groupBills)
              Card(
                key: Key('group-bill-card-${b.id}'),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  onTap: () => _pushAndRefreshGroupActivity(
                    b.status == BillStatus.draft && b.ownerId == currentUserId
                        ? '/bills/${b.id}/edit'
                        : '/bills/${b.id}',
                  ),
                  leading: const ExmaBadgeIcon(Icons.receipt_long_outlined),
                  title: Text(
                    b.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${formatDateVi(b.purchaseDate)} · ${statusLabel(b.status)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Text(
                    formatVnd(b.totalAmountVnd),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: ExmaColors.pastelInk,
                    ),
                  ),
                ),
              ),
          ];
        },
      ),
    ];
  }

  List<Widget> _buildMembersTab(
    BuildContext context,
    GroupDetailDto group, {
    required SessionState session,
    required bool isOwnerAccount,
    required bool isStale,
  }) {
    final canOwnerManageOnline = isOwnerAccount && !isStale;
    return [
      if (isOwnerAccount) ...[
        _buildInviteCodeCard(
          context,
          group,
          isOffline: isStale,
          currentUserId: session.userId,
        ),
        const SizedBox(height: 10),
      ],
      for (final member in group.members)
        Builder(
          builder: (context) {
            final showEmail =
                member.email.isNotEmpty && !isSyntheticUuidEmail(member.email);
            final subtitle = member.userId == session.userId
                ? 'Bạn${showEmail ? ' · ${member.email}' : ''}'
                : 'Đã tham gia${showEmail ? ' · ${member.email}' : ''}';
            return Card(
              key: Key('group-member-${member.userId}'),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                leading: ExmaAvatar(member.displayName),
                title: Text(
                  member.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: member.isOwner
                    ? const ExmaPillBadge('Chủ nhóm')
                    : canOwnerManageOnline
                        ? (_removingMemberId == member.userId
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : PopupMenuButton<String>(
                                key: Key('member-menu-${member.userId}'),
                                tooltip: 'Tùy chọn thành viên',
                                enabled: !_anyBusy,
                                icon: const Icon(Icons.more_vert_rounded),
                                onSelected: (action) {
                                  if (action == 'remove') {
                                    _confirmRemoveMember(group, member);
                                  }
                                },
                                itemBuilder: (_) => [
                                  PopupMenuItem<String>(
                                    key: Key('remove-member-${member.userId}'),
                                    value: 'remove',
                                    child: const Text(
                                      'Gỡ khỏi nhóm',
                                      style: TextStyle(
                                        color: ExmaColors.dangerInk,
                                      ),
                                    ),
                                  ),
                                ],
                              ))
                        : null,
              ),
            );
          },
        ),
      if (canOwnerManageOnline) ...[
        const SizedBox(height: 12),
        if (group.members.length == 1) ...[
          _buildInviteCard(context, group),
          _buildManageCard(group),
        ] else ...[
          _buildManageCard(group),
          _buildInviteCard(context, group),
        ],
      ] else if (!isOwnerAccount && !isStale) ...[
        const SizedBox(height: 16),
        OutlinedButton.icon(
          key: const Key('leave-group-button'),
          onPressed: _anyBusy ? null : () => _confirmLeaveGroup(group),
          style: OutlinedButton.styleFrom(
            foregroundColor: ExmaColors.dangerInk,
          ),
          icon: _leavingGroup
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.logout_rounded),
          label: Text(_leavingGroup ? 'Đang rời nhóm…' : 'Rời nhóm'),
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<SessionState>(billSessionProvider, (prev, next) {
      if (_didSessionChange(prev, next)) {
        setState(() => _resetSessionScopedState());
      }
    });
    final session = ref.watch(billSessionProvider);
    final detailAsync = ref.watch(groupDetailProvider(widget.groupId));
    final canPop = Navigator.of(context).canPop();

    return detailAsync.when(
      skipLoadingOnRefresh: true,
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => BillPage(
        title: 'Chi tiết nhóm',
        bottom: !canPop
            ? ExmaSecondaryPillButton(
                key: const Key('back-to-groups-button'),
                onPressed: () => context.go('/groups'),
                child: const Text(
                  'Về nhóm của bạn',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              )
            : null,
        children: [
          Text(
            e is ApiError
                ? formatGroupApiError(
                    e,
                    fallback:
                        'Không tải được thông tin nhóm hoặc bạn không có quyền xem.',
                  )
                : 'Không tải được thông tin nhóm hoặc bạn không có quyền xem.',
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () =>
                ref.invalidate(groupDetailProvider(widget.groupId)),
            child: const Text('Thử lại'),
          ),
        ],
      ),
      data: (env) {
        final group = env.data;
        if (group.id != widget.groupId) {
          return BillPage(
            title: 'Chi tiết nhóm',
            children: [
              const Text('Dữ liệu nhóm không khớp. Vui lòng tải lại.'),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () =>
                    ref.invalidate(groupDetailProvider(widget.groupId)),
                child: const Text('Thử lại'),
              ),
            ],
          );
        }
        final isOwnerAccount = session.isAuthenticated &&
            !session.sessionExpired &&
            session.userId == group.ownerId;
        final visibleStatusMessage = _statusMessage != null &&
                session.isAuthenticated &&
                !session.sessionExpired &&
                _statusOwnerId == session.userId
            ? _statusMessage
            : null;

        return BillPage(
          title: group.name,
          onRefresh: _refreshGroup,
          actions: [
            IconButton(
              key: const Key('refresh-group-detail'),
              tooltip: 'Làm mới',
              onPressed: _refreshGroup,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
          bottom: !canPop
              ? ExmaSecondaryPillButton(
                  key: const Key('back-to-groups-button'),
                  onPressed: () => context.go('/groups'),
                  child: const Text(
                    'Về nhóm của bạn',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                )
              : null,
          children: [
            OfflineBanner(
              isOffline: env.isFromStaleCache,
              message: 'Đang ngoại tuyến — chỉ xem dữ liệu nhóm đã lưu',
            ),
            Text('${group.members.length} thành viên đã tham gia.'),
            if (group.description != null &&
                group.description!.trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                group.description!,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
            const SizedBox(height: 12),
            _buildTabBar(),
            if (visibleStatusMessage != null) ...[
              const SizedBox(height: 12),
              Container(
                key: const Key('group-detail-status-banner'),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _isError ? const Color(0xFFFDECEA) : ExmaColors.pastel,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  visibleStatusMessage,
                  style: TextStyle(
                    color: _isError
                        ? ExmaColors.dangerInk
                        : ExmaColors.pastelInk,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            if (_selectedTab == 0)
              ..._buildActivityTab(
                context,
                group,
                isStale: env.isFromStaleCache,
                currentUserId: session.userId,
              )
            else
              ..._buildMembersTab(
                context,
                group,
                session: session,
                isOwnerAccount: isOwnerAccount,
                isStale: env.isFromStaleCache,
              ),
          ],
        );
      },
    );
  }
}
