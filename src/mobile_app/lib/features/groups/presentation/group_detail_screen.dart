import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../app/theme.dart';
import '../../../core/network/api_error.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../application/group_providers.dart';
import '../domain/group_models.dart';

/// Group detail screen (`UI-20`, `UI-21`, `UI-53`): lists members with `Chủ nhóm`
/// role badge, and gives `OWNER` group editing (`PATCH`) + email invitations.
/// `MR-07` (remove member, leave group, archive) is omitted in MVP.
class GroupDetailScreen extends ConsumerStatefulWidget {
  final String groupId;
  const GroupDetailScreen({super.key, required this.groupId});

  @override
  ConsumerState<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends ConsumerState<GroupDetailScreen> {
  final _inviteEmailCtrl = TextEditingController();
  bool _busy = false;
  bool _showEditForm = false;
  final _editNameCtrl = TextEditingController();
  final _editDescCtrl = TextEditingController();
  String? _statusMessage;
  bool _isError = false;

  @override
  void dispose() {
    _inviteEmailCtrl.dispose();
    _editNameCtrl.dispose();
    _editDescCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendInvitation(GroupDetailDto group) async {
    final email = _inviteEmailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() {
        _statusMessage = 'Vui lòng nhập email hợp lệ để gửi lời mời.';
        _isError = true;
      });
      return;
    }
    setState(() {
      _busy = true;
      _statusMessage = null;
      _isError = false;
    });
    try {
      await ref.read(groupRepositoryProvider).inviteMember(
            group.id,
            email: email,
            idempotencyKey: const Uuid().v4(),
          );
      if (!mounted) return;
      _inviteEmailCtrl.clear();
      ref.invalidate(groupDetailProvider(widget.groupId));
      setState(() {
        _busy = false;
        _statusMessage =
            'Đã gửi lời mời tới $email. Người nhận cần chấp nhận để trở thành thành viên.';
        _isError = false;
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _statusMessage = '${e.message} (${e.code})';
        _isError = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _statusMessage = 'Không thể gửi lời mời lúc này.';
        _isError = true;
      });
    }
  }

  Future<void> _saveGroupInfo(GroupDetailDto group) async {
    final name = _editNameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() {
        _statusMessage = 'Tên nhóm không được để trống.';
        _isError = true;
      });
      return;
    }
    setState(() {
      _busy = true;
      _statusMessage = null;
      _isError = false;
    });
    try {
      await ref.read(groupRepositoryProvider).updateGroup(
            group.id,
            expectedVersion: group.version,
            name: name,
            description: _editDescCtrl.text,
            idempotencyKey: const Uuid().v4(),
          );
      if (!mounted) return;
      ref.invalidate(groupDetailProvider(widget.groupId));
      ref.invalidate(groupsListProvider);
      setState(() {
        _busy = false;
        _showEditForm = false;
        _statusMessage = 'Đã cập nhật thông tin nhóm.';
        _isError = false;
      });
    } on ApiError catch (e) {
      if (!mounted) return;
      if (e.code == 'VERSION_CONFLICT') {
        ref.invalidate(groupDetailProvider(widget.groupId));
        ref.invalidate(groupsListProvider);
      }
      setState(() {
        _busy = false;
        _statusMessage = '${e.message} (${e.code})';
        _isError = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _statusMessage = 'Không thể cập nhật thông tin nhóm.';
        _isError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(billSessionProvider);
    final detailAsync = ref.watch(groupDetailProvider(widget.groupId));

    return detailAsync.when(
      skipLoadingOnRefresh: false,
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => BillPage(
        title: 'Chi tiết nhóm',
        children: [
          Text(
            e is ApiError
                ? e.message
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

        return BillPage(
          title: 'Thành viên ${group.name}',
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
            if (_statusMessage != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _isError ? const Color(0xFFFDECEA) : ExmaColors.pastel,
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
              Card(
                key: Key('group-member-${member.userId}'),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  leading: const CircleAvatar(
                    backgroundColor: ExmaColors.pastel,
                    child: Icon(
                      Icons.person_outline_rounded,
                      color: ExmaColors.olive,
                    ),
                  ),
                  title: Text(
                    member.displayName,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    member.userId == session.userId
                        ? 'Bạn${member.email.isNotEmpty ? ' · ${member.email}' : ''}'
                        : 'Đã tham gia${member.email.isNotEmpty ? ' · ${member.email}' : ''}',
                  ),
                  trailing: member.isOwner
                      ? const Text(
                          'Chủ nhóm',
                          style: TextStyle(
                            color: ExmaColors.olive,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      : null,
                ),
              ),
            if (isOwner) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor: ExmaColors.pastel,
                            child: Icon(
                              Icons.manage_accounts_outlined,
                              color: ExmaColors.olive,
                            ),
                          ),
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
                            onPressed: _busy
                                ? null
                                : () {
                                    setState(() {
                                      _showEditForm = !_showEditForm;
                                      _editNameCtrl.text = group.name;
                                      _editDescCtrl.text =
                                          group.description ?? '';
                                    });
                                  },
                            child: Text(_showEditForm ? 'Đóng' : 'Sửa'),
                          ),
                        ],
                      ),
                      if (_showEditForm) ...[
                        const SizedBox(height: 14),
                        TextField(
                          key: const Key('edit-group-name'),
                          controller: _editNameCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Tên nhóm'),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          key: const Key('edit-group-description'),
                          controller: _editDescCtrl,
                          decoration: const InputDecoration(labelText: 'Mô tả'),
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          key: const Key('save-group-info'),
                          onPressed:
                              _busy ? null : () => _saveGroupInfo(group),
                          child: const Text('Lưu thay đổi nhóm'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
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
                      const SizedBox(height: 12),
                      TextField(
                        key: const Key('invite-member-email'),
                        controller: _inviteEmailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email người được mời',
                          hintText: 'mai@example.com',
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        key: const Key('send-group-invitation'),
                        onPressed:
                            _busy ? null : () => _sendInvitation(group),
                        child: Text(_busy ? 'Đang gửi…' : 'Gửi lời mời'),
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
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.schedule_outlined,
                                  size: 18,
                                  color: ExmaColors.olive,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text('Mã lời mời: ${inv.inviteeUserId}'),
                                ),
                                const Text(
                                  'Chờ phản hồi',
                                  style: TextStyle(color: ExmaColors.olive),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
