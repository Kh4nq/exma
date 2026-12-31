import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/bill_editor_controller.dart';
import '../application/bill_refresh.dart';

enum _Decision { stay, discard, save }

/// The caller still owns the pending photo until the exit is approved.
Future<bool> resolveDraftEditsBeforeExit(
  BuildContext context,
  WidgetRef ref,
  BillEditorController c, {
  required bool Function() isCurrent,
  String? validationError,
}) async {
  if (!isCurrent()) return false;
  if (!c.hasUnsavedChanges) return true;
  final decision = await showDialog<_Decision>(
    context: context,
    barrierDismissible: false,
    builder: (dialog) => AlertDialog(
      key: const Key('pending-edits-dialog'),
      title: const Text('Lưu thay đổi vào bản nháp?'),
      content: Text(c.pendingImagePath == null
          ? 'Bạn đã chỉnh sửa hóa đơn sau lần lưu gần nhất.'
          : 'Bạn đã chỉnh sửa hóa đơn sau lần lưu gần nhất. '
              'Ảnh chưa gắn sẽ chỉ bị bỏ khi bạn rời màn hình.'),
      actions: [
        TextButton(
          key: const Key('pending-edits-stay'),
          onPressed: () => Navigator.pop(dialog, _Decision.stay),
          child: const Text('Ở lại'),
        ),
        TextButton(
          key: const Key('pending-edits-discard'),
          onPressed: () => Navigator.pop(dialog, _Decision.discard),
          child: const Text('Bỏ thay đổi'),
        ),
        FilledButton(
          key: const Key('pending-edits-save'),
          onPressed: () => Navigator.pop(dialog, _Decision.save),
          child: const Text('Lưu bản nháp'),
        ),
      ],
    ),
  );
  if (!context.mounted || !isCurrent()) return false;
  if (decision == _Decision.discard) return true;
  if (decision != _Decision.save || c.locked) return false;
  if (validationError != null) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(validationError)),
    );
    return false;
  }
  await c.submit(confirm: false, attachPendingImage: false);
  if (!context.mounted ||
      !isCurrent() ||
      c.error != null ||
      c.uncertain != null ||
      c.hasUnsavedChanges) {
    return false;
  }
  invalidateBillViews(ref, confirmed: false, billId: c.saved!.id);
  return true;
}
