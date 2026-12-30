import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals, setEquals;

import '../../../core/domain/vi_text_normalizer.dart';
import '../../../shared/enums.dart';
import '../domain/suggestions.dart';

/// The original allocation of one item from a locally visible bill.
class BeneficiaryHistoryItem {
  BeneficiaryHistoryItem({
    required this.billId,
    required this.scopeNamespace,
    required this.groupId,
    required this.status,
    required this.itemName,
    required Iterable<String> beneficiaryIds,
    this.categoryCode,
    this.recordedAt,
  }) : beneficiaryIds = List.unmodifiable(beneficiaryIds);

  final String billId;
  final String scopeNamespace;
  final String? groupId;
  final BillStatus status;
  final String itemName;
  final List<String> beneficiaryIds;
  final String? categoryCode;
  final DateTime? recordedAt;
}

abstract class BeneficiaryHistorySource {
  /// Return rows visible in this local session and exact group (null means
  /// bills without a group). Apply repository access rules before projecting.
  Future<List<BeneficiaryHistoryItem>> load({
    required String scopeNamespace,
    required String? groupId,
  });
}

class InMemoryBeneficiaryHistory implements BeneficiaryHistorySource {
  InMemoryBeneficiaryHistory(Iterable<BeneficiaryHistoryItem> items)
      : _items = List.unmodifiable(items);

  final List<BeneficiaryHistoryItem> _items;

  @override
  Future<List<BeneficiaryHistoryItem>> load({
    required String scopeNamespace,
    required String? groupId,
  }) async =>
      _items
          .where((item) =>
              item.scopeNamespace == scopeNamespace && item.groupId == groupId)
          .toList(growable: false);
}

class _ComboVotes {
  _ComboVotes(this.ids);
  final List<String> ids;
  final Set<String> bills = <String>{};
}

class _FuzzyComboVotes {
  _FuzzyComboVotes(this.ids);
  final List<String> ids;
  final Map<String, double> billScores = <String, double>{};
  double bestScore = 0.0;

  void record(String billId, double score) {
    final prev = billScores[billId];
    if (prev == null || score > prev) {
      billScores[billId] = score;
    }
    if (score > bestScore) {
      bestScore = score;
    }
  }

  double get weightedSupport =>
      billScores.values.fold<double>(0.0, (sum, value) => sum + value);
}

class _IndexedItemEntry {
  _IndexedItemEntry(this.normalizedName, this.tokens);
  final String normalizedName;
  final List<String> tokens;
  final Map<String, _ComboVotes> combos = <String, _ComboVotes>{};
}

typedef _ItemQuery = ({String raw, String normalized, String? category});

class _PreparedHistoryIndex {
  _PreparedHistoryIndex({
    required this.exactByName,
    required this.fuzzyEntries,
    required this.byCategory,
    required this.recentGroupCombos,
  });

  final Map<String, _IndexedItemEntry> exactByName;
  final List<_IndexedItemEntry> fuzzyEntries;
  final Map<String, Map<String, _ComboVotes>> byCategory;
  final Map<String, _ComboVotes> recentGroupCombos;

  // Reuse unchanged rows when one item is edited or the draft is reordered.
  // A new scope, membership or history snapshot creates a fresh index.
  Map<_ItemQuery, BeneficiarySuggestion?> previousBatch = {};
}

class HistoryBeneficiarySuggester implements BatchBeneficiarySuggester {
  HistoryBeneficiarySuggester(
    this.source, {
    this.categoryClassifier,
  });

  final BeneficiaryHistorySource source;
  final CategoryClassifier? categoryClassifier;

  // Keep only the last index. Always reload the source first so revocations,
  // expiry and edits remain authoritative, even with identical item names.
  ({
    String namespace,
    String? groupId,
    Set<String> allowed,
    List<BeneficiaryHistoryItem> rows,
    _PreparedHistoryIndex index,
  })? _last;

  static const int _recentGroupBillCap = 20;
  static const double _fuzzyScoreThreshold = 0.65;
  static const double _dominanceThreshold = 0.60;

  @override
  Future<BeneficiarySuggestion?> suggest({
    required String itemName,
    required String scopeNamespace,
    String? groupId,
    required List<String> allowedParticipantIds,
  }) async {
    final batch = await suggestBatch(
      itemNames: [itemName],
      scopeNamespace: scopeNamespace,
      groupId: groupId,
      allowedParticipantIds: allowedParticipantIds,
    );
    return batch[0];
  }

