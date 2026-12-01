import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../app/theme.dart';
import '../../../core/network/api_error.dart';
import '../../../core/widgets/offline_banner.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../application/group_providers.dart';
import '../domain/group_models.dart';

/// Displays active groups (`UI-18`) and incoming invitations (`UI-52`, `UI-65`).
/// `MR-07` (archived groups, leave/remove) is intentionally omitted in MVP.
class GroupsListScreen extends ConsumerStatefulWidget {
  const GroupsListScreen({super.key});

  @override
  ConsumerState<GroupsListScreen> createState() => _GroupsListScreenState();
}

class _GroupsListScreenState extends ConsumerState<GroupsListScreen> {
  String? _busyInvitationId;
  String? _feedbackMessage;
  bool _isErrorFeedback = false;
  NetworkUncertainException? _uncertain;
  String? _pendingInvitationId;
  String? _pendingAction;
  String? _pendingKey;

  Future<void> _respond(GroupInvitationDto inv, String action) async {
    if (_busyInvitationId != null || _uncertain != null) return;
    final key = const Uuid().v4();
    setState(() {
      _busyInvitationId = inv.id;
      _feedbackMessage = null;
      _isErrorFeedback = false;
      _pendingInvitationId = inv.id;
      _pendingAction = action;
      _pendingKey = key;
    });

    try {
      await ref.read(groupRepositoryProvider).respondInvitation(
            inv.id,
            action: action,
            idempotencyKey: key,
          );
      _clearPending();
      if (!mounted) return;
      ref.invalidate(incomingInvitationsProvider);
      ref.invalidate(groupsListProvider);
      setState(() {
        _busyInvitationId = null;
        _feedbackMessage = action == 'ACCEPT'
            ? 'Đã tham gia nhóm ${inv.groupName}.'
            : 'Đã từ chối lời mời vào ${inv.groupName}.';
        _isErrorFeedback = false;
      });
      if (action == 'ACCEPT') {
        context.push('/groups/${inv.groupId}');
      }
    } on NetworkUncertainException catch (e) {
      if (!mounted) return;
      setState(() {
        _busyInvitationId = null;
        _uncertain = e;
      });
    } on ApiError catch (e) {
      _clearPending();
      if (!mounted) return;
      ref.invalidate(incomingInvitationsProvider);
      ref.invalidate(groupsListProvider);
      setState(() {
        _busyInvitationId = null;
        _feedbackMessage = '${e.message} (${e.code})';
        _isErrorFeedback = true;
      });
    } catch (_) {
      _clearPending();
      if (!mounted) return;
      setState(() {
        _busyInvitationId = null;
        _feedbackMessage = 'Không thể phản hồi lời mời lúc này.';
        _isErrorFeedback = true;
      });
    }
  }

  Future<void> _reconcileRespond() async {
    final invId = _pendingInvitationId;
    final action = _pendingAction;
    final key = _pendingKey;
    if (_busyInvitationId != null ||
        invId == null ||
        action == null ||
        key == null) {
      return;
    }
    setState(() {
      _busyInvitationId = invId;
      _feedbackMessage = null;
    });
    try {
      final incoming =
          await ref.read(groupRepositoryProvider).listIncomingInvitations();
      final stillPending = incoming.data.any((i) => i.id == invId);
      if (stillPending) {
        await ref.read(groupRepositoryProvider).respondInvitation(
              invId,
              action: action,
              idempotencyKey: key,
            );
      }
      _clearPending();
      if (!mounted) return;
      ref.invalidate(incomingInvitationsProvider);
      ref.invalidate(groupsListProvider);
      setState(() {
        _busyInvitationId = null;
        _uncertain = null;
        _feedbackMessage = action == 'ACCEPT'
            ? 'Đã xác nhận tham gia nhóm.'
            : 'Đã xác nhận từ chối lời mời.';
        _isErrorFeedback = false;
      });
    } on NetworkUncertainException catch (e) {
      if (!mounted) return;
      setState(() {
        _busyInvitationId = null;
        _uncertain = e;
      });
    } on ApiError catch (e) {
      _clearPending();
      if (!mounted) return;
      ref.invalidate(incomingInvitationsProvider);
      ref.invalidate(groupsListProvider);
      setState(() {
        _busyInvitationId = null;
        _uncertain = null;
        _feedbackMessage = '${e.message} (${e.code})';
        _isErrorFeedback = true;
      });
    }
  }

