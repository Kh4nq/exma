import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bills/application/bill_providers.dart';
import '../../bills/data/remote_bill_repository.dart';
import '../../smart_ai/beneficiaries/bill_repository_beneficiary_history.dart';
import '../../smart_ai/beneficiaries/history_beneficiary_suggester.dart';
import '../../smart_ai/domain/suggestions.dart';

// Keep provider errors inside Riverpod's dependency graph. Catching watch in
// a Consumer does not handle errors delivered to its existing subscription.
final _ocrSuggesterProvider = Provider<BeneficiarySuggester?>((ref) {
  try {
    return ref.watch(beneficiarySuggesterProvider);
  } catch (_) {
    return null;
  }
});

/// Formats selected or suggested beneficiary IDs concisely for OCR cards.
String formatBeneficiaryNames(
  List<String> ids,
  Map<String, String> nameById,
) {
  if (ids.isEmpty) return '';
  final names = <String>[
    for (final id in ids)
      (nameById[id]?.trim().isNotEmpty ?? false) ? nameById[id]!.trim() : id,
  ];
  if (names.length <= 3) return names.join(', ');
  return '${names.take(2).join(', ')} +${names.length - 2}';
}

/// Runs AI11 [BeneficiarySuggesterBatch.suggestBatch] safely for OCR review rows
/// and shields the UI from stale async results, scope changes, and revoked groups.
class OcrBeneficiaryBatchScope extends StatelessWidget {
  const OcrBeneficiaryBatchScope({
    super.key,
    required this.enabled,
    required this.scopeNamespace,
    required this.scope,
    required this.groupId,
    required this.allowedParticipants,
    required this.itemNames,
    required this.categoryCodes,
    required this.builder,
    this.suggesterOverride,
  });

  final bool enabled;
  final String? scopeNamespace;
  final String? scope;
  final String? groupId;
  final List<BillParticipant> allowedParticipants;
  final List<String> itemNames;
  final List<String?> categoryCodes;
  final BeneficiarySuggester? suggesterOverride;
  final Widget Function(
    BuildContext context,
    Map<int, BeneficiarySuggestion> suggestions,
    Set<String> activeAllowedIds,
    Future<bool> Function()? confirmAccess,
  ) builder;

  static List<String> _normalizedIds(List<BillParticipant> participants) {
    final ids = <String>[];
    final seen = <String>{};
    for (final p in participants) {
      final id = p.id.trim();
      if (id.isNotEmpty && seen.add(id)) {
        ids.add(id);
      }
    }
    return List<String>.unmodifiable(ids);
  }

  @override
  Widget build(BuildContext context) {
    final namespace = scopeNamespace?.trim() ?? '';
    final normalizedGroupId = groupId?.trim();
    final effectiveGroupId =
        (normalizedGroupId == null || normalizedGroupId.isEmpty)
            ? null
            : normalizedGroupId;
    final allowedIds = _normalizedIds(allowedParticipants);
    final validScopeArgs = enabled &&
        namespace.isNotEmpty &&
        ((scope == 'DIRECT' && effectiveGroupId == null) ||
            (scope == 'GROUP' && effectiveGroupId != null)) &&
        allowedIds.isNotEmpty;

    if (!validScopeArgs) {
      return builder(
        context,
        const <int, BeneficiarySuggestion>{},
        const <String>{},
        null,
      );
    }

    return Consumer(
      builder: (context, ref, _) {
        final session = ref.watch(billSessionProvider);
        final sessionUserId = session.userId?.trim() ?? '';
        final sessionValid = !session.sessionExpired &&
            ((session.isAuthenticated && sessionUserId.isNotEmpty) ||
                session.isGuest) &&
            session.scopeNamespace == namespace &&
            (scope != 'GROUP' ||
                (session.isAuthenticated &&
                    allowedIds.contains(sessionUserId)));

        if (!sessionValid) {
          return builder(
            context,
            const <int, BeneficiarySuggestion>{},
            const <String>{},
            null,
          );
        }

        final suggester = suggesterOverride ?? ref.watch(_ocrSuggesterProvider);

        return _OcrBeneficiaryBatchLoader(
          suggester: suggester,
          scopeNamespace: namespace,
          scope: scope!,
          groupId: effectiveGroupId,
          allowedParticipantIds: allowedIds,
          itemNames: List<String>.unmodifiable(itemNames),
          categoryCodes: List<String?>.unmodifiable(categoryCodes),
          builder: builder,
        );
      },
    );
  }
}