  @override
  Future<Map<int, BeneficiarySuggestion>> suggestBatch({
    required List<String> itemNames,
    required String scopeNamespace,
    String? groupId,
    required List<String> allowedParticipantIds,
    List<String?>? categoryCodes,
  }) async {
    final allowed = allowedParticipantIds.where((id) => id.isNotEmpty).toSet();
    if (itemNames.isEmpty || scopeNamespace.trim().isEmpty || allowed.isEmpty) {
      return const {};
    }

    // The editor may reorder or remove items while SQLite is loading.
    final normalizedQueries = <int, _ItemQuery>{};
    for (var i = 0; i < itemNames.length; i++) {
      final norm = normalizeVietnameseText(itemNames[i]);
      if (norm.isNotEmpty) {
        normalizedQueries[i] = (
          raw: itemNames[i],
          normalized: norm,
          category: categoryCodes != null && i < categoryCodes.length
              ? categoryCodes[i]
              : null,
        );
      }
    }
    if (normalizedQueries.isEmpty) {
      return const {};
    }

    final rows = await source.load(
      scopeNamespace: scopeNamespace,
      groupId: groupId,
    );
    if (rows.isEmpty) {
      _last = null;
      return const {};
    }

    final cached = _last;
    final _PreparedHistoryIndex index;
    if (cached != null &&
        cached.namespace == scopeNamespace &&
        cached.groupId == groupId &&
        setEquals(cached.allowed, allowed) &&
        listEquals(cached.rows, rows)) {
      index = cached.index;
    } else {
      index = _buildIndex(
        rows: rows,
        scopeNamespace: scopeNamespace,
        groupId: groupId,
        allowed: allowed,
      );
      // Rows are immutable, but a history source can reuse its list buffer.
      _last = (
        namespace: scopeNamespace,
        groupId: groupId,
        allowed: allowed,
        rows: List<BeneficiaryHistoryItem>.of(rows, growable: false),
        index: index,
      );
    }

    final results = <int, BeneficiarySuggestion>{};
    final batch = <_ItemQuery, BeneficiarySuggestion?>{};
    for (final entry in normalizedQueries.entries) {
      final query = entry.value;
      final suggestion = batch.putIfAbsent(query, () {
        if (index.previousBatch.containsKey(query)) {
          return index.previousBatch[query];
        }
        return _resolveFromIndex(
          index: index,
          rawName: query.raw,
          normalizedQuery: query.normalized,
          explicitCategoryCode: query.category,
          groupId: groupId,
        );
      });
      if (suggestion != null) results[entry.key] = suggestion;
    }
    index.previousBatch = batch;
    return Map<int, BeneficiarySuggestion>.unmodifiable(results);
  }

