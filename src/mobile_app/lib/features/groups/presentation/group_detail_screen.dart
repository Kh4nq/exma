import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../app/theme.dart';
import '../../../core/network/api_error.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../../settlement/application/settlement_providers.dart';
import '../application/group_providers.dart';
import '../domain/group_models.dart';

/// Group detail screen (`UI-20`, `UI-21`, `UI-53`): lists members with `Chủ nhóm`
/// role badge, offers shortcuts to create a group bill or view group debts, and
/// gives `OWNER` group editing (`PATCH`) + email invitations.
/// `MR-07` (remove member, leave group, archive) is omitted in MVP.
class GroupDetailScreen extends ConsumerStatefulWidget {
  final String groupId;
  const GroupDetailScreen({super.key, required this.groupId});

  @override
  ConsumerState<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends ConsumerState<GroupDetailScreen> {
  final _inviteEmailCtrl = TextEditingController();
  final Map<String, String> _invitedEmailsByInvId = {};
  final Map<String, String> _invitedEmailsByUserId = {};
  bool _sendingInvite = false;
  bool _savingInfo = false;
  bool _showEditForm = false;
  String? _pendingInviteKey;
  String? _pendingSaveInfoKey;
  final _editNameCtrl = TextEditingController();
  final _editDescCtrl = TextEditingController();
  String? _statusMessage;
  bool _isError = false;

  bool get _anyBusy => _sendingInvite || _savingInfo;

  bool _shouldRetainIdempotencyKey(ApiError e) =>
      e.code == 'IDEMPOTENCY_IN_PROGRESS' ||
      e.code == 'NETWORK_ERROR' ||
      e.code == 'OFFLINE';

  @override
  void dispose() {
    _inviteEmailCtrl.dispose();
    _editNameCtrl.dispose();
    _editDescCtrl.dispose();
    super.dispose();
  }

  Future<void> _refreshGroup() async {
    ref.invalidate(groupDetailProvider(widget.groupId));
    ref.invalidate(groupsListProvider);
    try {
      await ref.read(groupDetailProvider(widget.groupId).future);
    } catch (_) {}
  }

  Future<void> _sendInvitation(GroupDetailDto group) async {
    if (_anyBusy) return;
    final email = _inviteEmailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() {
        _statusMessage = 'Vui lòng nhập email hợp lệ để gửi lời mời.';
        _isError = true;
      });
      return;
    }
    final key = _pendingInviteKey ?? const Uuid().v4();
    setState(() {
      _sendingInvite = true;
      _pendingInviteKey = key;
      _statusMessage = null;
      _isError = false;
    });
    try {
      final createdInv = await ref.read(groupRepositoryProvider).inviteMember(
            group.id,
            email: email,
            idempotencyKey: key,
          );
      _pendingInviteKey = null;
      if (!mounted) return;
      final normalized = email.toLowerCase();
      _invitedEmailsByInvId[createdInv.id] = normalized;
      _invitedEmailsByUserId[createdInv.inviteeUserId] = normalized;
      _inviteEmailCtrl.clear();
      ref.invalidate(groupDetailProvider(widget.groupId));
      setState(() {
        _sendingInvite = false;
        _statusMessage =
            'Đã gửi lời mời tới $email. Người nhận cần chấp nhận để trở thành thành viên.';
        _isError = false;
      });
    } on NetworkUncertainException catch (e) {
      if (!mounted) return;
      setState(() {
        _sendingInvite = false;
        _statusMessage = e.message;
        _isError = true;
      });
    } on ApiError catch (e) {
      if (!_shouldRetainIdempotencyKey(e)) {
        _pendingInviteKey = null;
      }
      if (!mounted) return;
      setState(() {
        _sendingInvite = false;
        _statusMessage = formatGroupApiError(
          e,
          forInvite: true,
          fallback: 'Không thể gửi lời mời lúc này.',
        );
        _isError = true;
      });
    } catch (_) {
      _pendingInviteKey = null;
      if (!mounted) return;
      setState(() {
        _sendingInvite = false;
        _statusMessage = 'Không thể gửi lời mời lúc này.';
        _isError = true;
      });
    }
  }

  Future<void> _saveGroupInfo(GroupDetailDto group) async {
    if (_anyBusy) return;
    final name = _editNameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() {
        _statusMessage = 'Tên nhóm không được để trống.';
        _isError = true;
      });
      return;
    }
    final key = _pendingSaveInfoKey ?? const Uuid().v4();
    setState(() {
      _savingInfo = true;
      _pendingSaveInfoKey = key;
      _statusMessage = null;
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
      _pendingSaveInfoKey = null;
      if (!mounted) return;
      ref.invalidate(groupDetailProvider(widget.groupId));
      ref.invalidate(groupsListProvider);
      ref.invalidate(billListProvider);
      ref.invalidate(unfilteredBillListProvider);
      ref.invalidate(myPersonalDebtsProvider);
      ref.invalidate(debtsSummaryProvider);
      setState(() {
        _savingInfo = false;
        _showEditForm = false;
        _statusMessage = 'Đã cập nhật thông tin nhóm.';
        _isError = false;
      });
    } on NetworkUncertainException catch (e) {
      if (!mounted) return;
      setState(() {
        _savingInfo = false;
        _statusMessage = e.message;
        _isError = true;
      });
    } on ApiError catch (e) {
      if (!_shouldRetainIdempotencyKey(e)) {
        _pendingSaveInfoKey = null;
      }
      if (!mounted) return;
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
        _isError = true;
      });
    } catch (_) {
      _pendingSaveInfoKey = null;
      if (!mounted) return;
      setState(() {
        _savingInfo = false;
        _statusMessage = 'Không thể cập nhật thông tin nhóm.';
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
              'Mời thành viên',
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

  @override
  Widget build(BuildContext context) {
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
        final isOwner =
            session.userId == group.ownerId && !env.isFromStaleCache;
        final createBillBtn = FilledButton.icon(
          key: const Key('group-create-bill'),
          style: exmaSecondaryPillStyle(),
          onPressed: env.isFromStaleCache
              ? null
              : () => context.push(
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
          onPressed: () => context.push('/debts?scope=GROUP&groupId=${group.id}'),
          icon: const Icon(Icons.account_balance_wallet_outlined, size: 19),
          label: const Text(
            'Công nợ nhóm',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        );

        return BillPage(
          title: 'Thành viên ${group.name}',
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
                message: 'Đang ngoại tuyến — chỉ xem danh sách thành viên đã lưu',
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
              if (_statusMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color:
                        _isError ? const Color(0xFFFDECEA) : ExmaColors.pastel,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    _statusMessage!,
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
              for (final member in group.members)
                Builder(
                  builder: (context) {
                    final showEmail = member.email.isNotEmpty &&
                        !isSyntheticUuidEmail(member.email);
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
                            : null,
                      ),
                    );
                  },
                ),
              if (isOwner) ...[
                const SizedBox(height: 12),
                if (group.members.length == 1) ...[
                  _buildInviteCard(context, group),
                  _buildManageCard(group),
                ] else ...[
                  _buildManageCard(group),
                  _buildInviteCard(context, group),
                ],
              ],
            ],
          );
      },
    );
  }
}
