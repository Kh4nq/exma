import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../app/theme.dart';
import '../../../core/network/api_error.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../application/group_providers.dart';
import 'group_ui_helpers.dart';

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
  bool _busy = false;
  String? _error;
  String? _pendingKey;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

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
      _pendingKey = null;
      if (!mounted) return;
      ref.invalidate(groupsListProvider);
      if (context.canPop()) {
        context.pushReplacement('/groups/${created.id}');
      } else {
        context.go('/groups/${created.id}');
      }
    } on NetworkUncertainException {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error =
            'Kết nối gián đoạn khi tạo nhóm. Bấm lại để kiểm tra với cùng khóa giao dịch.';
      });
    } on ApiError catch (e) {
      _pendingKey = null;
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = formatGroupApiError(
          e,
          fallback: 'Không thể tạo nhóm. Vui lòng thử lại.',
        );
      });
    } catch (_) {
      _pendingKey = null;
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Không thể tạo nhóm. Vui lòng thử lại.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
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
            _busy ? 'Đang tạo…' : 'Tạo nhóm và mời người',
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
                TextFormField(
                  key: const Key('group-name-field'),
                  controller: _nameCtrl,
                  maxLength: 120,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Tên nhóm',
                    hintText: 'Ví dụ: Chuyến đi cuối tuần',
                  ),
                  validator: (v) => (v ?? '').trim().isEmpty
                      ? 'Vui lòng nhập tên nhóm'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('group-description-field'),
                  controller: _descCtrl,
                  maxLength: 500,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Mô tả',
                    hintText: 'Chi phí sinh hoạt hoặc chuyến đi chung',
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: ExmaColors.pastel,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Thành viên',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: ExmaColors.olive,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Bạn trở thành Chủ nhóm và có thể mời người quen qua email ngay sau khi tạo.',
                        style: TextStyle(color: ExmaColors.pastelInk),
                      ),
                    ],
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