  _PreparedHistoryIndex _buildIndex({
    required List<BeneficiaryHistoryItem> rows,
    required String scopeNamespace,
    required String? groupId,
    required Set<String> allowed,
  }) {
    final fuzzyEntriesByName = <String, _IndexedItemEntry>{};
    final byCategory = <String, Map<String, _ComboVotes>>{};
    final validGroupRows = <({
      String billId,
      String comboKey,
      List<String> ids,
      DateTime? recordedAt,
      int order,
    })>[];

    final normalizedNames = <String, String>{};
    final comboCache = <String, ({String key, List<String> ids})>{};
    var order = 0;

    for (final row in rows) {
      if (row.scopeNamespace != scopeNamespace ||
          row.groupId != groupId ||
          row.status != BillStatus.confirmed ||
          row.billId.trim().isEmpty ||
          row.beneficiaryIds.isEmpty ||
          !row.beneficiaryIds.every(allowed.contains)) {
        continue;
      }

      final ids = row.beneficiaryIds.length == 1
          ? row.beneficiaryIds
          : (row.beneficiaryIds.toSet().toList()..sort());
      final rawKey = ids.join('\u0000');
      final combo = comboCache.putIfAbsent(
        rawKey,
        () => (key: jsonEncode(ids), ids: List.unmodifiable(ids)),
      );

      final normName = normalizedNames.putIfAbsent(
          row.itemName, () => normalizeVietnameseText(row.itemName));
      if (normName.isNotEmpty) {
        final indexedEntry = fuzzyEntriesByName.putIfAbsent(
          normName,
          () => _IndexedItemEntry(normName, _tokenize(normName)),
        );
        indexedEntry.combos
            .putIfAbsent(combo.key, () => _ComboVotes(combo.ids))
            .bills
            .add(row.billId);
      }

      var catCode = row.categoryCode?.trim();
      if ((catCode == null || catCode.isEmpty) && categoryClassifier != null) {
        final classified = categoryClassifier!.classify(row.itemName);
        if (!classified.isFallback &&
            classified.categoryCode != 'UNCATEGORIZED') {
          catCode = classified.categoryCode;
        }
      }
      if (catCode != null && catCode.isNotEmpty && catCode != 'UNCATEGORIZED') {
        final catCombos =
            byCategory.putIfAbsent(catCode, () => <String, _ComboVotes>{});
        catCombos
            .putIfAbsent(combo.key, () => _ComboVotes(combo.ids))
            .bills
            .add(row.billId);
      }

      if (groupId != null) {
        validGroupRows.add((
          billId: row.billId,
          comboKey: combo.key,
          ids: combo.ids,
          recordedAt: row.recordedAt,
          order: order++,
        ));
      }
    }

    final recentGroupCombos = <String, _ComboVotes>{};
    if (groupId != null && validGroupRows.isNotEmpty) {
      final latestBillTimestamps = <String, ({DateTime? at, int order})>{};
      for (final row in validGroupRows) {
        final prev = latestBillTimestamps[row.billId];
        if (prev == null) {
          latestBillTimestamps[row.billId] =
              (at: row.recordedAt, order: row.order);
        }
      }
      final sortedBills = latestBillTimestamps.entries.toList()
        ..sort((a, b) {
          final aAt = a.value.at;
          final bAt = b.value.at;
          if (aAt != null && bAt != null) {
            final cmp = bAt.compareTo(aAt);
            if (cmp != 0) return cmp;
          } else if (aAt != null) {
            return -1;
          } else if (bAt != null) {
            return 1;
          }
          return a.value.order.compareTo(b.value.order);
        });
      final allowedRecentBills =
          sortedBills.take(_recentGroupBillCap).map((e) => e.key).toSet();
      for (final row in validGroupRows) {
        if (!allowedRecentBills.contains(row.billId)) continue;
        recentGroupCombos
            .putIfAbsent(row.comboKey, () => _ComboVotes(row.ids))
            .bills
            .add(row.billId);
      }
    }

    return _PreparedHistoryIndex(
      exactByName: fuzzyEntriesByName,
      fuzzyEntries: fuzzyEntriesByName.values.toList(growable: false),
      byCategory: byCategory,
      recentGroupCombos: recentGroupCombos,
    );
  }

