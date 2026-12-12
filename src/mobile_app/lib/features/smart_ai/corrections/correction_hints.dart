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
  const CorrectionHints(
      {super.key,
      required this.scope,
      required this.name,
      required this.category,
      required this.onCategory,
      this.onName});
  final CorrectionScope scope;
  final String name;
  final ItemCategory category;
  final ValueChanged<String>? onName;
  final ValueChanged<ItemCategory> onCategory;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result =
        ref.watch(_hintProvider((scope: scope, name: name))).asData?.value;
    if (result == null) return const SizedBox.shrink();
    return Wrap(children: [
      if (onName != null && result.name != null && result.name != name)
        TextButton(
            onPressed: () => onName!(result.name!),
            child: Text('Dùng tên đã sửa: ${result.name}')),
      if (result.category != null && result.category != category)
        TextButton(
            onPressed: () => onCategory(result.category!),
            child: Text(
                'Dùng phân loại đã sửa: ${categoryLabel(result.category!)}')),
    ]);
  }
}
