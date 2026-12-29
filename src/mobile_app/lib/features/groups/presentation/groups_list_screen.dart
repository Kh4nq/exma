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

  Future<void> _refreshAll() async {
    ref.invalidate(groupsListProvider);
    ref.invalidate(incomingInvitationsProvider);
    try {
      await Future.wait([
        ref.read(groupsListProvider.future),
        ref.read(incomingInvitationsProvider.future),
      ]);
    } catch (_) {}
  }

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
      if (action == 'ACCEPT') {
        ref.invalidate(billListProvider);
        ref.invalidate(unfilteredBillListProvider);
        ref.invalidate(myPersonalDebtsProvider);
        ref.invalidate(debtsSummaryProvider);
      }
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
      if (action == 'ACCEPT') {
        ref.invalidate(billListProvider);
        ref.invalidate(unfilteredBillListProvider);
        ref.invalidate(myPersonalDebtsProvider);
        ref.invalidate(debtsSummaryProvider);
      }
      setState(() {
        _busyInvitationId = null;
        _feedbackMessage = formatGroupApiError(
          e,
          fallback: 'Không thể phản hồi lời mời lúc này.',
        );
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
      if (action == 'ACCEPT') {
        ref.invalidate(billListProvider);
        ref.invalidate(unfilteredBillListProvider);
        ref.invalidate(myPersonalDebtsProvider);
        ref.invalidate(debtsSummaryProvider);
      }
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
      if (action == 'ACCEPT') {
        ref.invalidate(billListProvider);
        ref.invalidate(unfilteredBillListProvider);
        ref.invalidate(myPersonalDebtsProvider);
        ref.invalidate(debtsSummaryProvider);
      }
      setState(() {
        _busyInvitationId = null;
        _uncertain = null;
        _feedbackMessage = formatGroupApiError(
          e,
          fallback: 'Không thể kiểm tra phản hồi lời mời lúc này.',
        );
        _isErrorFeedback = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busyInvitationId = null;
        _feedbackMessage =
            'Chưa kết nối được máy chủ. Vui lòng thử kiểm tra lại khi có mạng.';
        _isErrorFeedback = true;
      });
    }
  }

  void _clearPending() {
    _pendingInvitationId = null;
    _pendingAction = null;
    _pendingKey = null;
  }

  Future<void> _openJoinByCodeDialog() async {
    if (_busyInvitationId != null || _uncertain != null) return;
    final callerUserId = ref.read(billSessionProvider).userId;
    final joined = await showDialog<JoinGroupByCodeResultDto>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _JoinGroupByCodeDialog(
        expectedUserId: callerUserId,
      ),
    );

    if (joined == null || !mounted) return;
    if (ref.read(billSessionProvider).userId != callerUserId) return;
    ref.invalidate(groupsListProvider);
    ref.invalidate(groupDetailProvider(joined.groupId));
    ref.invalidate(incomingInvitationsProvider);
    ref.invalidate(billListProvider);
    ref.invalidate(unfilteredBillListProvider);
    ref.invalidate(settlementAllBillsProvider);
    ref.invalidate(myPersonalDebtsProvider);
    ref.invalidate(debtsSummaryProvider);
    setState(() {
      _feedbackMessage = joined.alreadyMember
          ? 'Bạn đã là thành viên của nhóm ${joined.groupName}.'
          : 'Đã tham gia nhóm ${joined.groupName}.';
      _isErrorFeedback = false;
    });
    context.push('/groups/${joined.groupId}');
  }

  @override
  Widget build(BuildContext context) {
    final groupsAsync = ref.watch(groupsListProvider);
    final invitationsAsync = ref.watch(incomingInvitationsProvider);
    final isStale = groupsAsync.valueOrNull?.isFromStaleCache ?? false;
    final canPop = Navigator.of(context).canPop();

    if (_uncertain != null) {
      return PopScope(
        canPop: false,
        child: BillPage(
          title: 'Chưa rõ kết quả phản hồi',
          bottom: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton(
                key: const Key('invitation-check-status'),
                onPressed: _busyInvitationId != null ? null : _reconcileRespond,
                child: Text(
                  _busyInvitationId != null
                      ? 'Đang kiểm tra…'
                      : 'Kiểm tra trạng thái',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 8),
              ExmaSecondaryPillButton(
                key: const Key('invitation-check-later'),
                onPressed: _busyInvitationId != null
                    ? null
                    : () {
                        ref.invalidate(incomingInvitationsProvider);
                        ref.invalidate(groupsListProvider);
                        setState(() => _uncertain = null);
                      },
                child: const Text(
                  'Quay lại danh sách nhóm',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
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
                    'Phản hồi lời mời có thể đã được ghi nhận. Hãy kiểm tra trạng thái trước khi gửi lại.',
                  ),
                  if (_feedbackMessage != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _feedbackMessage!,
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

    return BillPage(
      title: 'Nhóm của bạn',
      onRefresh: _refreshAll,
      actions: [
        if (!canPop)
          IconButton(
            key: const Key('groups-go-vault'),
            tooltip: 'Về kho hóa đơn',
            onPressed: () => context.go('/bills'),
            icon: const Icon(Icons.receipt_long_outlined),
          ),
        IconButton(
          key: const Key('refresh-groups-list'),
          tooltip: 'Làm mới',
          onPressed: _refreshAll,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
      bottom: FilledButton(
          key: const Key('open-create-group'),
          onPressed: () => context.push('/groups/new'),
          child: const Text(
            'Tạo nhóm',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        children: [
          OfflineBanner(
            isOffline: isStale,
            message: 'Đang ngoại tuyến — hiển thị danh sách nhóm đã lưu',
          ),
          const Text('Các nhóm bạn đã tham gia.'),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            key: const Key('open-join-group-by-code'),
            onPressed: _busyInvitationId != null ? null : _openJoinByCodeDialog,
            icon: const Icon(Icons.vpn_key_outlined, size: 19),
            label: const Text(
              'Tham gia bằng mã mời',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (_feedbackMessage != null) ...[
            const SizedBox(height: 6),
            ExmaCalloutCard(
              backgroundColor:
                  _isErrorFeedback ? ExmaColors.dangerBg : ExmaColors.calloutBg,
              borderColor: _isErrorFeedback
                  ? const Color(0xFFF3C8C2)
                  : ExmaColors.calloutBorder,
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
            skipLoadingOnRefresh: true,
            loading: () => const [],
            error: (_, __) => groupsAsync.hasError
                ? const []
                : [
                    const SizedBox(height: 8),
                    ExmaCalloutCard(
                      backgroundColor: ExmaColors.mutedBg,
                      borderColor: ExmaColors.border,
                      child: Row(
                        key: const Key('incoming-invitations-error'),
                        children: [
                          const ExmaBadgeIcon(
                            Icons.mail_lock_outlined,
                            backgroundColor: Colors.white,
                            size: 36,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              isStale
                                  ? 'Không tải được lời mời mới khi ngoại tuyến.'
                                  : 'Không tải được danh sách lời mời vào nhóm.',
                            ),
                          ),
                          TextButton(
                            key: const Key('retry-incoming-invitations'),
                            onPressed: () =>
                                ref.invalidate(incomingInvitationsProvider),
                            child: const Text('Thử lại'),
                          ),
                        ],
                      ),
                    ),
                  ],
            data: (invEnv) {
              if (invEnv.data.isEmpty) return const [];
              return [
                const ExmaSectionLabel('LỜI MỜI VÀO NHÓM'),
                const SizedBox(height: 2),
                for (final inv in invEnv.data)
                  Card(
                    key: Key('incoming-invitation-${inv.id}'),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const ExmaBadgeIcon(Icons.mail_outline_rounded),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      inv.groupName,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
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
                            child: const Text(
                              'Chấp nhận lời mời',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ExmaSecondaryPillButton(
                            key: Key('decline-invitation-${inv.id}'),
                            onPressed: _busyInvitationId != null
                                ? null
                                : () => _respond(inv, 'DECLINE'),
                            child: const Text(
                              'Từ chối lời mời',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ];
            },
          ),
          const SizedBox(height: 10),
          ...groupsAsync.when(
            skipLoadingOnRefresh: true,
            loading: () => const [
              Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
            error: (e, _) => [
              Text(
                e is ApiError
                    ? formatGroupApiError(
                        e,
                        fallback: 'Không tải được danh sách nhóm.',
                      )
                    : 'Không tải được danh sách nhóm.',
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: _refreshAll,
                child: const Text('Thử lại'),
              ),
            ],
            data: (env) {
              if (env.data.isEmpty) {
                return const [
                  Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: ExmaEmptyState(
                      mascotSize: 68,
                      title:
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
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      onTap: () => context.push('/groups/${g.id}'),
                      leading: const ExmaBadgeIcon(Icons.groups_2_outlined),
                      title: Text(
                        g.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${g.members.map((m) => m.displayName).join(', ')} · Chủ nhóm ${g.ownerDisplayName}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: ExmaColors.olive,
                      ),
                    ),
                  ),
              ];
            },
          ),
        ],
      );
  }
}

class _JoinGroupByCodeDialog extends ConsumerStatefulWidget {
  final String? expectedUserId;

  const _JoinGroupByCodeDialog({required this.expectedUserId});

  @override
  ConsumerState<_JoinGroupByCodeDialog> createState() =>
      _JoinGroupByCodeDialogState();
}

class _JoinGroupByCodeDialogState
    extends ConsumerState<_JoinGroupByCodeDialog> {
  final _codeCtrl = TextEditingController();
  String? _dialogError;
  String? _pendingJoinKey;
  bool _submitting = false;

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  String _formatJoinCodeError(ApiError e) {
    if (e.statusCode == 404 || e.code == 'NOT_FOUND') {
      return 'Mã mời nhóm không hợp lệ hoặc đã hết hạn.';
    }
    if (e.code == 'NETWORK_ERROR' || e.code == 'OFFLINE') {
      return 'Không có kết nối mạng. Vui lòng kiểm tra kết nối và thử lại.';
    }
    if (e.statusCode == 422 || e.code == 'VALIDATION_ERROR') {
      return formatGroupApiError(
        e,
        fallback: 'Mã mời nhóm không hợp lệ.',
      );
    }
    return formatGroupApiError(
      e,
      fallback: 'Không thể tham gia nhóm bằng mã này.',
    );
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final normalized = normalizeGroupInviteCode(_codeCtrl.text);
    if (normalized.isEmpty) {
      setState(() => _dialogError = 'Vui lòng nhập mã mời nhóm.');
      return;
    }
    if (normalized.length > 32) {
      setState(() => _dialogError = 'Mã mời nhóm không hợp lệ.');
      return;
    }
    final key = _pendingJoinKey ?? const Uuid().v4();
    setState(() {
      _submitting = true;
      _pendingJoinKey = key;
      _dialogError = null;
    });
    try {
      final result = await ref.read(groupRepositoryProvider).joinGroupByCode(
            code: normalized,
            idempotencyKey: key,
          );
      if (!mounted) return;
      if (ref.read(billSessionProvider).userId != widget.expectedUserId) {
        Navigator.of(context).pop();
        return;
      }
      Navigator.of(context).pop(result);
    } on NetworkUncertainException catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _dialogError = e.message.trim().isNotEmpty
            ? e.message
            : 'Kết nối gián đoạn. Bấm Tham gia lại để kiểm tra với cùng khóa giao dịch.';
      });
    } on ApiError catch (e) {
      if (e.code != 'IDEMPOTENCY_IN_PROGRESS' &&
          e.code != 'NETWORK_ERROR' &&
          e.code != 'OFFLINE') {
        _pendingJoinKey = null;
      }
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _dialogError = _formatJoinCodeError(e);
      });
    } catch (_) {
      _pendingJoinKey = null;
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _dialogError = 'Không thể tham gia nhóm lúc này. Vui lòng thử lại.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_submitting,
      child: AlertDialog(
        key: const Key('join-group-by-code-dialog'),
        title: const Text('Tham gia bằng mã mời'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Nhập mã mời do chủ nhóm chia sẻ (ví dụ: EXMA7K9P).',
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('join-group-code-input'),
                controller: _codeCtrl,
                enabled: !_submitting,
                autofocus: true,
                maxLength: 32,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.done,
                onChanged: (_) {
                  _pendingJoinKey = null;
                  if (_dialogError != null) {
                    setState(() => _dialogError = null);
                  }
                },
                onSubmitted: _submitting ? null : (_) => _submit(),
                decoration: const InputDecoration(
                  labelText: 'Mã mời nhóm',
                  hintText: 'EXMA7K9P',
                  counterText: '',
                ),
              ),
              if (_dialogError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _dialogError!,
                  key: const Key('join-group-code-error'),
                  style: const TextStyle(
                    color: ExmaColors.dangerInk,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            key: const Key('cancel-join-group-by-code'),
            onPressed: _submitting ? null : () => Navigator.of(context).pop(),
            child: const Text('Hủy'),
          ),
          FilledButton(
            key: const Key('submit-join-group-by-code'),
            onPressed: _submitting ? null : _submit,
            child: Text(_submitting ? 'Đang tham gia…' : 'Tham gia'),
          ),
        ],
      ),
    );
  }
}