  BeneficiarySuggestion? _resolveFromIndex({
    required _PreparedHistoryIndex index,
    required String rawName,
    required String normalizedQuery,
    required String? explicitCategoryCode,
    required String? groupId,
  }) {
    // Tier 1: Exact normalized Vietnamese match (preserves AI5 behavior).
    final exactCandidates = index.exactByName[normalizedQuery]?.combos;
    if (exactCandidates != null && exactCandidates.isNotEmpty) {
      final ranked = exactCandidates.values.toList()
        ..sort((a, b) {
          final count = b.bills.length.compareTo(a.bills.length);
          return count != 0 ? count : _compareIds(a.ids, b.ids);
        });
      final best = ranked.first;
      final count = best.bills.length;
      return BeneficiarySuggestion(
        beneficiaryIds: best.ids,
        matchCount: count,
        reasonText:
            'Cùng món và tổ hợp người hưởng trong $count hóa đơn đã xác nhận.',
        // Keep AI5 tie-breaking. A name match can have conflicting votes.
        confidence: count / ranked.fold<int>(0, (n, c) => n + c.bills.length),
      );
    }

    // Tier 2: Vietnamese token-overlap / orthography / edit-1 fuzzy match.
    final qTokens = _tokenize(normalizedQuery);
    if (qTokens.isNotEmpty && index.fuzzyEntries.isNotEmpty) {
      final fuzzyCombos = <String, _FuzzyComboVotes>{};
      for (final entry in index.fuzzyEntries) {
        final score = _vietnameseFuzzyScore(
          normalizedQuery,
          qTokens,
          entry.normalizedName,
          entry.tokens,
        );
        if (score < _fuzzyScoreThreshold) continue;
        for (final comboEntry in entry.combos.entries) {
          final target = fuzzyCombos.putIfAbsent(
            comboEntry.key,
            () => _FuzzyComboVotes(comboEntry.value.ids),
          );
          for (final billId in comboEntry.value.bills) {
            target.record(billId, score);
          }
        }
      }

      if (fuzzyCombos.isNotEmpty) {
        final ranked = fuzzyCombos.values.toList()
          ..sort((a, b) {
            final supportCmp = b.weightedSupport.compareTo(a.weightedSupport);
            if (supportCmp != 0) return supportCmp;
            final countCmp = b.billScores.length.compareTo(a.billScores.length);
            if (countCmp != 0) return countCmp;
            return _compareIds(a.ids, b.ids);
          });
        final best = ranked.first;
        final totalSupport =
            ranked.fold<double>(0.0, (sum, c) => sum + c.weightedSupport);
        final dominance =
            totalSupport > 0 ? best.weightedSupport / totalSupport : 0.0;
        if (ranked.length > 1 &&
            (dominance < _dominanceThreshold ||
                (best.weightedSupport - ranked[1].weightedSupport).abs() <
                    1e-6)) {
          // Ambiguous fuzzy evidence: abstain instead of guessing.
          return null;
        }
        final count = best.billScores.length;
        final confidence = double.parse(
          (best.bestScore * dominance).clamp(0.65, 0.95).toStringAsFixed(2),
        );
        return BeneficiarySuggestion(
          beneficiaryIds: best.ids,
          matchCount: count,
          reasonText:
              'Gợi ý gần đúng theo tên món trong $count hóa đơn đã xác nhận.',
          confidence: confidence,
        );
      }
    }

    // Tier 3A: Dominant category fallback.
    var effectiveCategory = explicitCategoryCode?.trim();
    if ((effectiveCategory == null || effectiveCategory.isEmpty) &&
        categoryClassifier != null) {
      final classified = categoryClassifier!.classify(rawName);
      if (!classified.isFallback &&
          classified.categoryCode != 'UNCATEGORIZED') {
        effectiveCategory = classified.categoryCode;
      }
    }
    if (effectiveCategory != null &&
        effectiveCategory.isNotEmpty &&
        effectiveCategory != 'UNCATEGORIZED') {
      final catCandidates = index.byCategory[effectiveCategory];
      if (catCandidates != null && catCandidates.isNotEmpty) {
        final catSuggestion = _pickDominantFallback(
          catCandidates.values,
          minBills: 2,
          minDominance: _dominanceThreshold,
          reasonBuilder: (count) =>
              'Gợi ý theo danh mục tương tự trong $count hóa đơn đã xác nhận.',
          confidenceBase: 0.55,
          confidenceMax: 0.72,
        );
        if (catSuggestion != null) {
          return catSuggestion;
        }
      }
    }

    // Tier 3B: Recent group fallback (groupId != null only).
    if (groupId != null && index.recentGroupCombos.isNotEmpty) {
      return _pickDominantFallback(
        index.recentGroupCombos.values,
        minBills: 2,
        minDominance: _dominanceThreshold,
        reasonBuilder: (count) =>
            'Gợi ý theo thói quen chia nhóm gần đây ($count hóa đơn đã xác nhận).',
        confidenceBase: 0.50,
        confidenceMax: 0.66,
      );
    }

    return null;
  }

  static BeneficiarySuggestion? _pickDominantFallback(
    Iterable<_ComboVotes> candidates, {
    required int minBills,
    required double minDominance,
    required String Function(int count) reasonBuilder,
    required double confidenceBase,
    required double confidenceMax,
  }) {
    final ranked = candidates.toList()
      ..sort((a, b) {
        final countCmp = b.bills.length.compareTo(a.bills.length);
        return countCmp != 0 ? countCmp : _compareIds(a.ids, b.ids);
      });
    if (ranked.isEmpty) return null;
    final best = ranked.first;
    final totalVotes =
        ranked.fold<int>(0, (sum, item) => sum + item.bills.length);
    if (best.bills.length < minBills || totalVotes == 0) {
      return null;
    }
    final dominance = best.bills.length / totalVotes;
    if (dominance < minDominance ||
        (ranked.length > 1 && best.bills.length == ranked[1].bills.length)) {
      return null;
    }
    final confidence = double.parse(
      (confidenceBase + 0.15 * dominance)
          .clamp(confidenceBase, confidenceMax)
          .toStringAsFixed(2),
    );
    return BeneficiarySuggestion(
      beneficiaryIds: best.ids,
      matchCount: best.bills.length,
      reasonText: reasonBuilder(best.bills.length),
      confidence: confidence,
    );
  }

  static List<String> _tokenize(String normalized) => normalized
      .split(' ')
      .where((token) => token.isNotEmpty)
      .toList(growable: false);

