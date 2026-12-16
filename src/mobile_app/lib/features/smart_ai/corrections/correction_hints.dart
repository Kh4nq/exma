import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bills/application/bill_providers.dart';
import '../../bills/domain/bill_repository.dart';
import '../../bills/presentation/bill_widgets.dart';
import 'correction_memory.dart';

typedef _Query = ({CorrectionScope scope, String name});

final _hintProvider = FutureProvider.autoDispose
    .family<CorrectionHint?, _Query>((ref, query) async {
  final session = ref.watch(billSessionProvider);
  final memory = ref.watch(correctionMemoryProvider);
  if (memory == null ||
      session.mode == AppMode.unauthenticated ||
      session.sessionExpired ||
      session.scopeNamespace != query.scope.namespace ||
      query.name.trim().isEmpty) return null;
  var active = true;
  final ready = Completer<void>();
  final timer = Timer(const Duration(milliseconds: 250), ready.complete);
  ref.onDispose(() {
    active = false;
    timer.cancel();
    if (!ready.isCompleted) ready.complete();
  });
  await ready.future;
  if (!active) return null;
  return memory.suggest(query.scope, query.name);
});

/// No controller changes until the user explicitly chooses a field.
class CorrectionHints extends ConsumerWidget {
  const CorrectionHints({
    super.key,
    required this.scope,
    required this.name,
    required this.category,
    required this.onCategory,
    this.onName,
    this.keyPrefix,
  });

  final CorrectionScope scope;
  final String name;
  final ItemCategory category;
  final ValueChanged<String>? onName;
  final ValueChanged<ItemCategory> onCategory;
  final String? keyPrefix;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result =
        ref.watch(_hintProvider((scope: scope, name: name))).asData?.value;
    if (result == null) return const SizedBox.shrink();
    final hasName = onName != null && result.name != null && result.name != name;
    final hasCategory = result.category != null && result.category != category;
    if (!hasName && !hasCategory) return const SizedBox.shrink();
    final prefix = keyPrefix == null ? '' : '$keyPrefix-';
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        if (hasName)
          ActionChip(
            key: Key('${prefix}correction-chip-name'),
            avatar: const Icon(Icons.auto_fix_high_outlined, size: 16),
            materialTapTargetSize: MaterialTapTargetSize.padded,
            label: Text('Dùng tên đã sửa: ${result.name}'),
            onPressed: () => onName!(result.name!),
          ),
        if (hasCategory)
          ActionChip(
            key: Key('${prefix}correction-chip-category'),
            avatar: const Icon(Icons.category_outlined, size: 16),
            materialTapTargetSize: MaterialTapTargetSize.padded,
            label: Text(
              'Dùng phân loại đã sửa: ${categoryLabel(result.category!)}',
            ),
            onPressed: () => onCategory(result.category!),
          ),
      ],
    );
  }
}
