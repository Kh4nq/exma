import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/exma_local_db.dart';
import '../../../core/storage/storage_providers.dart';
import '../../bills/application/bill_providers.dart';
import '../../bills/domain/bill_repository.dart';

final correctionMemoryProvider = Provider<CorrectionMemory?>((ref) {
  if (kIsWeb || ref.watch(demoModeProvider)) return null;
  return CorrectionMemory(ref.watch(exmaLocalDbProvider));
});

typedef CorrectionScope = ({String namespace, String context});
typedef LineEdit = ({String? ocrName, bool categoryEdited});
typedef CorrectionHint = ({String? name, ItemCategory? category});

CorrectionScope? correctionScope(
    SessionState session, String scope, String? group) {
  if (session.sessionExpired ||
      (!session.isGuest &&
          (!session.isAuthenticated || (session.userId ?? '').trim().isEmpty)))
    return null;
  if (scope == 'GROUP') {
    if (!session.isAuthenticated || group == null || group.trim().isEmpty)
      return null;
  } else if (group != null || (scope != 'PERSONAL' && scope != 'DIRECT')) {
    return null;
  }
  return (
    namespace: session.scopeNamespace,
    context: group == null ? scope : 'GROUP:$group'
  );
}

// Dropping accents, punctuation or digits can conflate distinct products.
String _key(String text) =>
    text.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// A draft retains edit provenance for later confirmation. It never votes.
/// Each confirmed bill contributes at most one vote per alternative.
class CorrectionMemory {
  const CorrectionMemory(this.db);
  final ExmaLocalDb db;
  static const maxLines = 500;

  Future<CorrectionHint> suggest(CorrectionScope scope, String name) async {
    final key = _key(name);
    const CorrectionHint empty = (name: null, category: null);
    if (key.isEmpty || key.length > 200) return empty;
    final rows = await (await db.database).query('ai_corrections',
        columns: ['bill_id', 'ocr_key', 'name', 'name_key', 'category'],
        where:
            'namespace = ? AND context = ? AND confirmed = 1 AND (ocr_key = ? OR name_key = ?)',
        whereArgs: [scope.namespace, scope.context, key, key],
        orderBy: 'id DESC',
        limit: maxLines);
    final names = <String, Set<String>>{};
    final labels = <String, String>{};
    final categories = <String, Set<String>>{};
    for (final row in rows) {
      final bill = row['bill_id'] as String;
      final target = row['name_key'] as String;
      if (row['ocr_key'] == key && target != key) {
        names.putIfAbsent(target, () => {}).add(bill);
        labels.putIfAbsent(target, () => row['name'] as String);
      }
      final category = row['category'] as String?;
      if (target == key && category != null) {
        categories.putIfAbsent(category, () => {}).add(bill);
      }
    }
    final code = _majority(categories);
    return (
      name: labels[_majority(names)],
      category: code == null ? null : ItemCategory.fromJson(code)
    );
  }

  String? _majority(Map<String, Set<String>> votes) {
    final count = votes.values.fold<int>(0, (n, v) => n + v.length);
    for (final entry in votes.entries) {
      if (entry.value.length * 2 > count) return entry.key;
    }
    return null;
  }

  Future<void> save(SessionState session, BillDetail bill,
      List<BillItemInput> items, Map<int, LineEdit> edits) async {
    final scope = correctionScope(session, bill.scope.jsonValue, bill.groupId);
    if (scope == null ||
        bill.ownerId != (session.userId ?? ExmaLocalDb.defaultGuestId) ||
        (bill.status != BillStatus.draft &&
            bill.status != BillStatus.confirmed) ||
        items.length != bill.items.length) return;
    final confirmed = bill.status == BillStatus.confirmed;
    await (await db.database).transaction((txn) async {
      // Replace pending evidence, including when a user removes a corrected line.
      await txn.delete('ai_corrections',
          where: 'namespace = ? AND bill_id = ? AND confirmed = 0',
          whereArgs: [scope.namespace, bill.id]);
      final batch = txn.batch();
      final valid = edits.entries.where((entry) =>
          entry.key >= 0 &&
          entry.key < items.length &&
          entry.key < bill.items.length);
      for (final entry in valid.take(maxLines)) {
        final i = entry.key;
        final item = items[i];
        final saved = bill.items[i];
        if (saved.name.trim() != item.name.trim() ||
            saved.categoryCode != item.categoryCode) continue;
        final edit = entry.value;
        final source = edit.ocrName?.trim() ?? '';
        final key = _key(item.name);
        final hasSource = source.isNotEmpty && source.length <= 200;
        if (!edit.categoryEdited &&
            (!hasSource || (confirmed && _key(source) == key))) continue;
        batch.rawInsert('''INSERT OR IGNORE INTO ai_corrections
        (namespace,context,bill_id,version,line,confirmed,ocr_key,name,name_key,category)
        VALUES (?,?,?,?,?,?,?,?,?,?)''', [
          scope.namespace,
          scope.context,
          bill.id,
          bill.version,
          i,
          confirmed ? 1 : 0,
          hasSource ? _key(source) : null,
          item.name.trim(),
          key,
          edit.categoryEdited ? item.categoryCode.jsonValue : null,
        ]);
      }
      await batch.commit(noResult: true);
      // Keep drafts and confirmed history under separate budgets.
      await txn.rawDelete('''DELETE FROM ai_corrections WHERE id IN
        (SELECT id FROM ai_corrections WHERE namespace = ? AND confirmed = ?
         ORDER BY id DESC LIMIT -1 OFFSET ?)''',
          [scope.namespace, confirmed ? 1 : 0, maxLines]);
    });
  }

  Future<Map<int, LineEdit>> restore(
      SessionState session, BillDetail bill) async {
    final scope = correctionScope(session, bill.scope.jsonValue, bill.groupId);
    if (scope == null ||
        bill.status != BillStatus.draft ||
        bill.ownerId != (session.userId ?? ExmaLocalDb.defaultGuestId))
      return {};
    final rows = await (await db.database).query('ai_corrections',
        where:
            'namespace = ? AND context = ? AND bill_id = ? AND version = ? AND confirmed = 0',
        whereArgs: [scope.namespace, scope.context, bill.id, bill.version]);
    final result = <int, LineEdit>{};
    for (final row in rows) {
      final index = row['line'] as int;
      if (index < 0 ||
          index >= bill.items.length ||
          bill.items[index].name.trim() != row['name']) continue;
      result[index] = (
        ocrName: row['ocr_key'] as String?,
        categoryEdited:
            row['category'] == bill.items[index].categoryCode.jsonValue
      );
    }
    return result;
  }
}