  static double _vietnameseFuzzyScore(
    String qNorm,
    List<String> qTokens,
    String hNorm,
    List<String> hTokens,
  ) {
    // A generic single word is insufficient evidence for a different dish.
    // Require a shared anchor before allocating the per-pair match buffers.
    final shorterLen = math.min(qTokens.length, hTokens.length);
    final longerLen = math.max(qTokens.length, hTokens.length);
    if (shorterLen < 2 ||
        longerLen > 2 * shorterLen ||
        !qTokens.any(hTokens.contains)) return 0.0;

    final usedHistory = List<bool>.filled(hTokens.length, false);
    final usedQuery = List<bool>.filled(qTokens.length, false);
    var matchedCount = 0;
    var matchedWeight = 0.0;

    // Pass 1: exact token matches.
    for (var qi = 0; qi < qTokens.length; qi++) {
      final qt = qTokens[qi];
      for (var hi = 0; hi < hTokens.length; hi++) {
        if (usedHistory[hi]) continue;
        if (qt == hTokens[hi]) {
          usedQuery[qi] = true;
          usedHistory[hi] = true;
          matchedCount++;
          matchedWeight += 1.0;
          break;
        }
      }
    }

    // Pass 2: Vietnamese i/y equivalence (e.g. mi/my, li/ly, ki/ky).
    for (var qi = 0; qi < qTokens.length; qi++) {
      if (usedQuery[qi]) continue;
      final qFold = _foldIY(qTokens[qi]);
      for (var hi = 0; hi < hTokens.length; hi++) {
        if (usedHistory[hi]) continue;
        if (qFold == _foldIY(hTokens[hi])) {
          usedQuery[qi] = true;
          usedHistory[hi] = true;
          matchedCount++;
          matchedWeight += 0.95;
          break;
        }
      }
    }

    // Pass 3: single-character typo on tokens >= 3 chars.
    for (var qi = 0; qi < qTokens.length; qi++) {
      if (usedQuery[qi]) continue;
      final qt = qTokens[qi];
      if (qt.length < 3) continue;
      for (var hi = 0; hi < hTokens.length; hi++) {
        if (usedHistory[hi]) continue;
        final ht = hTokens[hi];
        if (ht.length < 3) continue;
        // Short substitutions often change the ingredient (tom/com).
        // Keep insertions like den/denn, never fuzz numeric quantities.
        if ((qt.length == ht.length && qt.length < 5) ||
            _digit.hasMatch(qt) ||
            _digit.hasMatch(ht)) continue;
        if (_isEditDistanceOne(qt, ht)) {
          usedQuery[qi] = true;
          usedHistory[hi] = true;
          matchedCount++;
          matchedWeight += 0.85;
          break;
        }
      }
    }

    // Extra qualifiers are OK, conflicting tokens on both sides are not.
    if (matchedCount != shorterLen) return 0.0;
    final containment = matchedWeight / shorterLen;
    final unionTokens = qTokens.length + hTokens.length - matchedCount;
    final jaccard = unionTokens > 0 ? matchedWeight / unionTokens : 0.0;

    // Fast reject before computing trigrams.
    final allowsSubset = containment >= 0.90 && jaccard >= 0.50;
    final allowsNearIdentical = jaccard >= 0.60;
    if (!allowsSubset && !allowsNearIdentical) {
      return 0.0;
    }

    final trigram = trigramSimilarity(qNorm, hNorm);
    var best = 0.0;
    if (allowsSubset) {
      final subsetScore = 0.55 * containment + 0.30 * jaccard + 0.15 * trigram;
      if (subsetScore > best) best = subsetScore;
    }
    if (allowsNearIdentical && trigram >= 0.60) {
      final nearScore = 0.50 * jaccard + 0.50 * trigram;
      if (nearScore > best) best = nearScore;
    }
    return best;
  }

  static final _digit = RegExp(r'[0-9]');

  static String _foldIY(String token) =>
      token.contains('y') ? token.replaceAll('y', 'i') : token;

  static bool _isEditDistanceOne(String a, String b) {
    final lenA = a.length;
    final lenB = b.length;
    if ((lenA - lenB).abs() > 1) return false;
    if (lenA == lenB) {
      var diffs = 0;
      for (var i = 0; i < lenA; i++) {
        if (a.codeUnitAt(i) != b.codeUnitAt(i)) {
          diffs++;
          if (diffs > 1) return false;
        }
      }
      return diffs == 1;
    }
    final shorter = lenA < lenB ? a : b;
    final longer = lenA < lenB ? b : a;
    var si = 0;
    var li = 0;
    var skipped = false;
    while (si < shorter.length && li < longer.length) {
      if (shorter.codeUnitAt(si) == longer.codeUnitAt(li)) {
        si++;
        li++;
      } else {
        if (skipped) return false;
        skipped = true;
        li++;
      }
    }
    return true;
  }

  static int _compareIds(List<String> a, List<String> b) {
    for (var index = 0; index < a.length && index < b.length; index++) {
      final order = a[index].compareTo(b[index]);
      if (order != 0) return order;
    }
    return a.length.compareTo(b.length);
  }
}