  void _clearPending() {
    _pendingInvitationId = null;
    _pendingAction = null;
    _pendingKey = null;
  }

  @override
  Widget build(BuildContext context) {
    final groupsAsync = ref.watch(groupsListProvider);
    final invitationsAsync = ref.watch(incomingInvitationsProvider);
    final isStale = groupsAsync.valueOrNull?.isFromStaleCache ?? false;

    if (_uncertain != null) {
      return PopScope(
        canPop: false,
        child: BillPage(
          title: 'Chưa rõ kết quả phản hồi',
          bottom: FilledButton(
            key: const Key('invitation-check-status'),
            onPressed: _busyInvitationId != null ? null : _reconcileRespond,
            child: Text(
              _busyInvitationId != null
                  ? 'Đang kiểm tra…'
                  : 'Kiểm tra trạng thái',
            ),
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
                    'Phản hồi lời mời có thể đã được ghi nhận. Hãy kiểm tra trạng thái trước khi gửi lại.',
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return BillPage(
      title: 'Nhóm của bạn',
      bottom: FilledButton(
        key: const Key('open-create-group'),
        onPressed: () => context.push('/groups/new'),
        child: const Text('Tạo nhóm'),
      ),
      children: [
        OfflineBanner(
          isOffline: isStale,
          message: 'Đang ngoại tuyến — hiển thị danh sách nhóm đã lưu',
        ),
        const Text('Các nhóm bạn đã tham gia.'),
        if (_feedbackMessage != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _isErrorFeedback
                  ? const Color(0xFFFDECEA)
                  : ExmaColors.pastel,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              _feedbackMessage!,
              style: TextStyle(
                color: _isErrorFeedback
                    ? ExmaColors.dangerInk
                    : ExmaColors.pastelInk,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
        ...invitationsAsync.when(
          loading: () => const [],
          error: (_, __) => const [],
          data: (invEnv) {
            if (invEnv.data.isEmpty) return const [];
            return [
              const SizedBox(height: 18),
              Text(
                'Lời mời vào nhóm',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 6),
              for (final inv in invEnv.data)
                Card(
                  key: Key('incoming-invitation-${inv.id}'),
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
                                Icons.mail_outline_rounded,
                                color: ExmaColors.olive,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    inv.groupName,
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  Text(
                                    '${inv.inviterName} mời bạn vào ${inv.groupName}.',
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        FilledButton(
                          key: Key('accept-invitation-${inv.id}'),
                          onPressed: _busyInvitationId != null
                              ? null
                              : () => _respond(inv, 'ACCEPT'),
                          child: const Text('Chấp nhận lời mời'),
                        ),
                        const SizedBox(height: 8),
                        ExmaSecondaryPillButton(
                          key: Key('decline-invitation-${inv.id}'),
                          onPressed: _busyInvitationId != null
                              ? null
                              : () => _respond(inv, 'DECLINE'),
                          child: const Text('Từ chối lời mời'),
                        ),
                      ],
                    ),
                  ),
                ),
            ];
          },
        ),
        const SizedBox(height: 14),
        ...groupsAsync.when(
          skipLoadingOnRefresh: false,
          loading: () => const [
            Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
          error: (e, _) => [
            const Text('Không tải được danh sách nhóm.'),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () {
                ref.invalidate(groupsListProvider);
                ref.invalidate(incomingInvitationsProvider);
              },
              child: const Text('Thử lại'),
            ),
          ],
          data: (env) {
            if (env.data.isEmpty) {
              return const [
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Text(
                    'Bạn chưa tham gia nhóm nào. Hãy tạo nhóm đầu tiên để chia hóa đơn cùng mọi người.',
                  ),
                ),
              ];
            }
            return [
              for (final g in env.data)
                Card(
                  key: Key('group-card-${g.id}'),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    onTap: () => context.push('/groups/${g.id}'),
                    leading: const CircleAvatar(
                      backgroundColor: ExmaColors.pastel,
                      child: Icon(
                        Icons.groups_2_outlined,
                        color: ExmaColors.olive,
                      ),
                    ),
                    title: Text(
                      g.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${g.members.map((m) => m.displayName).join(', ')} · Chủ nhóm ${g.ownerDisplayName}',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                  ),
                ),
            ];
          },
        ),
      ],
    );
  }
}