class _OcrBeneficiaryBatchLoader extends StatefulWidget {
  const _OcrBeneficiaryBatchLoader({
    required this.suggester,
    required this.scopeNamespace,
    required this.scope,
    required this.groupId,
    required this.allowedParticipantIds,
    required this.itemNames,
    required this.categoryCodes,
    required this.builder,
  });

  final BeneficiarySuggester? suggester;
  final String scopeNamespace;
  final String scope;
  final String? groupId;
  final List<String> allowedParticipantIds;
  final List<String> itemNames;
  final List<String?> categoryCodes;
  final Widget Function(
    BuildContext context,
    Map<int, BeneficiarySuggestion> suggestions,
    Set<String> activeAllowedIds,
    Future<bool> Function()? confirmAccess,
  ) builder;

  @override
  State<_OcrBeneficiaryBatchLoader> createState() =>
      _OcrBeneficiaryBatchLoaderState();
}

class _OcrBeneficiaryBatchLoaderState
    extends State<_OcrBeneficiaryBatchLoader> {
  int _requestToken = 0;
  Future<bool> Function()? _confirmAccess;
  Map<int, BeneficiarySuggestion> _suggestions =
      const <int, BeneficiarySuggestion>{};

  bool _sameRequest(_OcrBeneficiaryBatchLoader oldWidget) =>
      identical(oldWidget.suggester, widget.suggester) &&
      oldWidget.scopeNamespace == widget.scopeNamespace &&
      oldWidget.scope == widget.scope &&
      oldWidget.groupId == widget.groupId &&
      listEquals(
        oldWidget.allowedParticipantIds,
        widget.allowedParticipantIds,
      ) &&
      listEquals(oldWidget.itemNames, widget.itemNames) &&
      listEquals(oldWidget.categoryCodes, widget.categoryCodes);

  @override
  void initState() {
    super.initState();
    _scheduleLoad();
  }

  @override
  void didUpdateWidget(covariant _OcrBeneficiaryBatchLoader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_sameRequest(oldWidget)) {
      _requestToken++;
      _confirmAccess = null;
      _suggestions = const <int, BeneficiarySuggestion>{};
      _scheduleLoad();
    }
  }

  @override
  void dispose() {
    _requestToken++;
    super.dispose();
  }

  void _scheduleLoad() {
    final suggester = widget.suggester;
    if (suggester == null ||
        suggester is! BatchBeneficiarySuggester ||
        widget.scopeNamespace.isEmpty ||
        (widget.scope != 'DIRECT' && widget.scope != 'GROUP') ||
        (widget.scope == 'GROUP' && widget.groupId == null) ||
        (widget.scope == 'DIRECT' && widget.groupId != null) ||
        widget.allowedParticipantIds.isEmpty ||
        widget.itemNames.every((name) => name.isEmpty)) {
      return;
    }

    final token = ++_requestToken;
    final itemNames = List<String>.unmodifiable(widget.itemNames);
    final categoryCodes = List<String?>.unmodifiable(widget.categoryCodes);
    final allowedIds = List<String>.unmodifiable(widget.allowedParticipantIds);
    final allowedSet = Set<String>.unmodifiable(allowedIds);
    final namespace = widget.scopeNamespace;
    final groupId = widget.scope == 'GROUP' ? widget.groupId : null;

    unawaited(
      _runBatch(
        suggester: suggester,
        token: token,
        itemNames: itemNames,
        categoryCodes: categoryCodes,
        allowedIds: allowedIds,
        allowedSet: allowedSet,
        namespace: namespace,
        groupId: groupId,
      ),
    );
  }

  static bool _sameHistory(
    List<BeneficiaryHistoryItem> before,
    List<BeneficiaryHistoryItem> after,
  ) {
    if (before.length != after.length) return false;
    for (var i = 0; i < before.length; i++) {
      final a = before[i];
      final b = after[i];
      if (a.billId != b.billId ||
          a.scopeNamespace != b.scopeNamespace ||
          a.groupId != b.groupId ||
          a.status != b.status ||
          a.itemName != b.itemName ||
          a.categoryCode != b.categoryCode ||
          a.recordedAt != b.recordedAt ||
          !listEquals(a.beneficiaryIds, b.beneficiaryIds)) {
        return false;
      }
    }
    return true;
  }

  Future<void> _runBatch({
    required BeneficiarySuggester suggester,
    required int token,
    required List<String> itemNames,
    required List<String?> categoryCodes,
    required List<String> allowedIds,
    required Set<String> allowedSet,
    required String namespace,
    required String? groupId,
  }) async {
    try {
      Future<bool> Function()? confirmAccess;
      // Account cache eviction need not change the group or the provider.
      // Score one immutable snapshot and recheck it before display and tap.
      if (suggester is HistoryBeneficiarySuggester) {
        final source = suggester.source;
        if (source is BillRepositoryBeneficiaryHistorySource &&
            source.repository is RemoteBillRepository) {
          Future<List<BeneficiaryHistoryItem>> readHistory() =>
              source.load(scopeNamespace: namespace, groupId: groupId);
          final snapshot = await readHistory();
          if (!mounted || token != _requestToken || snapshot.isEmpty) return;
          suggester = HistoryBeneficiarySuggester(
            InMemoryBeneficiaryHistory(snapshot),
            categoryClassifier: suggester.categoryClassifier,
          );
          Future<bool>? accessCheck;
          Future<bool> checkAccess() async {
            if (!mounted || token != _requestToken) return false;
            var current = false;
            try {
              // Equivalent cache rewrites preserve the suggestion.
              current = _sameHistory(snapshot, await readHistory());
            } catch (_) {
              // A disposed history source also revokes the pending result.
            }
            if (!mounted || token != _requestToken) return false;
            if (!current) {
              setState(() {
                _requestToken++;
                _suggestions = const {};
              });
            }
            return current;
          }

          confirmAccess = () => accessCheck ??=
              checkAccess().whenComplete(() => accessCheck = null);
        }
      }
      final raw = await suggester.suggestBatch(
        itemNames: itemNames,
        scopeNamespace: namespace,
        groupId: groupId,
        allowedParticipantIds: allowedIds,
        categoryCodes: categoryCodes,
      );
      if (!mounted || token != _requestToken) return;

      if (raw.isNotEmpty && confirmAccess != null && !await confirmAccess()) {
        return;
      }
      if (!mounted || token != _requestToken) return;
      final filtered = <int, BeneficiarySuggestion>{};
      for (final entry in raw.entries) {
        final idx = entry.key;
        final candidate = entry.value;
        if (idx < 0 || idx >= itemNames.length || itemNames[idx].isEmpty) {
          continue;
        }
        if (candidate.beneficiaryIds.isEmpty ||
            !candidate.beneficiaryIds.every(allowedSet.contains)) {
          continue;
        }
        filtered[idx] = candidate;
      }

      setState(() {
        _confirmAccess = confirmAccess;
        _suggestions = Map<int, BeneficiarySuggestion>.unmodifiable(filtered);
      });
    } catch (_) {
      if (mounted && token == _requestToken && _suggestions.isNotEmpty) {
        setState(() {
          _suggestions = const <int, BeneficiarySuggestion>{};
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => widget.builder(
        context,
        _suggestions,
        Set<String>.unmodifiable(widget.allowedParticipantIds),
        _confirmAccess,
      );
}
