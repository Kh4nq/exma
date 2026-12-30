import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../app/theme.dart';
import '../../../core/network/api_error.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../application/group_providers.dart';

/// Create a new group where the creator becomes `OWNER` (`UI-19` / `UC-08`).
class GroupCreateScreen extends ConsumerStatefulWidget {
  const GroupCreateScreen({super.key});

  @override
  ConsumerState<GroupCreateScreen> createState() => _GroupCreateScreenState();
}

class _GroupCreateScreenState extends ConsumerState<GroupCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  int _sessionGeneration = 0;
  bool _busy = false;
  String? _error;
  String? _pendingKey;

  bool _didSessionChange(SessionState? prev, SessionState next) {
    if (prev == null) return false;
    return prev.mode != next.mode ||
        prev.userId != next.userId ||
        prev.scopeNamespace != next.scopeNamespace ||
        prev.sessionExpired != next.sessionExpired;
  }

  bool _isSameSession(
    SessionState current, {
    required AppMode expectedMode,
    required String expectedUserId,
    required String expectedNamespace,
  }) =>
      current.isAuthenticated &&
      !current.sessionExpired &&
      current.mode == expectedMode &&
      current.userId == expectedUserId &&
      current.scopeNamespace == expectedNamespace;

  void _resetSessionScopedState() {
    _sessionGeneration++;
    _busy = false;
    _error = null;
    _pendingKey = null;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final session = ref.read(billSessionProvider);
    if (!session.isAuthenticated ||
        session.sessionExpired ||
        session.userId == null ||
        session.userId!.isEmpty) {
      return;
    }

    final expectedGen = _sessionGeneration;
    final expectedMode = session.mode;
    final expectedUserId = session.userId!;
    final expectedNamespace = session.scopeNamespace;
    final key = _pendingKey ?? const Uuid().v4();
    setState(() {
      _busy = true;
      _error = null;
      _pendingKey = key;
    });

    try {
      final created = await ref.read(groupRepositoryProvider).createGroup(
            name: _nameCtrl.text,
            description: _descCtrl.text,
            idempotencyKey: key,
          );
      if (!mounted ||
          expectedGen != _sessionGeneration ||
          !_isSameSession(
            ref.read(billSessionProvider),
            expectedMode: expectedMode,
            expectedUserId: expectedUserId,
            expectedNamespace: expectedNamespace,
          )) {
        return;
      }
      _pendingKey = null;
      ref.invalidate(groupsListProvider);
      if (context.canPop()) {
        context.pushReplacement('/groups/${created.id}');
      } else {
        context.go('/groups/${created.id}');
      }
    } on NetworkUncertainException {
      if (!mounted ||
          expectedGen != _sessionGeneration ||
          !_isSameSession(
            ref.read(billSessionProvider),
            expectedMode: expectedMode,
            expectedUserId: expectedUserId,
            expectedNamespace: expectedNamespace,
          )) {
        return;
      }
      setState(() {
        _busy = false;
        _error =
            'Kết nối gián đoạn khi tạo nhóm. Bấm lại để kiểm tra với cùng khóa giao dịch.';
      });
    } on ApiError catch (e) {
      if (!mounted ||
          expectedGen != _sessionGeneration ||
          !_isSameSession(
            ref.read(billSessionProvider),
            expectedMode: expectedMode,
            expectedUserId: expectedUserId,
            expectedNamespace: expectedNamespace,
          )) {
        return;
      }
      if (e.code != 'IDEMPOTENCY_IN_PROGRESS' &&
          e.code != 'NETWORK_ERROR' &&
          e.code != 'OFFLINE') {
        _pendingKey = null;
      }
      setState(() {
        _busy = false;
        _error = formatGroupApiError(
          e,
          fallback: 'Không thể tạo nhóm. Vui lòng thử lại.',
        );
      });
    } catch (_) {
      if (!mounted ||
          expectedGen != _sessionGeneration ||
          !_isSameSession(
            ref.read(billSessionProvider),
            expectedMode: expectedMode,
            expectedUserId: expectedUserId,
            expectedNamespace: expectedNamespace,
          )) {
        return;
      }
      _pendingKey = null;
      setState(() {
        _busy = false;
        _error = 'Không thể tạo nhóm. Vui lòng thử lại.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<SessionState>(billSessionProvider, (prev, next) {
      if (_didSessionChange(prev, next)) {
        setState(_resetSessionScopedState);
      }
    });
    final canPop = Navigator.of(context).canPop();
    return PopScope(
      canPop: !_busy,
      child: BillPage(
        title: 'Tạo nhóm',
        actions: !canPop
            ? [
                TextButton(
                  key: const Key('create-group-back-groups'),
                  onPressed: _busy ? null : () => context.go('/groups'),
                  child: const Text('Nhóm của bạn'),
                ),
              ]
            : null,
        bottom: FilledButton(
          key: const Key('submit-create-group'),
          onPressed: _busy ? null : _submit,
          child: Text(
            _busy ? 'Đang tạo…' : 'Tạo nhóm',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        children: [
          const Text('Gom hóa đơn chung theo một bối cảnh.'),
          const SizedBox(height: 16),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _error!,
                style: const TextStyle(color: ExmaColors.dangerInk),
              ),
            ),
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ExmaFieldCard(
                  child: TextFormField(
                    key: const Key('group-name-field'),
                    controller: _nameCtrl,
                    maxLength: 120,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => _pendingKey = null,
                    decoration: exmaEmbeddedDecoration(
                      labelText: 'Tên nhóm',
                      hintText: 'Ví dụ: Chuyến đi cuối tuần',
                    ).copyWith(counterText: ''),
                    validator: (v) => (v ?? '').trim().isEmpty
                        ? 'Vui lòng nhập tên nhóm'
                        : null,
                  ),
                ),
                ExmaFieldCard(
                  child: TextFormField(
                    key: const Key('group-description-field'),
                    controller: _descCtrl,
                    maxLength: 500,
                    maxLines: 2,
                    onChanged: (_) => _pendingKey = null,
                    decoration: exmaEmbeddedDecoration(
                      labelText: 'Mô tả',
                      hintText: 'Chi phí sinh hoạt hoặc chuyến đi chung',
                    ).copyWith(counterText: ''),
                  ),
                ),
                const SizedBox(height: 6),
                const ExmaCalloutCard(
                  title: 'Thành viên',
                  accentBar: true,
                  child: Text(
                    'Bạn trở thành Chủ nhóm và có thể tạo mã mời hoặc mời người quen qua email ngay sau khi tạo.',
                    style: TextStyle(color: ExmaColors.pastelInk),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
